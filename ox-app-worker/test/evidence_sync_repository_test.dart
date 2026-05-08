import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:ox_app_worker/core/storage/local_db.dart';
import 'package:ox_app_worker/core/sync/evidence_sync.dart';
import 'package:ox_app_worker/features/execution/execution_provider.dart';
import 'test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EvidenceLocalRepository', () {
    late EvidenceLocalRepository repo;
    late Database db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = await openTestDb();
      LocalDb.instance.overrideForTesting(db);
      repo = EvidenceLocalRepository();
    });

    tearDown(() async {
      await db.close();
      await LocalDb.instance.close();
    });

    test('persists and restores draft', () async {
      const draft = EvidenceDraft(
        photoPath: '/tmp/photo.jpg',
        photoMimeType: 'image/jpeg',
        videoPath: '/tmp/video.mp4',
        videoMimeType: 'video/mp4',
      );

      await repo.saveDraft('phase-1', draft);
      final restored = await repo.readDraft('phase-1');

      expect(restored.photoPath, draft.photoPath);
      expect(restored.videoPath, draft.videoPath);
      expect(restored.hasRequiredMedia, isTrue);
    });

    test('enqueueSubmission creates transactional outbox items', () async {
      const draft = EvidenceDraft(
        photoPath: '/tmp/photo.jpg',
        photoMimeType: 'image/jpeg',
        videoPath: '/tmp/video.mp4',
        videoMimeType: 'video/mp4',
      );

      await repo.enqueueSubmission('phase-2', draft);
      final items = await repo.listOutbox();

      expect(items.length, 3);
      expect(items[0].actionType, EvidenceOutboxActionType.uploadPhoto);
      expect(items[1].actionType, EvidenceOutboxActionType.uploadVideo);
      expect(items[2].actionType, EvidenceOutboxActionType.submitUnderReview);
      expect(items.every((i) => i.state == EvidenceOutboxState.pending), isTrue);
      expect(
        items.map((i) => i.idempotencyKey).toSet().length,
        3,
      );
    });
  });
}
