import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/permissions/permission_checker.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/routing/route_registry.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/features/authentication/data/models/auth_models.dart';
import 'package:my_first_app/features/authentication/providers/auth_provider.dart';
import 'package:my_first_app/features/user_management/presentation/users_list_screen.dart';

import '../helpers/mock_http_adapter.dart';

class _TestAuthController extends AuthController {
  final AuthState _initial;

  _TestAuthController(this._initial);

  @override
  AuthState build() => _initial;
}

Map<String, dynamic> _userJson({
  required String id,
  required String name,
  required String role,
  required bool isActive,
}) {
  return {
    'id': id,
    'full_name': name,
    'mobile_number': '9000000001',
    'email': '$role@example.com'.toLowerCase(),
    'username': name.toLowerCase().replaceAll(' ', ''),
    'student_id': role == 'STUDENT' ? 'STU-101' : null,
    'state': 'Bihar',
    'district': 'Patna',
    'profile_image_url': null,
    'account_type': role,
    'roles': [role],
    'is_active': isActive,
    'is_deleted': false,
    'must_change_password': false,
    'created_at': '2026-01-01T00:00:00Z',
    'updated_at': '2026-01-01T00:00:00Z',
    'created_by': null,
  };
}

void main() {
  test('RouteRegistry restricts user management routes strictly to TUTOR', () {
    final tutor = PermissionChecker(roles: const ['TUTOR']);
    final teacher = PermissionChecker(roles: const ['TEACHER']);
    final student = PermissionChecker(roles: const ['STUDENT']);

    expect(RouteRegistry.canAccess('/users', tutor), isTrue);
    expect(RouteRegistry.canAccess('/users', teacher), isFalse);
    expect(RouteRegistry.canAccess('/users', student), isFalse);
  });

  testWidgets(
    'Tutor can activate and deactivate Teacher/Student accounts but cannot deactivate self',
    (tester) async {
      tester.view.physicalSize = const Size(560, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var teacherActive = true;
      final statusRequests = <Map<String, dynamic>>[];

      final adapter = MockHttpClientAdapter((options) async {
        if (options.method == 'GET' && options.path == ApiEndpoints.users) {
          final isActiveParam = options.queryParameters['is_active'];
          final allUsers = [
            _userJson(
              id: 'tutor-self',
              name: 'Admin Tutor',
              role: 'TUTOR',
              isActive: true,
            ),
            _userJson(
              id: 'teacher-1',
              name: 'Anita Teacher',
              role: 'TEACHER',
              isActive: teacherActive,
            ),
          ];
          final filtered = isActiveParam == null
              ? allUsers
              : allUsers.where((u) => u['is_active'] == isActiveParam).toList();
          return MockHttpClientAdapter.envelope(
            data: {
              'items': filtered,
              'total': filtered.length,
              'page': 1,
              'page_size': 20,
              'total_pages': 1,
            },
          );
        }
        if (options.method == 'PATCH' &&
            options.path == ApiEndpoints.userStatus('teacher-1')) {
          final body = Map<String, dynamic>.from(options.data as Map);
          statusRequests.add(body);
          teacherActive = body['is_active'] == true;
          return MockHttpClientAdapter.envelope(
            message: teacherActive ? 'User activated' : 'User deactivated',
            data: _userJson(
              id: 'teacher-1',
              name: 'Anita Teacher',
              role: 'TEACHER',
              isActive: teacherActive,
            ),
          );
        }
        return MockHttpClientAdapter.envelope(data: null);
      });

      final storage = InMemorySecureStorage();
      final tokenManager = TokenManager(storage: storage);
      const config = AppConfig(
        apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
        allowInsecureHttp: true,
      );
      final client = ApiClient(
        config: config,
        tokenManager: tokenManager,
        httpClientAdapter: adapter,
      );

      final tutorAuth = AuthState(
        status: AuthStatus.authenticated,
        user: const AuthUserSummary(
          id: 'tutor-self',
          fullName: 'Admin Tutor',
          mobileNumber: '9000000000',
          roles: ['TUTOR'],
        ),
        accessToken: 'token',
        roles: const ['TUTOR'],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appConfigProvider.overrideWithValue(config),
            secureStorageProvider.overrideWithValue(storage),
            tokenManagerProvider.overrideWithValue(tokenManager),
            apiClientProvider.overrideWithValue(client),
            authProvider.overrideWith(() => _TestAuthController(tutorAuth)),
          ],
          child: const MaterialApp(home: UsersListScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Admin Tutor (You)'), findsOneWidget);
      expect(find.text('Anita Teacher'), findsOneWidget);

      final switches = tester.widgetList<Switch>(find.byType(Switch)).toList();
      expect(switches.length, 2);
      // Self account switch is disabled.
      expect(switches[0].onChanged, isNull);
      // Other account switch is enabled.
      expect(switches[1].onChanged, isNotNull);

      // Deactivate Anita Teacher via switch -> confirmation dialog -> PATCH
      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      expect(find.text('Deactivate User'), findsOneWidget);
      await tester.tap(find.text('Deactivate'));
      await tester.pumpAndSettle();

      expect(statusRequests.length, 1);
      expect(statusRequests.first, {'is_active': false});
      expect(teacherActive, isFalse);

      // Filter by Inactive -> Anita Teacher appears, then reactivate.
      final inactiveChip = find.widgetWithText(ChoiceChip, 'Inactive');
      await tester.ensureVisible(inactiveChip);
      await tester.pumpAndSettle();
      await tester.tap(inactiveChip);
      await tester.pumpAndSettle();
      expect(find.text('Anita Teacher'), findsOneWidget);
      expect(find.text('Admin Tutor (You)'), findsNothing);

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(find.text('Activate User'), findsOneWidget);
      await tester.tap(find.text('Activate'));
      await tester.pumpAndSettle();

      expect(statusRequests.length, 2);
      expect(statusRequests[1], {'is_active': true});
      expect(teacherActive, isTrue);
    },
  );

  testWidgets('Non-TUTOR roles cannot see user activate/deactivate switches', (
    tester,
  ) async {
    final adapter = MockHttpClientAdapter((options) async {
      return MockHttpClientAdapter.envelope(
        data: {
          'items': [
            _userJson(
              id: 'student-1',
              name: 'Student One',
              role: 'STUDENT',
              isActive: true,
            ),
          ],
          'total': 1,
          'page': 1,
          'page_size': 20,
          'total_pages': 1,
        },
      );
    });

    final storage = InMemorySecureStorage();
    final tokenManager = TokenManager(storage: storage);
    const config = AppConfig(
      apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
      allowInsecureHttp: true,
    );
    final client = ApiClient(
      config: config,
      tokenManager: tokenManager,
      httpClientAdapter: adapter,
    );

    final teacherAuth = AuthState(
      status: AuthStatus.authenticated,
      user: const AuthUserSummary(
        id: 'teacher-1',
        fullName: 'Teacher User',
        mobileNumber: '9000000002',
        roles: ['TEACHER'],
      ),
      accessToken: 'token',
      roles: const ['TEACHER'],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          secureStorageProvider.overrideWithValue(storage),
          tokenManagerProvider.overrideWithValue(tokenManager),
          apiClientProvider.overrideWithValue(client),
          authProvider.overrideWith(() => _TestAuthController(teacherAuth)),
        ],
        child: const MaterialApp(home: UsersListScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Student One'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(find.text('Add User'), findsNothing);
  });
}
