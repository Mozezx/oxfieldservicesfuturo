import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/execution/time/models/client_event.dart';
import '../../features/execution/time/models/time_segment.dart';
import '../../features/execution/time/repositories/time_api_client.dart';
import '../../features/execution/time/repositories/time_session_repository.dart'
    show timeApiClientProvider;
import '../api/api_client.dart';
import '../api/api_endpoints.dart';
import '../errors/dio_error_mapper.dart';
import '../storage/local_db.dart';

/// Discriminates the row's destination. Persisted as TEXT in
/// `pending_time_events.endpoint`. Adding a new value requires bumping the
/// handler in [_attemptSend].
enum _Endpoint {
  startSession('start_session'),
  segment('segment'),
  geofence('geofence'),
  pingBatch('ping_batch'),
  closeSession('close_session');

  const _Endpoint(this.wire);
  final String wire;

  static _Endpoint fromWire(String wire) {
    for (final e in _Endpoint.values) {
      if (e.wire == wire) return e;
    }
    throw ArgumentError('Unknown endpoint: $wire');
  }
}

/// Events emitted by the queue so higher layers (notifier) can reconcile
/// local state — notably the segment id remap when an offline-opened segment
/// finally lands on the server with its real UUID.
class TimeEventsSyncEvent {
  TimeEventsSyncEvent.segmentSynced({
    required this.sessionId,
    required this.localSegmentId,
    required this.serverSegment,
  })  : kind = TimeEventsSyncEventKind.segmentSynced,
        deadEndpoint = null,
        deadError = null;

  TimeEventsSyncEvent.deadLetter({
    required this.sessionId,
    required this.deadEndpoint,
    required this.deadError,
  })  : kind = TimeEventsSyncEventKind.deadLetter,
        localSegmentId = null,
        serverSegment = null;

  final TimeEventsSyncEventKind kind;
  final String? sessionId;
  final String? localSegmentId;
  final TimeSegment? serverSegment;
  final String? deadEndpoint;
  final String? deadError;
}

enum TimeEventsSyncEventKind { segmentSynced, deadLetter }

/// Persistent retry queue for `/time-tracking` events (M7).
///
/// Every public `enqueue*` method writes a row to `pending_time_events` and
/// then kicks the flush loop. The loop drains the queue oldest-first and
/// retries with exponential backoff. 4xx (except 408/429) move the row to
/// the dead-letter shelf (`dead = 1`); they remain in the table for
/// inspection but never re-attempt.
///
/// Concurrency: a single in-flight item; cooperative `_running` guard.
class TimeEventsSync {
  TimeEventsSync({
    required LocalDb localDb,
    required TimeApiClient api,
    required ApiClient apiClient,
  })  : _localDb = localDb,
        _api = api,
        _apiClient = apiClient;

  final LocalDb _localDb;
  final TimeApiClient _api;
  final ApiClient _apiClient;

  static const int _maxAttempts = 30; // ~3 days of backoff
  static const int _maxBackoffSeconds = 900; // 15 min cap
  static const Duration _expurgeAge = Duration(days: 7);

  StreamSubscription<dynamic>? _connectivitySub;
  bool _running = false;
  bool _started = false;

  final StreamController<TimeEventsSyncEvent> _events =
      StreamController<TimeEventsSyncEvent>.broadcast();

  Stream<TimeEventsSyncEvent> get events => _events.stream;

  /// Wire up connectivity listener and trigger an initial flush. Idempotent —
  /// safe to call from app boot and after sign-in.
  void start() {
    if (_started) {
      kick();
      return;
    }
    _started = true;
    _connectivitySub ??=
        Connectivity().onConnectivityChanged.listen((result) {
      if (_hasConnection(result)) kick();
    });
    unawaited(_expurgeOldRows());
    kick();
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    _connectivitySub = null;
    await _events.close();
  }

  /// Manual trigger — fire-and-forget. Safe to call concurrently.
  void kick() {
    unawaited(flushOnce());
  }

  // ---------------- public enqueue API ----------------

  /// Enqueues a fresh `startSession` call. Used only by callers that can
  /// tolerate the session being created later — the notifier itself still
  /// posts inline because it needs the session id immediately.
  Future<void> enqueueStartSession({
    required String phaseId,
    required String clientEventId,
    required double latitude,
    required double longitude,
    double? accuracyM,
    required DateTime occurredAt,
  }) {
    return _insert(
      clientEventId: clientEventId,
      sessionId: null,
      phaseId: phaseId,
      endpoint: _Endpoint.startSession,
      payload: {
        'clientEventId': clientEventId,
        'currentLatitude': latitude,
        'currentLongitude': longitude,
        if (accuracyM != null) 'currentAccuracyM': accuracyM,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
      },
    );
  }

  /// Enqueues an open-segment call. The local row's id starts tentative
  /// (== [clientEventId]) and is patched to the server-issued id by
  /// [_attemptSend] on success — subsequent close events for the same
  /// segment look up the latest id via `localSegmentId`.
  Future<void> enqueueOpenSegment({
    required String sessionId,
    required String phaseId,
    required String clientEventId,
    required PhaseTimeSegmentReason reason,
    required DateTime occurredAt,
    double? latitude,
    double? longitude,
    double? accuracyM,
  }) {
    return _insert(
      clientEventId: clientEventId,
      sessionId: sessionId,
      phaseId: phaseId,
      endpoint: _Endpoint.segment,
      payload: {
        'op': 'open',
        'clientEventId': clientEventId,
        'reason': reason.wire,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (accuracyM != null) 'accuracyM': accuracyM,
      },
    );
  }

  /// Enqueues a close-segment call. [localSegmentId] is the row id in the
  /// local sqflite mirror — at send time we re-read it so that if the open
  /// was offline (tentative id == clientStartEventId) and has since been
  /// patched to the server id by a successful open delivery, the close uses
  /// the right `segmentId`.
  Future<void> enqueueCloseSegment({
    required String sessionId,
    required String phaseId,
    required String localSegmentId,
    required String clientEventId,
    required PhaseTimeSegmentReason reason,
    required DateTime occurredAt,
    double? latitude,
    double? longitude,
    double? accuracyM,
  }) {
    return _insert(
      clientEventId: clientEventId,
      sessionId: sessionId,
      phaseId: phaseId,
      endpoint: _Endpoint.segment,
      payload: {
        'op': 'close',
        'localSegmentId': localSegmentId,
        'clientEventId': clientEventId,
        'reason': reason.wire,
        'occurredAt': occurredAt.toUtc().toIso8601String(),
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (accuracyM != null) 'accuracyM': accuracyM,
      },
    );
  }

  /// Enqueues a geofence ENTER/EXIT/DWELL/OUTSIDE_SAMPLE event. The server
  /// batches by session, but for simplicity we enqueue one row per event and
  /// the backend's `createMany({skipDuplicates: true})` collapses duplicates
  /// on the `clientEventId` unique index.
  Future<void> enqueueGeofenceEvent({
    required String sessionId,
    required String phaseId,
    required GeofenceEventPayload event,
  }) {
    return _insert(
      clientEventId: event.clientEventId,
      sessionId: sessionId,
      phaseId: phaseId,
      endpoint: _Endpoint.geofence,
      payload: event.toJson(),
    );
  }

  /// Enqueues a batch of location pings. [batchClientEventId] is a fresh UUID
  /// used as the row's primary key (and the idempotency anchor for retries);
  /// each individual ping inside the batch carries its own `clientEventId`.
  Future<void> enqueueLocationPingsBatch({
    required String sessionId,
    required String phaseId,
    required String batchClientEventId,
    required List<LocationPingPayload> pings,
  }) {
    if (pings.isEmpty) return Future.value();
    return _insert(
      clientEventId: batchClientEventId,
      sessionId: sessionId,
      phaseId: phaseId,
      endpoint: _Endpoint.pingBatch,
      payload: {
        'pings': pings.map((p) => p.toJson()).toList(),
      },
    );
  }

  /// Enqueues a session-close call (graceful "Concluir fase" from worker).
  Future<void> enqueueCloseSession({
    required String sessionId,
    required String phaseId,
    required String clientEventId,
    required PhaseTimeSegmentReason reason,
  }) {
    return _insert(
      clientEventId: clientEventId,
      sessionId: sessionId,
      phaseId: phaseId,
      endpoint: _Endpoint.closeSession,
      payload: {'reason': reason.wire},
    );
  }

  // ---------------- queue introspection ----------------

  /// Number of rows pending (not dead, due or waiting). Used by the M8 UI.
  Future<int> pendingCount() async {
    final db = await _localDb.db;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM pending_time_events WHERE dead = 0',
    );
    return (rows.first['n'] as int?) ?? 0;
  }

  /// Dead-letter rows for inspection.
  Future<List<Map<String, Object?>>> listDeadLetters() async {
    final db = await _localDb.db;
    return db.query(
      'pending_time_events',
      where: 'dead = 1',
      orderBy: 'created_at DESC',
    );
  }

  // ---------------- core flush loop ----------------

  Future<void> flushOnce() async {
    if (_running) return;
    _running = true;
    try {
      while (true) {
        final next = await _fetchDue();
        if (next == null) break;
        final keepGoing = await _attemptSend(next);
        if (!keepGoing) break;
      }
    } finally {
      _running = false;
    }
  }

  Future<_PendingRow?> _fetchDue() async {
    final db = await _localDb.db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final rows = await db.query(
      'pending_time_events',
      where: 'dead = 0 AND next_attempt_at <= ?',
      whereArgs: [now],
      orderBy: 'created_at ASC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return _PendingRow.fromRow(rows.first);
  }

  /// Returns `true` if we should keep draining (success or retry scheduled in
  /// the past), `false` if we should pause the loop (next due is in the
  /// future — wake on connectivity or kick).
  Future<bool> _attemptSend(_PendingRow row) async {
    try {
      await _executeRow(row);
      await _delete(row.clientEventId);
      return true;
    } on DioException catch (err) {
      return _onFailure(row, err);
    } catch (err, st) {
      debugPrint('TimeEventsSync unexpected: $err\n$st');
      return _onFailure(row, err);
    }
  }

  Future<bool> _onFailure(_PendingRow row, Object err) async {
    final mapped = DioErrorMapper.map(err);
    final attempts = row.attemptCount + 1;
    final terminal = !mapped.canRetry || attempts >= _maxAttempts;
    if (terminal) {
      await _markDead(row, err);
      _events.add(TimeEventsSyncEvent.deadLetter(
        sessionId: row.sessionId,
        deadEndpoint: row.endpoint.wire,
        deadError: err.toString(),
      ));
      return true; // try the next row
    }
    final waitSec = min(_maxBackoffSeconds, pow(2, attempts).toInt());
    final jitterMs = Random().nextInt(1500);
    final nextAt = DateTime.now()
            .add(Duration(seconds: waitSec))
            .millisecondsSinceEpoch +
        jitterMs;
    final db = await _localDb.db;
    await db.update(
      'pending_time_events',
      {
        'attempt_count': attempts,
        'last_error': err.toString(),
        'next_attempt_at': nextAt,
      },
      where: 'client_event_id = ?',
      whereArgs: [row.clientEventId],
    );
    // Row is now scheduled in the future — stop the loop. The connectivity
    // listener or the next kick will re-enter.
    return false;
  }

  Future<void> _executeRow(_PendingRow row) async {
    switch (row.endpoint) {
      case _Endpoint.startSession:
        // The queue can replay a fully-offline start once connectivity is
        // back. The notifier itself still posts inline because it needs the
        // session id immediately, but this branch ensures resilience if a
        // future caller enqueues a raw start.
        await _apiClient.dio.post<Map<String, dynamic>>(
          ApiEndpoints.timeTrackingStartSession(row.phaseId),
          data: row.payload,
        );
        break;
      case _Endpoint.segment:
        await _executeSegment(row);
        break;
      case _Endpoint.geofence:
        if (row.sessionId == null) {
          throw StateError('geofence event without sessionId');
        }
        await _api.postGeofenceEvents(
          sessionId: row.sessionId!,
          events: [GeofenceEventPayload.fromJson(row.payload)],
        );
        break;
      case _Endpoint.pingBatch:
        if (row.sessionId == null) {
          throw StateError('ping batch without sessionId');
        }
        final raw = (row.payload['pings'] as List<dynamic>?) ?? const [];
        final pings = raw
            .map((e) => LocationPingPayload.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ))
            .toList();
        await _api.postLocationPings(
          sessionId: row.sessionId!,
          pings: pings,
        );
        break;
      case _Endpoint.closeSession:
        if (row.sessionId == null) {
          throw StateError('close session without sessionId');
        }
        final reasonWire = row.payload['reason'] as String? ?? 'PHASE_CLOSED';
        await _api.closeSession(
          sessionId: row.sessionId!,
          reason: PhaseTimeSegmentReason.fromWire(reasonWire),
        );
        break;
    }
  }

  Future<void> _executeSegment(_PendingRow row) async {
    final op = row.payload['op'] as String? ?? 'open';
    if (row.sessionId == null) {
      throw StateError('segment event without sessionId');
    }
    final reasonWire = row.payload['reason'] as String? ?? 'MANUAL_START';
    final reason = PhaseTimeSegmentReason.fromWire(reasonWire);
    final occurredAt =
        DateTime.parse(row.payload['occurredAt'] as String).toUtc();
    final latitude = (row.payload['latitude'] as num?)?.toDouble();
    final longitude = (row.payload['longitude'] as num?)?.toDouble();
    final accuracyM = (row.payload['accuracyM'] as num?)?.toDouble();

    if (op == 'close') {
      final localId = row.payload['localSegmentId'] as String?;
      if (localId == null) {
        throw StateError('close segment payload without localSegmentId');
      }
      // Re-resolve the segment id at send time. A prior successful open
      // delivery may have rewritten the local row's id to the server uuid.
      final resolved = await _resolveCurrentSegmentId(localId);
      final segment = await _api.appendSegment(
        sessionId: row.sessionId!,
        segmentId: resolved,
        clientEventId: row.clientEventId,
        reason: reason,
        occurredAt: occurredAt,
        latitude: latitude,
        longitude: longitude,
        accuracyM: accuracyM,
      );
      _events.add(TimeEventsSyncEvent.segmentSynced(
        sessionId: row.sessionId!,
        localSegmentId: resolved,
        serverSegment: segment,
      ));
      return;
    }

    // Open segment. The server's response carries the canonical id; if it
    // differs from the tentative we held locally, patch the row + emit.
    final segment = await _api.appendSegment(
      sessionId: row.sessionId!,
      clientEventId: row.clientEventId,
      reason: reason,
      occurredAt: occurredAt,
      latitude: latitude,
      longitude: longitude,
      accuracyM: accuracyM,
    );
    final localId = row.clientEventId; // we used this as the tentative row id
    if (segment.id != localId) {
      await _renameSegmentRow(oldId: localId, newId: segment.id);
      await _patchPendingSegmentReferences(
        oldId: localId,
        newId: segment.id,
      );
    }
    _events.add(TimeEventsSyncEvent.segmentSynced(
      sessionId: row.sessionId!,
      localSegmentId: localId,
      serverSegment: segment,
    ));
  }

  /// Looks up the current segment id by tentative/local id. If the local
  /// `phase_time_segments` row has already been renamed to the server uuid,
  /// the lookup falls back to `client_start_event_id` so callers can still
  /// resolve via the original tentative id.
  Future<String> _resolveCurrentSegmentId(String localOrServerId) async {
    final db = await _localDb.db;
    final byId = await db.query(
      'phase_time_segments',
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [localOrServerId],
      limit: 1,
    );
    if (byId.isNotEmpty) return byId.first['id'] as String;
    final byClient = await db.query(
      'phase_time_segments',
      columns: ['id'],
      where: 'client_start_event_id = ?',
      whereArgs: [localOrServerId],
      limit: 1,
    );
    if (byClient.isNotEmpty) return byClient.first['id'] as String;
    // Nothing in local mirror — fall back to whatever the caller gave us so
    // the server can still apply idempotency via clientEndEventId.
    return localOrServerId;
  }

  Future<void> _renameSegmentRow({
    required String oldId,
    required String newId,
  }) async {
    if (oldId == newId) return;
    final db = await _localDb.db;
    await db.update(
      'phase_time_segments',
      {'id': newId},
      where: 'id = ?',
      whereArgs: [oldId],
    );
  }

  /// Walks queued segment rows and patches any `localSegmentId` references
  /// that pointed at the now-renamed tentative id.
  Future<void> _patchPendingSegmentReferences({
    required String oldId,
    required String newId,
  }) async {
    if (oldId == newId) return;
    final db = await _localDb.db;
    final rows = await db.query(
      'pending_time_events',
      where: 'endpoint = ? AND dead = 0',
      whereArgs: [_Endpoint.segment.wire],
    );
    for (final r in rows) {
      final raw = r['payload_json'] as String? ?? '{}';
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } catch (_) {
        continue;
      }
      if (payload['op'] != 'close') continue;
      if (payload['localSegmentId'] != oldId) continue;
      payload['localSegmentId'] = newId;
      await db.update(
        'pending_time_events',
        {'payload_json': jsonEncode(payload)},
        where: 'client_event_id = ?',
        whereArgs: [r['client_event_id'] as String],
      );
    }
  }

  // ---------------- db helpers ----------------

  Future<void> _insert({
    required String clientEventId,
    required String? sessionId,
    required String phaseId,
    required _Endpoint endpoint,
    required Map<String, dynamic> payload,
  }) async {
    final db = await _localDb.db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'pending_time_events',
      {
        'client_event_id': clientEventId,
        'session_id': sessionId,
        'phase_id': phaseId,
        'endpoint': endpoint.wire,
        'payload_json': jsonEncode(payload),
        'attempt_count': 0,
        'last_error': null,
        'dead': 0,
        'created_at': now,
        'next_attempt_at': now,
      },
      // If the same clientEventId is enqueued twice (e.g. a retry path),
      // ignore the duplicate — the original carries the source-of-truth row.
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    kick();
  }

  Future<void> _delete(String clientEventId) async {
    final db = await _localDb.db;
    await db.delete(
      'pending_time_events',
      where: 'client_event_id = ?',
      whereArgs: [clientEventId],
    );
  }

  Future<void> _markDead(_PendingRow row, Object err) async {
    final db = await _localDb.db;
    await db.update(
      'pending_time_events',
      {
        'attempt_count': row.attemptCount + 1,
        'last_error': err.toString(),
        'dead': 1,
      },
      where: 'client_event_id = ?',
      whereArgs: [row.clientEventId],
    );
  }

  /// Wipes ping batches older than 7 days even if dead — high-volume rows
  /// that can never be replayed shouldn't bloat the device DB. Other event
  /// types are kept indefinitely for diagnostics.
  Future<void> _expurgeOldRows() async {
    try {
      final db = await _localDb.db;
      final threshold = DateTime.now()
          .subtract(_expurgeAge)
          .millisecondsSinceEpoch;
      await db.delete(
        'pending_time_events',
        where: 'endpoint = ? AND created_at < ?',
        whereArgs: [_Endpoint.pingBatch.wire, threshold],
      );
    } catch (e) {
      debugPrint('TimeEventsSync expurge failed: $e');
    }
  }

  static bool _hasConnection(dynamic event) {
    if (event is ConnectivityResult) {
      return event != ConnectivityResult.none;
    }
    if (event is List<ConnectivityResult>) {
      return event.any((e) => e != ConnectivityResult.none);
    }
    return false;
  }
}

class _PendingRow {
  _PendingRow({
    required this.clientEventId,
    required this.sessionId,
    required this.phaseId,
    required this.endpoint,
    required this.payload,
    required this.attemptCount,
    required this.createdAt,
  });

  final String clientEventId;
  final String? sessionId;
  final String phaseId;
  final _Endpoint endpoint;
  final Map<String, dynamic> payload;
  final int attemptCount;
  final int createdAt;

  factory _PendingRow.fromRow(Map<String, Object?> row) {
    final raw = row['payload_json'] as String? ?? '{}';
    return _PendingRow(
      clientEventId: row['client_event_id'] as String,
      sessionId: row['session_id'] as String?,
      phaseId: row['phase_id'] as String,
      endpoint: _Endpoint.fromWire(row['endpoint'] as String),
      payload: Map<String, dynamic>.from(jsonDecode(raw) as Map),
      attemptCount: (row['attempt_count'] as int?) ?? 0,
      createdAt: (row['created_at'] as int?) ?? 0,
    );
  }
}

/// Buffer that coalesces high-frequency [LocationPingPayload]s into batches
/// before handing them to [TimeEventsSync]. Two flush triggers: 50 pings or
/// 60 seconds since the buffer first started accumulating, whichever first.
class PingBuffer {
  PingBuffer({
    required TimeEventsSync sync,
    required String sessionId,
    required String phaseId,
    this.maxSize = 50,
    this.maxAge = const Duration(seconds: 60),
  })  : _sync = sync,
        _sessionId = sessionId,
        _phaseId = phaseId;

  final TimeEventsSync _sync;
  final String _sessionId;
  final String _phaseId;
  final int maxSize;
  final Duration maxAge;

  final List<LocationPingPayload> _buffer = [];
  Timer? _flushTimer;

  void add(LocationPingPayload p) {
    _buffer.add(p);
    if (_buffer.length >= maxSize) {
      flush();
    } else {
      _flushTimer ??= Timer(maxAge, flush);
    }
  }

  /// Force-drain the buffer (called from notifier.stopPhase and on dispose).
  void flush() {
    if (_buffer.isEmpty) {
      _flushTimer?.cancel();
      _flushTimer = null;
      return;
    }
    final batch = List<LocationPingPayload>.unmodifiable(_buffer);
    _buffer.clear();
    _flushTimer?.cancel();
    _flushTimer = null;
    final batchId = generateClientUuid();
    unawaited(_sync.enqueueLocationPingsBatch(
      sessionId: _sessionId,
      phaseId: _phaseId,
      batchClientEventId: batchId,
      pings: batch,
    ));
  }

  void dispose() {
    flush();
  }
}

final timeEventsSyncProvider = Provider<TimeEventsSync>((ref) {
  final sync = TimeEventsSync(
    localDb: ref.watch(localDbProvider),
    api: ref.watch(timeApiClientProvider),
    apiClient: ref.watch(apiClientProvider),
  );
  ref.onDispose(() {
    sync.dispose();
  });
  return sync;
});
