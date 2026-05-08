import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<Database> openTestDb() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final db = await databaseFactory.openDatabase(
    inMemoryDatabasePath,
    options: OpenDatabaseOptions(
      version: 1,
      onCreate: (db, _) async {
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
    ),
  );
  return db;
}

