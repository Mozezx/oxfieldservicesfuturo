class ApiEndpoints {
  ApiEndpoints._();

  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static const authSync = '/auth/sync';
  static const authMe = '/auth/me';
  static const usersDeviceTokens = '/users/device-tokens';
  static const projects = '/projects';
  static const workers = '/workers';
  static const payments = '/payments';
  static const tools = '/tools';
  static const toolsCategories = '/tools/categories';
  static const toolsCheckouts = '/tools/checkouts';
  static const skills = '/skills';
  static const notifications = '/notifications';
  static const notificationsUnreadCount = '/notifications/unread-count';
  static const notificationsReadAll = '/notifications/read-all';
  static const adminClientsLookupOrCreate = '/admin/clients/lookup-or-create';

  static String projectById(String id) => '/projects/$id';
  static String workerById(String id) => '/workers/$id';
  static String notificationRead(String id) => '/notifications/$id/read';

  static String projectAssignments(String projectId) =>
      '/projects/$projectId/assignments';
  static String projectUnassign(String projectId, String workerId) =>
      '/projects/$projectId/assignments/$workerId';

  static const String crews = '/crews';
  static String crewDetail(String crewId) => '/crews/$crewId';
  static String crewMembers(String crewId) => '/crews/$crewId/members';
  static String crewMemberRemove(String crewId, String workerId) =>
      '/crews/$crewId/members/$workerId';
  static String assignCrewToProject(String projectId) =>
      '/projects/$projectId/assign-crew';
}
