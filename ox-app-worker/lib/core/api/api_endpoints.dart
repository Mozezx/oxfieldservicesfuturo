class ApiEndpoints {
  ApiEndpoints._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://192.168.1.18:3000',
  );

  /// Corrige URLs de mídia com localhost para o host da API do app.
  static String resolvePublicMediaUrl(String url) {
    try {
      final u = Uri.parse(url);
      if (u.host == 'localhost' || u.host == '127.0.0.1') {
        final b = Uri.parse(baseUrl);
        final targetPort = u.hasPort ? u.port : b.port;
        return u
            .replace(scheme: b.scheme, host: b.host, port: targetPort)
            .toString();
      }
    } catch (_) {}
    return url;
  }

  static const authSync = '/auth/sync';
  static const authMe = '/auth/me';

  // Worker AI assistant (chat + vision + voz) e feedback de UI
  static const workerAgentChat = '/worker/agent/chat';
  static const workerAgentUpload = '/worker/agent/upload';
  static const workerAgentTranscribe = '/worker/agent/transcribe';
  static const workerAgentThreads = '/worker/agent/threads';
  static String workerAgentThreadById(String id) => '/worker/agent/threads/$id';
  static const workerFeedback = '/worker/feedback';

  // Worker profile
  static const workerMe = '/workers/me';
  static const workerMyCrewContext = '/workers/me/crew-context';
  static const workerRatings = '/workers/me/ratings';
  static const workerMyLocation = '/workers/me/location';
  static const projectsRecentWorkImages = '/projects/recent-work-images';
  static String projectWorkerVisibleLabels(String projectId) =>
      '/projects/$projectId/worker-visible-labels';

  // Jobs (matching)
  static String jobCandidates(String projectId) =>
      '/matching/$projectId/candidates';

  // Projects (for active job execution)
  static const projects = '/projects';
  static String projectById(String id) => '/projects/$id';
  static String projectTimeline(String id) => '/projects/$id/timeline';
  static String projectDocuments(String id) => '/projects/$id/documents';
  static String projectDocumentsRegister(String id) => '/projects/$id/documents/register';
  static String projectEvidences(String id) => '/projects/$id/evidences';
  static String projectEvidencesRegister(String id) => '/projects/$id/evidences/register';
  static String projectChecklist(String id) => '/projects/$id/checklist';

  // Phases
  static String projectPhases(String projectId) =>
      '/projects/$projectId/phases';
  static String phaseById(String id) => '/phases/$id';
  static String phaseStatus(String id) => '/phases/$id/status';
  static String phaseEvidence(String id) => '/phases/$id/evidence';
  static String phaseEvidenceRegister(String id) => '/phases/$id/evidence/register';
  static String phaseEvidenceList(String id) => '/phases/$id/evidence';
  static String phaseEvidenceComments(String evidenceId) =>
      '/phase-evidence/$evidenceId/comments';
  static String phaseEvidenceCommentById(String commentId) =>
      '/phase-evidence/comments/$commentId';
  static String projectEvidenceComments(String projectId, String evidenceId) =>
      '/projects/$projectId/evidences/$evidenceId/comments';
  static String projectEvidenceCommentById(String projectId, String commentId) =>
      '/projects/$projectId/evidences/comments/$commentId';
  static String phaseEvidenceAiCaption(String evidenceId) =>
      '/phase-evidence/$evidenceId/ai-caption';
  static String phaseAiChecklist(String phaseId) =>
      '/phases/$phaseId/ai-checklist';
  static const signatures = '/signatures';
  static String entitySignatures(String entityType, String entityId) =>
      '/signatures/$entityType/$entityId';

  // Contracts
  static const contracts = '/contracts';
  static String contractById(String id) => '/contracts/$id';
  static String contractSign(String id) => '/contracts/$id/sign';
  static String contractByProject(String projectId) =>
      '/contracts/project/$projectId';

  // Payments (histórico do worker)
  static const paymentsHistory = '/payments/me';
  static String paymentEscrow(String contractId) =>
      '/payments/escrow/$contractId';

  // Stripe Connect (worker)
  static const paymentsConnectAccount = '/payments/worker-account';
  static const paymentsConnectOnboarding =
      '/payments/worker-account/onboarding';
  static const paymentsConnectStatus = '/payments/worker-account/status';

  // Predefined skills
  static const skills = '/skills';

  // Tools checkout
  static const toolCategories = '/tools/categories';
  static const tools = '/tools';
  static String toolCheckout(String id) => '/tools/$id/checkout';
  static String toolReturn(String id) => '/tools/$id/return';
  static const toolCheckouts = '/tools/checkouts';
  static String toolById(String id) => '/tools/$id';

  // Tool requisitions (shopping orders)
  static const toolRequisitions = '/tools/requisitions';
  static String toolRequisitionById(String id) => '/tools/requisitions/$id';

  // FCM
  static const usersFcmToken = '/users/fcm-token';
  static const usersDeviceTokens = '/users/device-tokens';
  static const usersPreferredLocale = '/users/preferred-locale';
  static const usersAvatarUrl = '/users/avatar-url';

  static const notifications = '/notifications';
  static const notificationsUnreadCount = '/notifications/unread-count';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const notificationsReadAll = '/notifications/read-all';

  // Phase time tracking (M2 backend; M6 client).
  static String timeTrackingStartSession(String phaseId) =>
      '/time-tracking/phases/$phaseId/sessions';
  static String timeTrackingAppendSegment(String sessionId) =>
      '/time-tracking/sessions/$sessionId/segments';
  static String timeTrackingGeofenceEvents(String sessionId) =>
      '/time-tracking/sessions/$sessionId/geofence-events';
  static String timeTrackingLocationPings(String sessionId) =>
      '/time-tracking/sessions/$sessionId/location-pings';
  static String timeTrackingCloseSession(String sessionId) =>
      '/time-tracking/sessions/$sessionId/close';
  static String timeTrackingSummary(String phaseId) =>
      '/time-tracking/phases/$phaseId/time-summary';
}
