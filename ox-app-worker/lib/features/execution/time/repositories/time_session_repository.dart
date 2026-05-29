import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/storage/local_db.dart';
import '../models/time_segment.dart';
import '../models/time_session.dart';
import 'time_api_client.dart';

/// Single source of truth for the local representation of a phase time
/// session. Persists to sqflite so a force-quit / device restart can rebuild
/// the active-session state without an extra round-trip.
///
/// HTTP delivery is delegated to [TimeApiClient]. M6 calls it inline and
/// tolerates failures (local rows survive). M7 will wrap the API client with
/// a retry queue.
class TimeSessionRepository {
  TimeSessionRepository({
    required LocalDb localDb,
    required TimeApiClient api,
  })  : _localDb = localDb,
        _api = api;

  final LocalDb _localDb;
  final TimeApiClient _api;

  TimeApiClient get api => _api;

  // -------------------- session-level reads --------------------

  /// Returns the currently-active local session for [workerUserId] (if any).
  /// At most one ACTIVE session per worker is supported by the M6 notifier.
  Future<TimeSession?> findActiveForWorker(String workerUserId) async {
    final db = await _localDb.db;
    final rows = await db.query(
      'phase_time_sessions',
      where: 'worker_user_id = ? AND status = ?',
      whereArgs: [workerUserId, 'ACTIVE'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final session = TimeSession.fromRow(rows.first);
    final segments = await _loadSegments(session.id);
    return TimeSession.fromRow(rows.first, segments: segments);
  }

  /// Returns the active local session for [phaseId] / [workerUserId] (if any).
  Future<TimeSession?> findActiveForPhase({
    required String phaseId,
    required String workerUserId,
  }) async {
    final db = await _localDb.db;
    final rows = await db.query(
      'phase_time_sessions',
      where: 'phase_id = ? AND worker_user_id = ? AND status = ?',
      whereArgs: [phaseId, workerUserId, 'ACTIVE'],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final segments = await _loadSegments(rows.first['id'] as String);
    return TimeSession.fromRow(rows.first, segments: segments);
  }

  Future<List<TimeSegment>> _loadSegments(String sessionId) async {
    final db = await _localDb.db;
    final rows = await db.query(
      'phase_time_segments',
      where: 'session_id = ?',
      whereArgs: [sessionId],
      orderBy: 'started_at ASC',
    );
    return rows.map(TimeSegment.fromRow).toList();
  }

  // -------------------- writes --------------------

  /// Inserts or updates the session row. Idempotent on `id`.
  Future<void> upsertSession(TimeSession session) async {
    final db = await _localDb.db;
    await db.insert(
      'phase_time_sessions',
      session.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Inserts or replaces a segment row. Idempotent on `id`.
  Future<void> upsertSegment(TimeSegment segment) async {
    final db = await _localDb.db;
    await db.insert(
      'phase_time_segments',
      segment.toRow(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Replaces all segments of [sessionId] in a single transaction.
  /// Used after a server-side reload (e.g. resume on app boot).
  Future<void> replaceSegments(String sessionId, List<TimeSegment> segments) async {
    final db = await _localDb.db;
    await db.transaction((txn) async {
      await txn.delete(
        'phase_time_segments',
        where: 'session_id = ?',
        whereArgs: [sessionId],
      );
      for (final s in segments) {
        await txn.insert(
          'phase_time_segments',
          s.toRow(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  /// Marks all sessions for [workerUserId] as CLOSED. Used on logout to avoid
  /// the next signed-in worker resuming someone else's timer.
  Future<void> closeAllForWorker(String workerUserId) async {
    final db = await _localDb.db;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.update(
      'phase_time_sessions',
      {'status': 'CLOSED', 'closed_at': now, 'updated_at': now},
      where: 'worker_user_id = ? AND status = ?',
      whereArgs: [workerUserId, 'ACTIVE'],
    );
  }

  /// Marks a single session as CLOSED in the local DB without contacting the
  /// backend. Used to discard ghost sessions whose phase was deleted remotely.
  Future<void> closeSessionLocally(String sessionId) async {
    final db = await _localDb.db;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.update(
      'phase_time_sessions',
      {'status': 'CLOSED', 'closed_at': now, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [sessionId],
    );
  }
}

final timeApiClientProvider = Provider<TimeApiClient>((ref) {
  return TimeApiClient(ref.watch(apiClientProvider));
});

final timeSessionRepositoryProvider = Provider<TimeSessionRepository>((ref) {
  return TimeSessionRepository(
    localDb: ref.watch(localDbProvider),
    api: ref.watch(timeApiClientProvider),
  );
});
