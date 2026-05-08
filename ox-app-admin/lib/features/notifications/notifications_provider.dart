import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/api_endpoints.dart';

class AdminNotificationItem {
  const AdminNotificationItem({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.readAt,
    this.entityType,
    this.entityId,
    this.metadata,
  });

  final String id;
  final String type;
  final String title;
  final String body;
  final String? readAt;
  final String? entityType;
  final String? entityId;
  final Map<String, dynamic>? metadata;

  bool get isUnread => readAt == null;

  factory AdminNotificationItem.fromJson(Map<String, dynamic> json) => AdminNotificationItem(
        id: json['id'] as String,
        type: json['type']?.toString() ?? 'generic',
        title: json['title']?.toString() ?? 'Notificacao',
        body: json['body']?.toString() ?? '',
        readAt: json['readAt']?.toString(),
        entityType: json['entityType']?.toString(),
        entityId: json['entityId']?.toString(),
        metadata: json['data'] is Map<String, dynamic>
            ? json['data'] as Map<String, dynamic>
            : null,
      );
}

final adminNotificationsProvider = FutureProvider<List<AdminNotificationItem>>((ref) async {
  final res = await ref.read(apiClientProvider).dio.get(ApiEndpoints.notifications);
  final data = res.data;
  if (data is List) {
    return data.whereType<Map<String, dynamic>>().map(AdminNotificationItem.fromJson).toList();
  }
  if (data is Map<String, dynamic>) {
    final items = data['items'];
    if (items is List) {
      return items.whereType<Map<String, dynamic>>().map(AdminNotificationItem.fromJson).toList();
    }
    final nested = data['data'];
    if (nested is List) {
      return nested.whereType<Map<String, dynamic>>().map(AdminNotificationItem.fromJson).toList();
    }
  }
  return const [];
});

final adminUnreadNotificationsProvider = FutureProvider<int>((ref) async {
  final res =
      await ref.read(apiClientProvider).dio.get(ApiEndpoints.notificationsUnreadCount);
  final data = res.data;
  if (data is Map<String, dynamic>) {
    return (data['count'] as num?)?.toInt() ?? 0;
  }
  return 0;
});

Future<void> markAdminNotificationRead(WidgetRef ref, String id) async {
  await ref.read(apiClientProvider).dio.patch(ApiEndpoints.notificationRead(id));
  ref.invalidate(adminNotificationsProvider);
  ref.invalidate(adminUnreadNotificationsProvider);
}

Future<void> markAllAdminNotificationsRead(WidgetRef ref) async {
  await ref.read(apiClientProvider).dio.patch(ApiEndpoints.notificationsReadAll);
  ref.invalidate(adminNotificationsProvider);
  ref.invalidate(adminUnreadNotificationsProvider);
}

Future<void> sendAdminNotification(
  WidgetRef ref, {
  required String type,
  required String title,
  required String body,
  String? userEmail,
  String? role,
}) async {
  await ref.read(apiClientProvider).dio.post(
        ApiEndpoints.notifications,
        data: {
          'type': type,
          'title': title,
          'body': body,
          if (userEmail != null && userEmail.isNotEmpty) 'userEmail': userEmail,
          if (role != null && role.isNotEmpty) 'role': role,
        },
      );
  ref.invalidate(adminNotificationsProvider);
  ref.invalidate(adminUnreadNotificationsProvider);
}
