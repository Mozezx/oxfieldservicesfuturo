import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:ox_app_worker/core/storage/local_db.dart';
import 'package:ox_app_worker/core/sync/evidence_sync.dart';
import 'package:ox_app_worker/features/execution/execution_provider.dart';

import '../../test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Outbox repository', () {
    late Database db;
    late EvidenceLocalRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = await openTestDb();
      LocalDb.instance.overrideForTesting(db);
      repo = EvidenceLocalRepository(LocalDb.instance);
    });

    tearDown(() async {
      await db.close();
      await LocalDb.instance.close();
    });

    test('enqueueSubmission preserves media then submit order', () async {
      const draft = EvidenceDraft(
        photoPath: '/tmp/photo.jpg',
        photoMimeType: 'image/jpeg',
        videoPath: '/tmp/video.mp4',
        videoMimeType: 'video/mp4',
      );

      await repo.enqueueSubmission('phase-1', draft);
      final items = await repo.listOutbox();
      expect(items.length, 3);
      expect(items[0].actionType, EvidenceOutboxActionType.uploadPhoto);
      expect(items[1].actionType, EvidenceOutboxActionType.uploadVideo);
      expect(items[2].actionType, EvidenceOutboxActionType.submitUnderReview);
    });

    test('enqueueAction creates pending outbox item', () async {
      final item = await repo.enqueueAction(
        idPrefix: 'phase-2',
        actionType: EvidenceOutboxActionType.startPhase,
        entityId: 'phase-2',
      );
      final stored = await repo.getOutboxItem(item.id);
      expect(stored, isNotNull);
      expect(stored!.state, EvidenceOutboxState.pending);
      expect(stored.actionType, EvidenceOutboxActionType.startPhase);
    });
  });
}

