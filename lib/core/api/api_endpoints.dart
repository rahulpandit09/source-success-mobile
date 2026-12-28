class ApiEndpoints {
  ApiEndpoints._();

  // Health
  static const String health = '/health';

  // Authentication
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String logoutAll = '/auth/logout-all';
  static const String me = '/auth/me';
  static const String changePassword = '/auth/change-password';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String sessions = '/auth/sessions';
  static String sessionById(String sessionId) => '/auth/sessions/$sessionId';

  // Locations
  static const String locationStates = '/locations/states';
  static const String locationDistricts = '/locations/districts';

  // Profile
  static const String profileImage = '/profile/image';
  static String profileImageByFilename(String filename) =>
      '/profile/images/$filename';

  // User Management (Tutor only)
  static const String users = '/users';
  static String userById(String userId) => '/users/$userId';
  static String userStatus(String userId) => '/users/$userId/status';

  // Role & Permission Management (Tutor only)
  static const String adminRoles = '/admin/roles';
  static const String adminPermissions = '/admin/permissions';
  static String rolePermissions(String roleId) =>
      '/admin/roles/$roleId/permissions';

  // Navigation Management (Tutor only)
  static const String adminNavigation = '/admin/navigation';
  static String adminNavigationById(String navigationId) =>
      '/admin/navigation/$navigationId';
  static String adminNavigationStatus(String navigationId) =>
      '/admin/navigation/$navigationId/status';
  static String roleNavigation(String roleId) =>
      '/admin/roles/$roleId/navigation';
}
