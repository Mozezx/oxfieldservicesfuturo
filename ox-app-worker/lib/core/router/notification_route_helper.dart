import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Empilha [detailPath] sobre [basePath] para que o utilizador possa voltar
/// (ex.: abrir detalhe a partir de push sem substituir a lista com `go` só no detalhe).
void goThenPushDetail(
  GoRouter router, {
  required String basePath,
  required String detailPath,
}) {
  router.go(basePath);
  WidgetsBinding.instance.addPostFrameCallback((_) {
    router.push(detailPath);
  });
}

/// FCM `data` — tipos `worker_assigned_to_project` / `worker_removed_from_project` (F5).
/// Devolve `true` se tratou a navegação.
bool handleWorkerFcmAssignmentRoutes(
  GoRouter router,
  Map<String, dynamic> data,
) {
  final type = data['type']?.toString() ?? '';
  final projectId =
      (data['entityId'] ?? data['projectId'])?.toString().trim() ?? '';

  switch (type) {
    case 'worker_assigned_to_project':
      if (projectId.isEmpty) return false;
      goThenPushDetail(
        router,
        basePath: '/home',
        detailPath: '/jobs/$projectId',
      );
      return true;
    case 'worker_removed_from_project':
      router.go('/home');
      return true;
    default:
      return false;
  }
}

/// Lista in-app (GET /notifications) — mesmos tipos que [handleWorkerFcmAssignmentRoutes].
bool handleWorkerNotificationListTap(
  GoRouter router, {
  required String type,
  String? entityId,
  Map<String, dynamic>? metadata,
}) {
  final projectId = (entityId ?? metadata?['projectId'] as String?)?.trim() ?? '';
  switch (type) {
    case 'worker_assigned_to_project':
      if (projectId.isEmpty) return false;
      goThenPushDetail(
        router,
        basePath: '/home',
        detailPath: '/jobs/$projectId',
      );
      return true;
    case 'worker_removed_from_project':
      router.go('/home');
      return true;
    default:
      return false;
  }
}
