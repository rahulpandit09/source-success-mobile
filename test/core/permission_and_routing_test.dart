import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/permissions/permission_checker.dart';
import 'package:my_first_app/core/routing/app_router.dart';
import 'package:my_first_app/core/routing/route_registry.dart';

void main() {
  group('PermissionChecker', () {
    test('checks exact permissions and multiple roles', () {
      final checker = PermissionChecker(
        roles: const ['TEACHER', 'STUDENT'],
        permissions: const ['dashboard.view', 'courses.view', 'tests.attempt'],
      );

      expect(checker.hasPermission('courses.view'), isTrue);
      expect(checker.hasPermission('users.delete'), isFalse);
      expect(
        checker.hasAnyPermission(['users.delete', 'courses.view']),
        isTrue,
      );
      expect(
        checker.hasAllPermissions(['dashboard.view', 'courses.view']),
        isTrue,
      );
      expect(
        checker.hasAllPermissions(['dashboard.view', 'users.delete']),
        isFalse,
      );
      expect(checker.hasRole('teacher'), isTrue);
      expect(checker.hasRole('TUTOR'), isFalse);
      expect(checker.hasAnyRole(['TUTOR', 'STUDENT']), isTrue);
      expect(checker.primaryDashboardRole, 'TEACHER');
    });

    test('never grants permissions from role alone', () {
      final tutorWithoutPerms = PermissionChecker(
        roles: const ['TUTOR'],
        permissions: const [],
      );
      expect(tutorWithoutPerms.hasPermission('courses.view'), isFalse);
      expect(tutorWithoutPerms.primaryDashboardRole, 'TUTOR');
    });

    test('empty checker handles empty inputs safely', () {
      const empty = PermissionChecker.empty();
      expect(empty.hasPermission(''), isFalse);
      expect(empty.hasAllPermissions(const []), isFalse);
      expect(empty.primaryDashboardRole, isNull);
    });
  });

  group('RouteRegistry and AppRouter', () {
    test('guards Tutor-only admin routes from non-tutors', () {
      final student = PermissionChecker(
        roles: const ['STUDENT'],
        permissions: const ['dashboard.view', 'courses.view'],
      );
      final tutor = PermissionChecker(
        roles: const ['TUTOR'],
        permissions: const ['dashboard.view'],
      );

      expect(RouteRegistry.canAccess('/users', student), isFalse);
      expect(RouteRegistry.canAccess('/admin/roles', student), isFalse);
      expect(RouteRegistry.canAccess('/admin/navigation', student), isFalse);
      expect(RouteRegistry.canAccess('/users', tutor), isTrue);
      expect(RouteRegistry.canAccess('/admin/roles', tutor), isTrue);
      expect(RouteRegistry.canAccess('/admin/navigation', tutor), isTrue);
    });

    test('guards permission-protected routes', () {
      final noResultsPerm = PermissionChecker(
        roles: const ['STUDENT'],
        permissions: const ['dashboard.view'],
      );
      expect(RouteRegistry.canAccess('/results', noResultsPerm), isFalse);

      final withResultsPerm = PermissionChecker(
        roles: const ['STUDENT'],
        permissions: const ['dashboard.view', 'results.view'],
      );
      expect(RouteRegistry.canAccess('/results', withResultsPerm), isTrue);
    });

    testWidgets('renders AccessDeniedScreen and UnavailableRouteScreen', (
      tester,
    ) async {
      final student = PermissionChecker(
        roles: const ['STUDENT'],
        permissions: const ['dashboard.view'],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => AppRouter.buildScreen(
                context: context,
                route: '/users',
                checker: student,
                onNavigate: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Access Denied'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => AppRouter.buildScreen(
                context: context,
                route: '/unknown/future-screen',
                checker: student,
                onNavigate: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Page Unavailable'), findsOneWidget);
    });
  });
}
