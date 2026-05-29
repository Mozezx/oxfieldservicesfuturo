import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/execution/execution_provider.dart';
import '../../features/jobs/job_documents_provider.dart';
import '../../features/jobs/jobs_provider.dart';
import '../../features/tools/tools_provider.dart';
import '../api/api_client.dart';
import '../api/api_endpoints.dart';
import '../errors/dio_error_mapper.dart';
import '../storage/local_db.dart';
import '../storage/supabase_upload.dart';
import '../storage/upload_queue_storage.dart';

/// All write actions the worker can enqueue when offline.
///
/// `uploadPhoto`, `uploadVideo`, `submitUnderReview` are the original media
/// pipeline. The remaining types let the worker also start phases, manage
/// tool checkouts, post evidence comments and sign phases offline.
enum EvidenceOutboxActionType {
  uploadPhoto,
  uploadVideo,
  uploadProjectPhoto,
  uploadProjectVideo,
  uploadProjectDocument,
  submitUnderReview,
  startPhase,
  toolCheckout,
  toolReturn,
  evidenceComment,
  phaseSignature,
}

enum EvidenceOutboxState {
  pending,
  inProgress,
  retryWait,
  failedPermanent,
  completed,
}

/// Generic outbox row. Older media-upload fields (`localFilePath`, GPS, ...)
/// remain top-level for back-compat with the existing UI; new action types
/// attach extra data via the [payload] map (e.g. evidence comment content,
/// phase signature data).
class EvidenceOutboxItem {
  const EvidenceOutboxItem({
    required this.id,
    required this.entityId,
    required this.actionType,
    required this.state,
    required this.attemptCount,
    required this.createdAtMs,
    required this.updatedAtMs,
    required this.idempotencyKey,
    this.latitude,
    this.longitude,
    this.gpsAccuracy,
    this.capturedAtIso,
    this.localFilePath,
    this.mimeType,
    this.nextAttemptAtMs,
    this.lastError,
    this.payload = const {},
  });

  final String id;

  /// Generic entity scope (phaseId for phase actions, toolId for tools,
  /// evidenceId for comments, etc). Kept under the previous `phaseId`
  /// alias for source compatibility.
  final String entityId;
  String get phaseId => entityId;

  final EvidenceOutboxActionType actionType;
  final EvidenceOutboxState state;
  final String? localFilePath;
  final String? mimeType;
  final int attemptCount;
  final int? nextAttemptAtMs;
  final String? lastError;
  final int createdAtMs;
  final int updatedAtMs;
  final String idempotencyKey;
  final double? latitude;
  final double? longitude;
  final double? gpsAccuracy;
  final String? capturedAtIso;

  /// Free-form data for action types that do not fit the media-upload shape.
  /// For `evidenceComment`: `{content, voiceUrl?}`. For `phaseSignature`:
  /// `{signerName, signatureData}`. Empty for media uploads.
  final Map<String, dynamic> payload;

  bool get isDue {
    if (state == EvidenceOutboxState.pending) return true;
    if (state == EvidenceOutboxState.retryWait) {
      return nextAttemptAtMs != null &&
          DateTime.now().millisecondsSinceEpoch >= nextAttemptAtMs!;
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'entityId': entityId,
        'actionType': actionType.name,
        'state': state.name,
        'localFilePath': localFilePath,
        'mimeType': mimeType,
        'attemptCount': attemptCount,
        'nextAttemptAtMs': nextAttemptAtMs,
        'lastError': lastError,
        'createdAtMs': createdAtMs,
        'updatedAtMs': updatedAtMs,
        'idempotencyKey': idempotencyKey,
        'latitude': latitude,
        'longitude': longitude,
        'gpsAccuracy': gpsAccuracy,
        'capturedAtIso': capturedAtIso,
        'payload': payload,
      };

  factory EvidenceOutboxItem.fromRow(Map<String, dynamic> row) {
    final payloadStr = row['payload'] as String? ?? '';
    final extra = payloadStr.isEmpty
        ? const <String, dynamic>{}
        : (jsonDecode(payloadStr) as Map<String, dynamic>);
    return EvidenceOutboxItem(
      id: row['id'] as String,
      entityId: (row['entity_id'] as String?) ?? '',
      actionType: EvidenceOutboxActionType.values.byName(
        row['action_type'] as String,
      ),
      state: EvidenceOutboxState.values.byName(row['state'] as String),
      attemptCount: (row['attempt_count'] as int?) ?? 0,
      createdAtMs: row['created_at'] as int,
      updatedAtMs: row['updated_at'] as int,
      idempotencyKey: row['idempotency_key'] as String,
      nextAttemptAtMs: row['next_attempt_at'] as int?,
      lastError: row['last_error'] as String?,
      localFilePath: extra['localFilePath'] as String?,
      mimeType: extra['mimeType'] as String?,
      latitude: (extra['latitude'] as num?)?.toDouble(),
      longitude: (extra['longitude'] as num?)?.toDouble(),
      gpsAccuracy: (extra['gpsAccuracy'] as num?)?.toDouble(),
      capturedAtIso: extra['capturedAtIso'] as String?,
      payload: (extra['payload'] as Map<String, dynamic>?) ?? const {},
    );
  }

  /// Inverse of [fromRow] — keep specialised fields inside `payload` JSON.
  Map<String, dynamic> toRow() {
    final extra = <String, dynamic>{
      if (localFilePath != null) 'localFilePath': localFilePath,
      if (mimeType != null) 'mimeType': mimeType,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (gpsAccuracy != null) 'gpsAccuracy': gpsAccuracy,
      if (capturedAtIso != null) 'capturedAtIso': capturedAtIso,
      if (payload.isNotEmpty) 'payload': payload,
    };
    return {
      'id': id,
      'action_type': actionType.name,
      'entity_id': entityId,
      'payload': jsonEncode(extra),
      'state': state.name,
      'attempt_count': attemptCount,
      'next_attempt_at': nextAttemptAtMs,
      'last_error': lastError,
      'idempotency_key': idempotencyKey,
      'created_at': createdAtMs,
      'updated_at': updatedAtMs,
    };
  }

  EvidenceOutboxItem copyWith({
    EvidenceOutboxState? state,
    int? attemptCount,
    int? nextAttemptAtMs,
    String? lastError,
  }) {
    return EvidenceOutboxItem(
      id: id,
      entityId: entityId,
      actionType: actionType,
      localFilePath: localFilePath,
      mimeType: mimeType,
      state: state ?? this.state,
      attemptCount: attemptCount ?? this.attemptCount,
      nextAttemptAtMs: nextAttemptAtMs,
      lastError: lastError,
      createdAtMs: createdAtMs,
      updatedAtMs: DateTime.now().millisecondsSinceEpoch,
      idempotencyKey: idempotencyKey,
      latitude: latitude,
      longitude: longitude,
      gpsAccuracy: gpsAccuracy,
      capturedAtIso: capturedAtIso,
      payload: payload,
    );
  }
}

/// Persists drafts and the outbox queue in sqflite.
///
/// Public surface kept identical to the previous SharedPreferences-backed
/// version so callers (UI, tests, sync service) need no changes.
class EvidenceLocalRepository {
  EvidenceLocalRepository([LocalDb? localDb])
      : _localDb = localDb ?? LocalDb.instance;

  final LocalDb _localDb;

  Future<Database> get _db => _localDb.db;

  Future<EvidenceDraft> readDraft(String phaseId) async {
    final db = await _db;
    final rows = await db.query(
      'evidence_drafts',
      where: 'phase_id = ?',
      whereArgs: [phaseId],
      limit: 1,
    );
    if (rows.isEmpty) return const EvidenceDraft();
    final raw = rows.first['payload'] as String?;
    if (raw == null || raw.isEmpty) return const EvidenceDraft();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return EvidenceDraft(
      photoPath: json['photoPath'] as String?,
      photoMimeType: json['photoMimeType'] as String?,
      videoPath: json['videoPath'] as String?,
      videoMimeType: json['videoMimeType'] as String?,
      gps: json['gps'] == null
          ? null
          : EvidenceGpsData.fromJson(json['gps'] as Map<String, dynamic>),
      checklistState: (json['checklistState'] as Map<String, dynamic>? ?? {})
          .map((key, value) => MapEntry(key, value == true)),
      aiWalkthroughChecklist:
          (json['aiWalkthroughChecklist'] as List<dynamic>? ?? [])
              .map(
                (e) => AiWalkthroughChecklistItem.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .where((e) => e.label.isNotEmpty)
              .toList(),
      pendingMedia: (json['pendingMedia'] as List<dynamic>? ?? [])
          .map((e) => EvidenceDraftMedia.fromJson(e as Map<String, dynamic>))
          .where((e) => e.path.isNotEmpty)
          .toList(),
    );
  }

  Future<void> saveDraft(String phaseId, EvidenceDraft draft) async {
    final db = await _db;
    final raw = jsonEncode({
      'photoPath': draft.photoPath,
      'photoMimeType': draft.photoMimeType,
      'videoPath': draft.videoPath,
      'videoMimeType': draft.videoMimeType,
      'gps': draft.gps?.toJson(),
      'checklistState': draft.checklistState,
      'aiWalkthroughChecklist':
          draft.aiWalkthroughChecklist.map((e) => e.toJson()).toList(),
      'pendingMedia': draft.normalizedMedia.map((e) => e.toJson()).toList(),
    });
    await db.insert(
      'evidence_drafts',
      {
        'phase_id': phaseId,
        'payload': raw,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> clearDraft(String phaseId) async {
    final db = await _db;
    await db.delete(
      'evidence_drafts',
      where: 'phase_id = ?',
      whereArgs: [phaseId],
    );
  }

  Future<List<EvidenceOutboxItem>> listOutbox() async {
    final db = await _db;
    final rows = await db.query('outbox', orderBy: 'created_at ASC');
    return rows.map((r) => EvidenceOutboxItem.fromRow(r)).toList();
  }

  /// Counts every state in the queue. Used by the global offline banner and
  /// the per-phase status provider.
  Future<OutboxAggregate> aggregate() async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT state, COUNT(*) AS n FROM outbox GROUP BY state',
    );
    int pending = 0;
    int inProgress = 0;
    int failed = 0;
    int completed = 0;
    for (final r in rows) {
      final state = r['state'] as String;
      final n = (r['n'] as int?) ?? 0;
      switch (state) {
        case 'pending':
        case 'retryWait':
          pending += n;
          break;
        case 'inProgress':
          inProgress += n;
          break;
        case 'failedPermanent':
          failed += n;
          break;
        case 'completed':
          completed += n;
          break;
      }
    }
    return OutboxAggregate(
      pendingCount: pending,
      inProgressCount: inProgress,
      failedCount: failed,
      completedCount: completed,
    );
  }

  Future<List<EvidenceOutboxItem>> listOutboxForEntity(String entityId) async {
    final db = await _db;
    final rows = await db.query(
      'outbox',
      where: 'entity_id = ?',
      whereArgs: [entityId],
      orderBy: 'created_at ASC',
    );
    return rows.map((r) => EvidenceOutboxItem.fromRow(r)).toList();
  }

  Future<EvidenceOutboxItem?> getOutboxItem(String id) async {
    final db = await _db;
    final rows = await db.query(
      'outbox',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return EvidenceOutboxItem.fromRow(rows.first);
  }

  Future<void> upsertOutbox(EvidenceOutboxItem item) async {
    final db = await _db;
    await db.insert(
      'outbox',
      item.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteOutbox(String id) async {
    final db = await _db;
    await db.delete('outbox', where: 'id = ?', whereArgs: [id]);
  }

  /// Replaces the whole queue. Used by tests and the legacy callsite that
  /// rebuilt the array end-to-end.
  Future<void> saveOutbox(List<EvidenceOutboxItem> items) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete('outbox');
      for (final item in items) {
        await txn.insert(
          'outbox',
          item.toRow(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Builds the upload queue + final submitUnderReview action for a draft
  /// of a phase. Wipes any non-completed items already enqueued for that
  /// phase to avoid duplicates after a retry.
  Future<void> enqueueSubmission(String phaseId, EvidenceDraft draft) async {
    if (!draft.hasRequiredMedia) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final db = await _db;
    final seed = _nextKeySeed();
    final media = [...draft.normalizedMedia]
      ..sort((a, b) => a.createdAtMs.compareTo(b.createdAtMs));

    // Copy media files to persistent storage before the transaction.
    // Original paths may be temp files that the OS cleans when the app
    // is backgrounded, causing upload failures in the outbox later.
    final stagedPaths = <String>[];
    for (final m in media) {
      final staged = await UploadQueueStorage.stageFromSource(m.path);
      stagedPaths.add(staged);
    }

    await db.transaction((txn) async {
      // Drop any pending/in-flight items for this phase: we are restarting.
      await txn.delete(
        'outbox',
        where:
            "entity_id = ? AND state NOT IN ('completed','failedPermanent')",
        whereArgs: [phaseId],
      );

      for (var i = 0; i < media.length; i++) {
        final m = media[i];
        final item = EvidenceOutboxItem(
          id: '${phaseId}_media_${now + i}',
          entityId: phaseId,
          actionType: m.isVideo
              ? EvidenceOutboxActionType.uploadVideo
              : EvidenceOutboxActionType.uploadPhoto,
          state: EvidenceOutboxState.pending,
          localFilePath: stagedPaths[i],
          mimeType: m.mimeType,
          attemptCount: 0,
          createdAtMs: now + i,
          updatedAtMs: now + i,
          idempotencyKey: '${seed}_$i',
          latitude: draft.gps?.latitude,
          longitude: draft.gps?.longitude,
          gpsAccuracy: draft.gps?.gpsAccuracy,
          capturedAtIso: draft.gps?.capturedAt.toIso8601String(),
        );
        await txn.insert(
          'outbox',
          item.toRow(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      final submitItem = EvidenceOutboxItem(
        id: '${phaseId}_submit_${now + media.length + 1}',
        entityId: phaseId,
        actionType: EvidenceOutboxActionType.submitUnderReview,
        state: EvidenceOutboxState.pending,
        attemptCount: 0,
        createdAtMs: now + media.length + 1,
        updatedAtMs: now + media.length + 1,
        idempotencyKey: '${seed}_submit',
      );
      await txn.insert(
        'outbox',
        submitItem.toRow(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  /// Generic enqueue used by non-media actions (startPhase, tool checkout,
  /// comments, signatures). Returns the persisted item.
  Future<EvidenceOutboxItem> enqueueAction({
    required String idPrefix,
    required EvidenceOutboxActionType actionType,
    required String entityId,
    Map<String, dynamic> payload = const {},
    String? idempotencyKey,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = '${idPrefix}_${actionType.name}_$now';
    final item = EvidenceOutboxItem(
      id: id,
      entityId: entityId,
      actionType: actionType,
      state: EvidenceOutboxState.pending,
      attemptCount: 0,
      createdAtMs: now,
      updatedAtMs: now,
      idempotencyKey: idempotencyKey ?? '${_nextKeySeed()}-$id',
      payload: payload,
    );
    await upsertOutbox(item);
    return item;
  }

  String _nextKeySeed() {
    final ms = DateTime.now().millisecondsSinceEpoch;
    final n = Random().nextInt(1 << 20);
    return '$ms-$n';
  }
}

class OutboxAggregate {
  const OutboxAggregate({
    required this.pendingCount,
    required this.inProgressCount,
    required this.failedCount,
    required this.completedCount,
  });

  final int pendingCount;
  final int inProgressCount;
  final int failedCount;
  final int completedCount;

  bool get hasPending => pendingCount > 0 || inProgressCount > 0;
  bool get hasFailed => failedCount > 0;
}

final evidenceLocalRepositoryProvider =
    Provider<EvidenceLocalRepository>((ref) => EvidenceLocalRepository(
          ref.watch(localDbProvider),
        ));

class EvidenceSyncService {
  EvidenceSyncService(this.ref, this._repo, this._apiClient);

  final Ref ref;
  final EvidenceLocalRepository _repo;
  final ApiClient _apiClient;

  StreamSubscription<dynamic>? _connectivitySub;
  bool _running = false;

  static const _maxAttempts = 8;
  static const _backoffSeconds = [5, 15, 45, 120, 300, 900];

  void start() {
    _connectivitySub ??= Connectivity().onConnectivityChanged.listen((result) {
      if (_hasConnection(result)) {
        flushQueue();
      }
    });
    flushQueue();
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
  }

  /// Force a retry for a single item (UI: "Tentar agora" in the tray).
  Future<void> retryItem(String id) async {
    final item = await _repo.getOutboxItem(id);
    if (item == null) return;
    await _repo.upsertOutbox(item.copyWith(
      state: EvidenceOutboxState.pending,
      nextAttemptAtMs: null,
      lastError: null,
    ));
    _notifyOutbox(item.entityId);
    unawaited(flushQueue());
  }

  /// Permanently drop an item (UI: "Descartar" in the tray).
  Future<void> discardItem(String id) async {
    final item = await _repo.getOutboxItem(id);
    if (item == null) return;
    await UploadQueueStorage.deleteIfQueued(item.localFilePath);
    await _repo.deleteOutbox(id);
    _notifyOutbox(item.entityId);
  }

  Future<void> flushQueue() async {
    if (_running) return;
    _running = true;
    try {
      while (true) {
        final all = await _repo.listOutbox();
        final next = _nextDueItem(all);
        if (next == null) break;
        await _processItem(next);
      }
    } finally {
      _running = false;
      ref.invalidate(globalOutboxStatusProvider);
    }
  }

  EvidenceOutboxItem? _nextDueItem(List<EvidenceOutboxItem> all) {
    // Order by created_at (already sorted); also enforce per-entity order:
    // an item is only due if no earlier non-completed item for the same
    // entity is still in the queue (so a `submitUnderReview` waits for its
    // uploads).
    final blockedEntities = <String>{};
    for (final item in all) {
      if (item.state == EvidenceOutboxState.failedPermanent ||
          item.state == EvidenceOutboxState.completed) {
        continue;
      }
      if (blockedEntities.contains(item.entityId)) continue;
      if (item.isDue) return item;
      blockedEntities.add(item.entityId);
    }
    return null;
  }

  static bool tracksUploadProgress(EvidenceOutboxActionType type) {
    switch (type) {
      case EvidenceOutboxActionType.uploadPhoto:
      case EvidenceOutboxActionType.uploadVideo:
      case EvidenceOutboxActionType.uploadProjectPhoto:
      case EvidenceOutboxActionType.uploadProjectVideo:
      case EvidenceOutboxActionType.uploadProjectDocument:
        return true;
      default:
        return false;
    }
  }

  Future<void> _processItem(EvidenceOutboxItem item) async {
    final progress = ref.read(outboxUploadProgressProvider.notifier);
    final trackProgress = tracksUploadProgress(item.actionType);

    await _repo.upsertOutbox(
      item.copyWith(state: EvidenceOutboxState.inProgress),
    );
    _notifyOutbox(item.entityId);
    if (trackProgress) progress.set(item.id, 0.08);
    try {
      await _executeItem(item);
      if (trackProgress) progress.set(item.id, 1.0);
      await _repo.upsertOutbox(item.copyWith(
        state: EvidenceOutboxState.completed,
        nextAttemptAtMs: null,
        lastError: null,
      ));
      await _onActionCompleted(item);
    } catch (error) {
      final mapped = DioErrorMapper.map(error);
      final attempts = item.attemptCount + 1;
      final shouldRetry = mapped.canRetry && attempts < _maxAttempts;

      if (shouldRetry) {
        final waitSec =
            _backoffSeconds[min(attempts - 1, _backoffSeconds.length - 1)];
        final jitterMs = Random().nextInt(1200);
        final nextAt = DateTime.now()
                .add(Duration(seconds: waitSec))
                .millisecondsSinceEpoch +
            jitterMs;
        await _repo.upsertOutbox(item.copyWith(
          state: EvidenceOutboxState.retryWait,
          attemptCount: attempts,
          nextAttemptAtMs: nextAt,
          lastError: mapped.type.name,
        ));
      } else {
        await _repo.upsertOutbox(item.copyWith(
          state: EvidenceOutboxState.failedPermanent,
          attemptCount: attempts,
          nextAttemptAtMs: null,
          lastError: error.toString(),
        ));
      }
      _notifyOutbox(item.entityId);
    } finally {
      if (trackProgress) progress.clear(item.id);
    }
  }

  Future<void> _onActionCompleted(EvidenceOutboxItem item) async {
    unawaited(UploadQueueStorage.deleteIfQueued(item.localFilePath));

    switch (item.actionType) {
      case EvidenceOutboxActionType.uploadPhoto:
      case EvidenceOutboxActionType.uploadVideo:
        // Evict DB cache so cachedRemote fetches fresh data from server.
        await ref.read(localDbProvider).evictApiCacheKey(
              'worker:execution:phase:${item.entityId}',
            );
        ref.invalidate(phaseExecutionProvider(item.entityId));
        final snap =
            ref.read(phaseExecutionProvider(item.entityId)).valueOrNull;
        final pid = snap?.projectId;
        if (pid != null && pid.isNotEmpty) {
          ref.invalidate(projectDirectEvidencesProvider(pid));
          ref.invalidate(jobDetailProvider(pid));
        }
        break;
      case EvidenceOutboxActionType.uploadProjectPhoto:
      case EvidenceOutboxActionType.uploadProjectVideo:
        ref.invalidate(projectDirectEvidencesProvider(item.entityId));
        ref.invalidate(jobDetailProvider(item.entityId));
        break;
      case EvidenceOutboxActionType.uploadProjectDocument:
        ref.invalidate(projectDocumentsProvider(item.entityId));
        ref.invalidate(jobDetailProvider(item.entityId));
        break;
      case EvidenceOutboxActionType.submitUnderReview:
        unawaited(_repo.clearDraft(item.entityId));
        // Evict DB cache so phase status refreshes from server after submit.
        await ref.read(localDbProvider).evictApiCacheKey(
              'worker:execution:phase:${item.entityId}',
            );
        ref.invalidate(evidenceDraftProvider(item.entityId));
        ref.invalidate(phaseExecutionProvider(item.entityId));
        ref.invalidate(activePhasesProvider);
        ref.invalidate(workerJobsProvider);
        break;
      case EvidenceOutboxActionType.startPhase:
        // Evict DB cache so the phase card shows in_progress immediately after
        // the PATCH completes, instead of serving the 2-min stale cached value.
        await ref.read(localDbProvider).evictApiCacheKey(
              'worker:execution:phase:${item.entityId}',
            );
        ref.invalidate(phaseExecutionProvider(item.entityId));
        ref.invalidate(activePhasesProvider);
        ref.invalidate(workerJobsProvider);
        break;
      case EvidenceOutboxActionType.toolCheckout:
      case EvidenceOutboxActionType.toolReturn:
        ref.invalidate(toolDetailProvider(item.entityId));
        ref.invalidate(toolsListProvider);
        break;
      case EvidenceOutboxActionType.evidenceComment:
        // The comment provider is family<evidenceId>; entityId is that id.
        // Consumers re-fetch via a manual refresh; nothing to invalidate
        // globally here. We keep the optimistic UI in place.
        break;
      case EvidenceOutboxActionType.phaseSignature:
        ref.invalidate(phaseSignaturesProvider(item.entityId));
        ref.invalidate(phaseExecutionProvider(item.entityId));
        break;
    }
    _notifyOutbox(item.entityId);
  }

  /// Enqueues phase evidence upload (offline-safe path).
  Future<void> enqueuePhaseMediaUpload({
    required String phaseId,
    required String sourcePath,
    required String mimeType,
    EvidenceGpsData? gps,
    int? camBatchId,
    int? camBatchSize,
  }) async {
    final staged = await UploadQueueStorage.stageFromSource(sourcePath);
    final now = DateTime.now().millisecondsSinceEpoch;
    final seed = '${phaseId}_${_randomSuffix()}';
    final batchPayload = <String, dynamic>{
      if (camBatchId != null) 'camBatchId': camBatchId,
      if (camBatchSize != null) 'camBatchSize': camBatchSize,
    };
    final payload =
        batchPayload.isEmpty ? const <String, dynamic>{} : batchPayload;
    final item = EvidenceOutboxItem(
      id: '${phaseId}_cam_$now',
      entityId: phaseId,
      actionType:
          mimeType.startsWith('video') ? EvidenceOutboxActionType.uploadVideo : EvidenceOutboxActionType.uploadPhoto,
      state: EvidenceOutboxState.pending,
      localFilePath: staged,
      mimeType: mimeType,
      attemptCount: 0,
      createdAtMs: now,
      updatedAtMs: now,
      idempotencyKey: seed,
      latitude: gps?.latitude,
      longitude: gps?.longitude,
      gpsAccuracy: gps?.gpsAccuracy,
      capturedAtIso: gps?.capturedAt.toIso8601String(),
      payload: payload,
    );
    await _repo.upsertOutbox(item);
    _notifyOutbox(phaseId);
    unawaited(flushQueue());
  }

  /// Project-level evidences (`/projects/:id/evidences`).
  Future<void> enqueueProjectMediaUpload({
    required String projectId,
    required String sourcePath,
    required String mimeType,
    EvidenceGpsData? gps,
    String? note,
    int? camBatchId,
    int? camBatchSize,
  }) async {
    final staged = await UploadQueueStorage.stageFromSource(sourcePath);
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = EvidenceOutboxItem(
      id: '${projectId}_pe_$now',
      entityId: projectId,
      actionType: mimeType.startsWith('video')
          ? EvidenceOutboxActionType.uploadProjectVideo
          : EvidenceOutboxActionType.uploadProjectPhoto,
      state: EvidenceOutboxState.pending,
      localFilePath: staged,
      mimeType: mimeType,
      attemptCount: 0,
      createdAtMs: now,
      updatedAtMs: now,
      idempotencyKey: '${projectId}_${_randomSuffix()}',
      latitude: gps?.latitude,
      longitude: gps?.longitude,
      gpsAccuracy: gps?.gpsAccuracy,
      capturedAtIso: gps?.capturedAt.toIso8601String(),
      payload: <String, dynamic>{
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
        if (camBatchId != null) 'camBatchId': camBatchId,
        if (camBatchSize != null) 'camBatchSize': camBatchSize,
      },
    );
    await _repo.upsertOutbox(item);
    _notifyOutbox(projectId);
    unawaited(flushQueue());
  }

  /// Inspection / scan documents (`/projects/:id/documents`).
  Future<void> enqueueProjectDocumentUpload({
    required String projectId,
    required String sourcePath,
    required String fileName,
    required String docTypeApiValue,
    int? camBatchId,
    int? camBatchSize,
  }) async {
    final staged = await UploadQueueStorage.stageFromSource(sourcePath);
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = EvidenceOutboxItem(
      id: '${projectId}_doc_$now',
      entityId: projectId,
      actionType: EvidenceOutboxActionType.uploadProjectDocument,
      state: EvidenceOutboxState.pending,
      localFilePath: staged,
      mimeType: 'application/octet-stream',
      attemptCount: 0,
      createdAtMs: now,
      updatedAtMs: now,
      idempotencyKey: '${projectId}_doc_${_randomSuffix()}',
      payload: <String, dynamic>{
        'docType': docTypeApiValue,
        'fileName': fileName,
        if (camBatchId != null) 'camBatchId': camBatchId,
        if (camBatchSize != null) 'camBatchSize': camBatchSize,
      },
    );
    await _repo.upsertOutbox(item);
    _notifyOutbox(projectId);
    unawaited(flushQueue());
  }

  String _randomSuffix() =>
      '${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(1 << 20)}';

  void _notifyOutbox(String entityId) {
    if (entityId.isNotEmpty) {
      ref.invalidate(phaseOutboxStatusProvider(entityId));
      final phaseSnap =
          ref.read(phaseExecutionProvider(entityId)).valueOrNull;
      final pid = phaseSnap?.projectId;
      if (pid != null && pid.isNotEmpty) {
        ref.invalidate(projectOutboxStatusProvider(pid));
      }
      ref.invalidate(projectOutboxStatusProvider(entityId));
    }
    ref.invalidate(globalOutboxStatusProvider);
  }

  Future<void> _executeItem(EvidenceOutboxItem item) async {
    switch (item.actionType) {
      case EvidenceOutboxActionType.uploadPhoto:
      case EvidenceOutboxActionType.uploadVideo:
        {
          final path = item.localFilePath;
          final mime = item.mimeType;
          if (path == null || mime == null) {
            throw StateError('Mídia local inválida para upload.');
          }
          if (!await File(path).exists()) {
            throw StateError('Arquivo local não encontrado: $path');
          }
          final ext = path.contains('.') ? '.${path.split('.').last}' : '';
          final storagePath = 'phases/${item.entityId}/${item.idempotencyKey}$ext';
          await SupabaseUpload.uploadFile(
            bucket: 'evidences',
            storagePath: storagePath,
            file: File(path),
            contentType: mime,
            upsert: true,
          );
          ref.read(outboxUploadProgressProvider.notifier).set(item.id, 0.72);
          await _apiClient.dio.post(
            ApiEndpoints.phaseEvidenceRegister(item.entityId),
            data: {
              'storagePath': storagePath,
              'mimeType': mime,
              'size': await File(path).length(),
              if (item.latitude != null) 'latitude': item.latitude,
              if (item.longitude != null) 'longitude': item.longitude,
              if (item.gpsAccuracy != null) 'gpsAccuracy': item.gpsAccuracy,
              if (item.capturedAtIso != null) 'capturedAt': item.capturedAtIso,
            },
            options: Options(headers: {'x-idempotency-key': item.idempotencyKey}),
          );
        }
        break;
      case EvidenceOutboxActionType.uploadProjectPhoto:
      case EvidenceOutboxActionType.uploadProjectVideo:
        {
          final path = item.localFilePath;
          final mime = item.mimeType;
          if (path == null || mime == null) {
            throw StateError('Mídia local inválida para upload.');
          }
          if (!await File(path).exists()) {
            throw StateError('Arquivo local não encontrado: $path');
          }
          final ext = path.contains('.') ? '.${path.split('.').last}' : '';
          final storagePath = 'projects/${item.entityId}/${item.idempotencyKey}$ext';
          await SupabaseUpload.uploadFile(
            bucket: 'evidences',
            storagePath: storagePath,
            file: File(path),
            contentType: mime,
            upsert: true,
          );
          ref.read(outboxUploadProgressProvider.notifier).set(item.id, 0.72);
          final note = item.payload['note'] as String?;
          await _apiClient.dio.post(
            ApiEndpoints.projectEvidencesRegister(item.entityId),
            data: {
              'storagePath': storagePath,
              'mimeType': mime,
              'size': await File(path).length(),
              if (item.latitude != null) 'latitude': item.latitude,
              if (item.longitude != null) 'longitude': item.longitude,
              if (item.gpsAccuracy != null) 'gpsAccuracy': item.gpsAccuracy,
              if (item.capturedAtIso != null) 'capturedAt': item.capturedAtIso,
              if (note != null && note.isNotEmpty) 'note': note,
            },
            options: Options(headers: {'x-idempotency-key': item.idempotencyKey}),
          );
        }
        break;
      case EvidenceOutboxActionType.uploadProjectDocument:
        {
          final path = item.localFilePath;
          if (path == null) {
            throw StateError('Documento local inválido.');
          }
          if (!await File(path).exists()) {
            throw StateError('Arquivo local não encontrado: $path');
          }
          final docType = item.payload['docType'] as String? ?? 'OTHER';
          final displayName = item.payload['fileName'] as String? ??
              path.split(RegExp(r'[\\/]')).last;
          final rawExt = path.split('.').last.toLowerCase();
          final mimeType = switch (rawExt) {
            'jpg' || 'jpeg' => 'image/jpeg',
            'png' => 'image/png',
            'pdf' => 'application/pdf',
            'tiff' || 'tif' => 'image/tiff',
            _ => 'application/octet-stream',
          };
          final ext = path.contains('.') ? '.${path.split('.').last}' : '';
          final storagePath =
              '${item.entityId}/${item.idempotencyKey}$ext';
          await SupabaseUpload.uploadFile(
            bucket: 'documents',
            storagePath: storagePath,
            file: File(path),
            contentType: mimeType,
            upsert: true,
          );
          ref.read(outboxUploadProgressProvider.notifier).set(item.id, 0.72);
          await _apiClient.dio.post(
            ApiEndpoints.projectDocumentsRegister(item.entityId),
            data: {
              'storagePath': storagePath,
              'mimeType': mimeType,
              'size': await File(path).length(),
              'type': docType,
              'fileName': displayName,
            },
            options: Options(headers: {'x-idempotency-key': item.idempotencyKey}),
          );
        }
        break;
      case EvidenceOutboxActionType.submitUnderReview:
        await _apiClient.dio.patch(
          ApiEndpoints.phaseStatus(item.entityId),
          data: {'status': 'under_review'},
          options: Options(
            headers: {'x-idempotency-key': item.idempotencyKey},
          ),
        );
        break;
      case EvidenceOutboxActionType.startPhase:
        try {
          await _apiClient.dio.patch(
            ApiEndpoints.phaseStatus(item.entityId),
            data: {'status': 'in_progress'},
            options: Options(
              headers: {'x-idempotency-key': item.idempotencyKey},
            ),
          );
        } on DioException catch (e) {
          // 400 means the phase is already in_progress (raced with another
          // device). Treat as success.
          if (e.response?.statusCode != 400) rethrow;
        }
        break;
      case EvidenceOutboxActionType.toolCheckout:
        await _apiClient.dio.post(
          ApiEndpoints.toolCheckout(item.entityId),
          data: const {},
          options: Options(
            headers: {'x-idempotency-key': item.idempotencyKey},
          ),
        );
        break;
      case EvidenceOutboxActionType.toolReturn:
        await _apiClient.dio.post(
          ApiEndpoints.toolReturn(item.entityId),
          options: Options(
            headers: {'x-idempotency-key': item.idempotencyKey},
          ),
        );
        break;
      case EvidenceOutboxActionType.evidenceComment:
        final projectId = (item.payload['projectId'] as String?)?.trim();
        final body = <String, dynamic>{
          'content': item.payload['content'] as String? ?? '',
          if (item.payload['voiceUrl'] != null)
            'voiceUrl': item.payload['voiceUrl'],
        };
        final endpoint = (projectId != null && projectId.isNotEmpty)
            ? ApiEndpoints.projectEvidenceComments(projectId, item.entityId)
            : ApiEndpoints.phaseEvidenceComments(item.entityId);
        await _apiClient.dio.post(
          endpoint,
          data: body,
          options: Options(
            headers: {'x-idempotency-key': item.idempotencyKey},
          ),
        );
        break;
      case EvidenceOutboxActionType.phaseSignature:
        await _apiClient.dio.post(
          ApiEndpoints.signatures,
          data: {
            'entityType': 'PHASE_VALIDATION',
            'entityId': item.entityId,
            'signerName': item.payload['signerName'],
            'signerRole': item.payload['signerRole'] ?? 'worker',
            'signatureData': item.payload['signatureData'],
          },
          options: Options(
            headers: {'x-idempotency-key': item.idempotencyKey},
          ),
        );
        break;
    }
  }

  bool _hasConnection(dynamic event) {
    if (event is ConnectivityResult) {
      return event != ConnectivityResult.none;
    }
    if (event is List<ConnectivityResult>) {
      return event.any((e) => e != ConnectivityResult.none);
    }
    return false;
  }
}

final evidenceSyncServiceProvider = Provider<EvidenceSyncService>((ref) {
  final repo = ref.watch(evidenceLocalRepositoryProvider);
  final api = ref.watch(apiClientProvider);
  final service = EvidenceSyncService(ref, repo, api);
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Whole-app outbox status (for the offline banner and tray screen).
final globalOutboxStatusProvider =
    FutureProvider.autoDispose<OutboxAggregate>((ref) async {
  final repo = ref.watch(evidenceLocalRepositoryProvider);
  return repo.aggregate();
});

/// Full list of outbox items (for the tray screen).
final outboxItemsProvider =
    FutureProvider.autoDispose<List<EvidenceOutboxItem>>((ref) async {
  final repo = ref.watch(evidenceLocalRepositoryProvider);
  return repo.listOutbox();
});

/// Live upload fraction (0–1) per outbox row while [EvidenceSyncService] runs.
class OutboxUploadProgressNotifier extends Notifier<Map<String, double>> {
  @override
  Map<String, double> build() => {};

  void set(String id, double value) {
    state = {...state, id: value.clamp(0.0, 1.0)};
  }

  void clear(String id) {
    if (!state.containsKey(id)) return;
    final next = Map<String, double>.from(state)..remove(id);
    state = next;
  }
}

final outboxUploadProgressProvider =
    NotifierProvider<OutboxUploadProgressNotifier, Map<String, double>>(
  OutboxUploadProgressNotifier.new,
);

/// Resolves a 0–1 value for the tray progress bar (null → indeterminate).
double? resolveOutboxItemProgress({
  required EvidenceOutboxItem item,
  required List<EvidenceOutboxItem> all,
  required Map<String, double> liveProgress,
}) {
  if (!EvidenceSyncService.tracksUploadProgress(item.actionType)) return null;

  final live = liveProgress[item.id];
  if (live != null) return live;

  final batchId = item.payload['camBatchId'];
  final batchSize = item.payload['camBatchSize'];
  if (batchId is int && batchSize is int && batchSize > 0) {
    final batch =
        all.where((e) => e.payload['camBatchId'] == batchId).toList();
    final done = batch
        .where((e) => e.state == EvidenceOutboxState.completed)
        .length;
    if (item.state == EvidenceOutboxState.inProgress) {
      return ((done + 0.35) / batchSize).clamp(0.05, 0.95);
    }
    if (item.state == EvidenceOutboxState.pending ||
        item.state == EvidenceOutboxState.retryWait) {
      return (done / batchSize).clamp(0.0, 1.0);
    }
  }

  switch (item.state) {
    case EvidenceOutboxState.pending:
      return 0.0;
    case EvidenceOutboxState.retryWait:
      return 0.12;
    case EvidenceOutboxState.inProgress:
      return null;
    default:
      return null;
  }
}

bool outboxItemShowsProgress(EvidenceOutboxItem item) {
  if (!EvidenceSyncService.tracksUploadProgress(item.actionType)) {
    return false;
  }
  return item.state == EvidenceOutboxState.pending ||
      item.state == EvidenceOutboxState.inProgress ||
      item.state == EvidenceOutboxState.retryWait;
}
