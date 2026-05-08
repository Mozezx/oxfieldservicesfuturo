import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

void goThenPushDetail(
  GoRouter router, {
  required String basePath,
  required String detailPath,
}) {
  router.go(basePath);
  WidgetsBinding.instance.addPostFrameCallback((_) => router.push(detailPath));
}

Map<String, dynamic>? _decodedPayload(Map<String, dynamic> data) {
  final raw = data['payload'];
  if (raw is String && raw.isNotEmpty) {
    try {
      final m = jsonDecode(raw);
      if (m is Map<String, dynamic>) return m;
    } catch (_) {}
  }
  return null;
}

/// FCM `data` — `worker_*`, `phase_client_commented` (F5).
bool handleAdminFcmAssignmentRoutes(
  GoRouter router,
  Map<String, dynamic> data,
) {
  final type = data['type']?.toString() ?? '';
  final extra = _decodedPayload(data);

  String projectIdForPhaseComment() {
    final fromExtra = extra?['projectId'];
    if (fromExtra is String && fromExtra.isNotEmpty) return fromExtra;
    final direct = data['projectId'];
    if (direct is String && direct.isNotEmpty) return direct;
    return '';
  }

  switch (type) {
    case 'worker_assigned_to_project':
    case 'worker_removed_from_project':
      final pid = (data['entityId'] ?? data['projectId'])?.toString().trim() ?? '';
      if (pid.isEmpty) return false;
      goThenPushDetail(
        router,
        basePath: '/projects',
        detailPath: '/projects/$pid',
      );
      return true;
    case 'phase_client_commented':
      final pid = projectIdForPhaseComment();
      if (pid.isEmpty) return false;
      goThenPushDetail(
        router,
        basePath: '/projects',
        detailPath: '/projects/$pid',
      );
      return true;
    default:
      return false;
  }
}

/// Lista in-app — mesmos tipos; [metadata] é o campo `data` da API.
bool handleAdminNotificationListTap(
  GoRouter router, {
  required String type,
  String? entityId,
  Map<String, dynamic>? metadata,
}) {
  switch (type) {
    case 'worker_assigned_to_project':
    case 'worker_removed_from_project':
      final pid = entityId?.trim() ?? '';
      if (pid.isEmpty) return false;
      goThenPushDetail(
        router,
        basePath: '/projects',
        detailPath: '/projects/$pid',
      );
      return true;
    case 'phase_client_commented':
      final pid = (metadata?['projectId'] as String?)?.trim() ?? '';
      if (pid.isEmpty) return false;
      goThenPushDetail(
        router,
        basePath: '/projects',
        detailPath: '/projects/$pid',
      );
      return true;
    default:
      return false;
  }
}
