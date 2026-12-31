import 'package:material_ui/material_ui.dart';

import '../../features/academic/presentation/module_foundation_screen.dart';
import '../../features/dashboard/presentation/student_dashboard.dart';
import '../../features/dashboard/presentation/teacher_dashboard.dart';
import '../../features/dashboard/presentation/tutor_dashboard.dart';
import '../../features/navigation_management/presentation/navigation_management_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/role_management/presentation/roles_permissions_screen.dart';
import '../../features/settings/presentation/appearance_settings_screen.dart';
import '../../features/user_management/presentation/users_list_screen.dart';
import '../permissions/permission_checker.dart';

typedef RouteWidgetBuilder = Widget Function(
  BuildContext context,
  PermissionChecker checker,
  ValueChanged<String> onNavigate,
);

class AppRouteDefinition {
  final String path;
  final String title;
  final IconData icon;
  final String? requiredPermission;
  final List<String> allowedRoles;
  final RouteWidgetBuilder builder;

  const AppRouteDefinition({
    required this.path,
    required this.title,
    required this.icon,
    this.requiredPermission,
    this.allowedRoles = const [],
    required this.builder,
  });
}

/// Centralized registry mapping verified backend route strings to Flutter
/// screens with explicit RBAC requirements.
class RouteRegistry {
  RouteRegistry._();

  static String normalize(String route) {
    final trimmed = route.trim().split('?').first;
    if (trimmed.isEmpty) return '';
    final withSlash = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    if (withSlash.length > 1 && withSlash.endsWith('/')) {
      return withSlash.substring(0, withSlash.length - 1);
    }
    return withSlash;
  }

  static final Map<String, AppRouteDefinition> _routes = {
    '/dashboard': AppRouteDefinition(
      path: '/dashboard',
      title: 'Dashboard',
      icon: Icons.home_outlined,
      builder: (context, checker, onNavigate) {
        return switch (checker.primaryDashboardRole) {
          'TUTOR' => TutorDashboard(onSelectRoute: onNavigate),
          'TEACHER' => TeacherDashboard(onSelectRoute: onNavigate),
          _ => StudentDashboard(onSelectRoute: onNavigate),
        };
      },
    ),
    '/profile': AppRouteDefinition(
      path: '/profile',
      title: 'Profile',
      icon: Icons.person_outline,
      builder: (_, _, _) => const ProfileScreen(),
    ),

    // Administration routes (Tutor-only endpoints in OpenAPI).
    '/users': AppRouteDefinition(
      path: '/users',
      title: 'User Management',
      icon: Icons.people_outline,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const UsersListScreen(),
    ),
    '/admin/users': AppRouteDefinition(
      path: '/admin/users',
      title: 'User Management',
      icon: Icons.people_outline,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const UsersListScreen(),
    ),
    '/admin/teachers': AppRouteDefinition(
      path: '/admin/teachers',
      title: 'Teachers',
      icon: Icons.person_outline,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const UsersListScreen(initialRoleFilter: 'TEACHER'),
    ),
    '/admin/students': AppRouteDefinition(
      path: '/admin/students',
      title: 'Students',
      icon: Icons.school_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const UsersListScreen(initialRoleFilter: 'STUDENT'),
    ),
    '/roles': AppRouteDefinition(
      path: '/roles',
      title: 'Roles & Permissions',
      icon: Icons.admin_panel_settings_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const RolesPermissionsScreen(initialTabIndex: 0),
    ),
    '/admin/roles': AppRouteDefinition(
      path: '/admin/roles',
      title: 'Roles & Permissions',
      icon: Icons.admin_panel_settings_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const RolesPermissionsScreen(initialTabIndex: 0),
    ),
    '/admin/roles-permissions': AppRouteDefinition(
      path: '/admin/roles-permissions',
      title: 'Roles & Permissions',
      icon: Icons.admin_panel_settings_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const RolesPermissionsScreen(initialTabIndex: 0),
    ),
    '/permissions': AppRouteDefinition(
      path: '/permissions',
      title: 'Permissions',
      icon: Icons.lock_outline,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const RolesPermissionsScreen(initialTabIndex: 1),
    ),
    '/admin/permissions': AppRouteDefinition(
      path: '/admin/permissions',
      title: 'Permissions',
      icon: Icons.lock_outline,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const RolesPermissionsScreen(initialTabIndex: 1),
    ),
    '/navigation': AppRouteDefinition(
      path: '/navigation',
      title: 'Navigation Management',
      icon: Icons.menu_open_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) =>
          const NavigationManagementScreen(initialTabIndex: 0),
    ),
    '/admin/navigation': AppRouteDefinition(
      path: '/admin/navigation',
      title: 'Navigation Management',
      icon: Icons.menu_open_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) =>
          const NavigationManagementScreen(initialTabIndex: 0),
    ),
    '/admin/navigation-management': AppRouteDefinition(
      path: '/admin/navigation-management',
      title: 'Navigation Management',
      icon: Icons.menu_open_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) =>
          const NavigationManagementScreen(initialTabIndex: 0),
    ),
    '/settings': AppRouteDefinition(
      path: '/settings',
      title: 'Settings',
      icon: Icons.settings_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const AppearanceSettingsScreen(),
    ),
    '/admin/settings': AppRouteDefinition(
      path: '/admin/settings',
      title: 'Settings',
      icon: Icons.settings_outlined,
      allowedRoles: const ['TUTOR'],
      builder: (_, _, _) => const AppearanceSettingsScreen(),
    ),

    // Academic module foundations (pending backend APIs).
    '/courses': _foundation(
      '/courses',
      'Courses',
      Icons.auto_stories_outlined,
      'Browse and manage courses once the Courses API is published.',
    ),
    '/courses/all': _foundation(
      '/courses/all',
      'All Courses',
      Icons.menu_book_outlined,
      'Full course catalog will appear here when the Courses API is available.',
    ),
    '/courses/my': _foundation(
      '/courses/my',
      'My Courses',
      Icons.bookmark_outline,
      'Your enrolled or assigned courses will appear here when the backend API is ready.',
    ),
    '/subjects': _foundation(
      '/subjects',
      'Subjects',
      Icons.library_books_outlined,
      'Subject management and syllabus listings are awaiting backend API integration.',
    ),
    '/batches': _foundation(
      '/batches',
      'Batches',
      Icons.groups_outlined,
      'Batch scheduling and membership APIs are not yet published in OpenAPI.',
    ),
    '/attendance': _foundation(
      '/attendance',
      'Attendance',
      Icons.fact_check_outlined,
      'Attendance tracking and reports will connect once the Attendance API is available.',
      requiredPermission: 'attendance.view',
    ),
    '/tests': _foundation(
      '/tests',
      'Tests',
      Icons.description_outlined,
      'Test listings and attempt flows are awaiting backend API endpoints.',
      requiredPermission: 'tests.view',
    ),
    '/tests/mock': _foundation(
      '/tests/mock',
      'Mock Tests',
      Icons.quiz_outlined,
      'Mock test schedules and attempts will load here once published.',
      requiredPermission: 'tests.view',
    ),
    '/tests/free': _foundation(
      '/tests/free',
      'Free Tests',
      Icons.check_circle_outline,
      'Free practice tests will appear here once the Tests API is available.',
      requiredPermission: 'tests.view',
    ),
    '/results': _foundation(
      '/results',
      'Results',
      Icons.emoji_events_outlined,
      'Test scores and downloadable scorecards are awaiting backend API support.',
      requiredPermission: 'results.view',
    ),
    '/study-materials': _foundation(
      '/study-materials',
      'Study Materials',
      Icons.folder_outlined,
      'Study notes, PDFs, and handouts will load here when the API is available.',
      requiredPermission: 'study_materials.view',
    ),
    '/video-lessons': _foundation(
      '/video-lessons',
      'Video Lessons',
      Icons.video_library_outlined,
      'Recorded video lectures will appear here once the backend API is published.',
    ),
    '/videos/free': _foundation(
      '/videos/free',
      'Free Videos',
      Icons.play_circle_outline,
      'Free video lessons will load here when the Video API is ready.',
    ),
    '/live-classes': _foundation(
      '/live-classes',
      'Live Classes',
      Icons.video_camera_front_outlined,
      'Live class schedules and join links are awaiting backend API integration.',
    ),
    '/downloads': _foundation(
      '/downloads',
      'Downloads',
      Icons.download_outlined,
      'Offline materials and downloaded reports will appear here when supported.',
    ),
  };

  static AppRouteDefinition _foundation(
    String path,
    String title,
    IconData icon,
    String description, {
    String? requiredPermission,
  }) {
    return AppRouteDefinition(
      path: path,
      title: title,
      icon: icon,
      requiredPermission: requiredPermission,
      builder: (_, _, onNavigate) => ModuleFoundationScreen(
        title: title,
        route: path,
        icon: icon,
        description: description,
        onBackToDashboard: () => onNavigate('/dashboard'),
      ),
    );
  }

  static List<String> get allRegisteredPaths => _routes.keys.toList()..sort();

  static AppRouteDefinition? find(String route) {
    final normalized = normalize(route);
    return _routes[normalized];
  }

  static bool isRegistered(String route) => find(route) != null;

  static bool canAccess(
    String route,
    PermissionChecker checker, {
    String? extraPermissionCode,
  }) {
    final def = find(route);
    if (def == null) return false;

    if (def.allowedRoles.isNotEmpty && !checker.hasAnyRole(def.allowedRoles)) {
      return false;
    }

    if (def.requiredPermission != null &&
        def.requiredPermission!.isNotEmpty &&
        !checker.hasPermission(def.requiredPermission!)) {
      return false;
    }

    if (extraPermissionCode != null &&
        extraPermissionCode.trim().isNotEmpty &&
        !checker.hasPermission(extraPermissionCode)) {
      return false;
    }

    return true;
  }
}
