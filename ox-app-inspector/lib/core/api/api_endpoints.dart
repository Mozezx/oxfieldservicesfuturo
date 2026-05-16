class ApiEndpoints {
  ApiEndpoints._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.oxfieldservices.org',
  );

  static String resolvePublicMediaUrl(String url) {
    try {
      final u = Uri.parse(url);
      if (u.host == 'localhost' || u.host == '127.0.0.1') {
        final b = Uri.parse(baseUrl);
        final targetPort = u.hasPort ? u.port : b.port;
        return u.replace(scheme: b.scheme, host: b.host, port: targetPort).toString();
      }
    } catch (_) {}
    return url;
  }

  static const authSync = '/auth/sync';
  static const authMe = '/auth/me';

  // Inspector
  static const inspectorPendingReviews = '/inspector/pending-reviews';
  static const inspectorActivePhases = '/inspector/active-phases';
  static String inspectorReviewPhase(String phaseId) =>
      '/inspector/phases/$phaseId/review';

  // Phases (read)
  static String phaseById(String id) => '/phases/$id';
  static String projectPhases(String projectId) => '/projects/$projectId/phases';

  // Projects (read)
  static String projectById(String id) => '/projects/$id';

  // Notifications
  static const notifications = '/notifications';
  static const notificationsUnreadCount = '/notifications/unread-count';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const notificationsReadAll = '/notifications/read-all';

  // FCM / device tokens
  static const usersFcmToken = '/users/fcm-token';
  static const usersDeviceTokens = '/users/device-tokens';
}
