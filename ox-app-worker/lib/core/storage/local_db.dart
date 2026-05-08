import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// Single sqflite-backed source of truth for offline-first features:
/// - `cache_entries`: KV store for read snapshots (stale-while-revalidate).
/// - `outbox`: queued write actions (uploads, submits, status changes).
/// - `evidence_drafts`: per-phase capture drafts (photos, video, GPS, checklist).
class LocalDb {
  LocalDb._();
  static final LocalDb instance = LocalDb._();

  Database? _db;
  Future<Database>? _opening;

  Future<Database> get db async {
    if (_db != null) return _db!;
    return _opening ??= _open();
  }

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'ox_worker.db');
    final database = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE cache_entries (
            key TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            fetched_at INTEGER NOT NULL,
            ttl_ms INTEGER
          )
        ''');
        await db.execute('''
          CREATE TABLE outbox (
            id TEXT PRIMARY KEY,
            action_type TEXT NOT NULL,
            entity_id TEXT,
            payload TEXT NOT NULL,
            state TEXT NOT NULL,
            attempt_count INTEGER NOT NULL DEFAULT 0,
            next_attempt_at INTEGER,
            last_error TEXT,
            idempotency_key TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_outbox_state ON outbox(state, next_attempt_at)',
        );
        await db.execute(
          'CREATE INDEX idx_outbox_entity ON outbox(entity_id)',
        );
        await db.execute('''
          CREATE TABLE evidence_drafts (
            phase_id TEXT PRIMARY KEY,
            payload TEXT NOT NULL,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
    _db = database;
    await _maybeMigrateFromSharedPreferences(database);
    return database;
  }

  /// One-shot migration from the old SharedPreferences-based outbox/drafts.
  /// Safe to run on every boot — guarded by a `local_db_migrated` flag.
  Future<void> _maybeMigrateFromSharedPreferences(Database database) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('local_db_migrated') == true) return;

    final now = DateTime.now().millisecondsSinceEpoch;

    final outboxRaw = prefs.getString('evidence_outbox_items');
    if (outboxRaw != null && outboxRaw.isNotEmpty) {
      try {
        final list = jsonDecode(outboxRaw) as List<dynamic>;
        await database.transaction((txn) async {
          for (final item in list) {
            if (item is! Map<String, dynamic>) continue;
            final id = item['id'] as String?;
            if (id == null) continue;
            await txn.insert(
              'outbox',
              {
                'id': id,
                'action_type': item['actionType'] as String? ?? 'unknown',
                'entity_id': item['phaseId'] as String?,
                'payload': jsonEncode(item),
                'state': item['state'] as String? ?? 'pending',
                'attempt_count': item['attemptCount'] as int? ?? 0,
                'next_attempt_at': item['nextAttemptAtMs'] as int?,
                'last_error': item['lastError'] as String?,
                'idempotency_key':
                    item['idempotencyKey'] as String? ?? 'legacy-$id',
                'created_at': item['createdAtMs'] as int? ?? now,
                'updated_at': item['updatedAtMs'] as int? ?? now,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        });
      } catch (_) {
        // Best-effort; do not block app boot on migration errors.
      }
    }

    final keys = prefs.getKeys().where((k) => k.startsWith('evidence_draft_'));
    if (keys.isNotEmpty) {
      try {
        await database.transaction((txn) async {
          for (final key in keys) {
            final phaseId = key.substring('evidence_draft_'.length);
            final raw = prefs.getString(key);
            if (raw == null || raw.isEmpty) continue;
            await txn.insert(
              'evidence_drafts',
              {
                'phase_id': phaseId,
                'payload': raw,
                'updated_at': now,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        });
      } catch (_) {
        // Best-effort.
      }
    }

    await prefs.setBool('local_db_migrated', true);
  }

  Future<void> close() async {
    final database = _db;
    _db = null;
    _opening = null;
    await database?.close();
  }

  /// Remove um snapshot de `cache_entries` para o próximo read ir à rede
  /// (ex.: após PATCH ou pull-to-refresh).
  Future<void> evictApiCacheKey(String key) async {
    final database = await db;
    await database.delete(
      'cache_entries',
      where: 'key = ?',
      whereArgs: [key],
    );
  }

  /// Apaga dados persistidos da sessão no logout (cache da API, fila de sync,
  /// rascunhos de evidência) para o próximo utilizador nunca ver dados da conta anterior.
  Future<void> clearSessionDataOnLogout() async {
    final database = await db;
    await database.delete('cache_entries');
    await database.delete('outbox');
    await database.delete('evidence_drafts');
  }

  /// Test seam: allows tests to inject an in-memory or temp-path database
  /// without touching the device path resolver.
  void overrideForTesting(Database database) {
    _db = database;
    _opening = Future.value(database);
  }
}

final localDbProvider = Provider<LocalDb>((_) => LocalDb.instance);
