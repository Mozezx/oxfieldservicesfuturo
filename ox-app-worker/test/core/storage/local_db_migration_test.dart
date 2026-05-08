import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:ox_app_worker/core/storage/local_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalDb migration', () {
    setUp(() async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      SharedPreferences.setMockInitialValues({
        'evidence_outbox_items': jsonEncode([
          {
            'id': 'legacy-1',
            'phaseId': 'phase-legacy',
            'actionType': 'uploadPhoto',
            'state': 'pending',
            'attemptCount': 0,
            'createdAtMs': 100,
            'updatedAtMs': 100,
            'idempotencyKey': 'k1',
          }
        ]),
        'evidence_draft_phase-legacy': jsonEncode({
          'photoPath': '/tmp/a.jpg',
          'photoMimeType': 'image/jpeg',
        }),
      });
      await LocalDb.instance.close();
    });

    test('migrates shared preferences outbox and drafts once', () async {
      final db = await LocalDb.instance.db;
      final outbox = await db.query('outbox', where: 'id = ?', whereArgs: ['legacy-1']);
      final drafts = await db.query(
        'evidence_drafts',
        where: 'phase_id = ?',
        whereArgs: ['phase-legacy'],
      );
      expect(outbox, isNotEmpty);
      expect(drafts, isNotEmpty);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('local_db_migrated'), isTrue);
    });
  });
}

