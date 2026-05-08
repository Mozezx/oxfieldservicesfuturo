import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';

import 'package:ox_app_worker/core/cache/cached_remote.dart';
import 'package:ox_app_worker/core/storage/local_db.dart';

import '../../test_db.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cachedRemote', () {
    late Database db;
    setUp(() async {
      db = await openTestDb();
      LocalDb.instance.overrideForTesting(db);
    });

    tearDown(() async {
      await db.close();
      await LocalDb.instance.close();
    });

    test('returns fresh fetch and persists cache', () async {
      var calls = 0;
      final result = await cachedRemote<int>(
        localDb: LocalDb.instance,
        cacheKey: 'k1',
        freshness: const Duration(minutes: 5),
        fetch: () async {
          calls++;
          return 42;
        },
        decode: (json) => json as int,
        encode: (value) => value,
      );
      expect(result.data, 42);
      expect(result.isStale, isFalse);
      expect(calls, 1);
    });

    test('returns stale cache when fetch fails', () async {
      await db.insert('cache_entries', {
        'key': 'k2',
        'payload': '7',
        'fetched_at': 1,
        'ttl_ms': 1,
      });
      final result = await cachedRemote<int>(
        localDb: LocalDb.instance,
        cacheKey: 'k2',
        freshness: const Duration(milliseconds: 1),
        fetch: () async => throw DioException(
          requestOptions: RequestOptions(path: '/'),
          type: DioExceptionType.connectionError,
        ),
        decode: (json) => json as int,
        encode: (value) => value,
      );
      expect(result.data, 7);
      expect(result.isStale, isTrue);
    });
  });
}

