import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';
import '../../core/cache/cached_remote.dart';
import '../../core/storage/local_db.dart';

class NotificationItem {
  NotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.entityType,
    this.entityId,
    this.readAt,
    required this.createdAt,
    this.metadata,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final String? entityType;
  final String? entityId;
  final String? readAt;
  final String createdAt;
  final Map<String, dynamic>? metadata;

  bool get isUnread => readAt == null;

  factory NotificationItem.fromJson(Map<String, dynamic> json) {
    return NotificationItem(
      id: json['id'] as String,
      type: json['type'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      entityType: json['entityType'] as String?,
      entityId: json['entityId'] as String?,
      readAt: json['readAt'] as String?,
      createdAt: json['createdAt'] as String,
      metadata: json['data'] as Map<String, dynamic>?,
    );
  }
}

final notificationsListProvider =
    FutureProvider<List<NotificationItem>>((ref) async {
  final dio = ref.watch(apiClientProvider).dio;
  final result = await cachedRemote<List<NotificationItem>>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:notifications:list',
    freshness: const Duration(minutes: 1),
    fetch: () async {
      final res = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.notifications,
        queryParameters: const {'limit': 50},
      );
      final items = res.data?['items'] as List<dynamic>? ?? [];
      return items
          .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
          .toList();
    },
    decode: (json) => (json as List<dynamic>)
        .map((e) => NotificationItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    encode: (items) => items
        .map(
          (e) => {
            'id': e.id,
            'type': e.type,
            'title': e.title,
            'body': e.body,
            'entityType': e.entityType,
            'entityId': e.entityId,
            'readAt': e.readAt,
            'createdAt': e.createdAt,
            'data': e.metadata,
          },
        )
        .toList(),
  );
  return result.data;
});

final unreadNotificationsCountProvider = FutureProvider<int>((ref) async {
  final dio = ref.watch(apiClientProvider).dio;
  final result = await cachedRemote<int>(
    localDb: ref.read(localDbProvider),
    cacheKey: 'worker:notifications:unreadCount',
    freshness: const Duration(minutes: 1),
    fetch: () async {
      final res = await dio.get<Map<String, dynamic>>(
        ApiEndpoints.notificationsUnreadCount,
      );
      return (res.data?['count'] as num?)?.toInt() ?? 0;
    },
    decode: (json) => (json as num).toInt(),
    encode: (count) => count,
  );
  return result.data;
});

Future<void> markNotificationRead(WidgetRef ref, String id) async {
  final dio = ref.read(apiClientProvider).dio;
  await dio.patch(ApiEndpoints.notificationRead(id));
  ref.invalidate(notificationsListProvider);
  ref.invalidate(unreadNotificationsCountProvider);
}

Future<void> markAllNotificationsRead(WidgetRef ref) async {
  final dio = ref.read(apiClientProvider).dio;
  await dio.patch(ApiEndpoints.notificationsReadAll);
  ref.invalidate(notificationsListProvider);
  ref.invalidate(unreadNotificationsCountProvider);
}
