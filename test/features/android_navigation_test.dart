import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/core/theme/app_theme.dart';
import 'package:my_first_app/features/authentication/data/models/auth_models.dart';
import 'package:my_first_app/features/authentication/providers/auth_provider.dart';
import 'package:my_first_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:my_first_app/features/navigation/data/models/navigation_models.dart';
import 'package:my_first_app/features/navigation/providers/navigation_provider.dart';

import '../helpers/mock_http_adapter.dart';

class _TestAuthController extends AuthController {
  final AuthState _initial;

  _TestAuthController(this._initial);

  @override
  AuthState build() => _initial;

  void switchState(AuthState next) {
    state = next;
  }
}

ResolvedNavigation _fourTabNavigation() {
  return const ResolvedNavigation(
    drawer: [
      ResolvedNavigationItem(
        id: 'd1',
        code: 'NAV_DASH',
        name: 'Dashboard',
        itemType: 'PAGE',
        kind: NavigationItemKind.page,
        route: '/dashboard',
        icon: 'home',
        sortOrder: 1,
      ),
      ResolvedNavigationItem(
        id: 'd2',
        code: 'NAV_MY_COURSES',
        name: 'My Courses',
        itemType: 'PAGE',
        kind: NavigationItemKind.page,
        route: '/courses/my',
        icon: 'book',
        sortOrder: 2,
      ),
    ],
    bottomNavigation: [
      ResolvedNavigationItem(
        id: 'b1',
        code: 'NAV_DASH',
        name: 'Dashboard',
        itemType: 'PAGE',
        kind: NavigationItemKind.page,
        route: '/dashboard',
        icon: 'home',
        sortOrder: 1,
      ),
      ResolvedNavigationItem(
        id: 'b2',
        code: 'NAV_COURSES',
        name: 'Courses',
        itemType: 'PAGE',
        kind: NavigationItemKind.page,
        route: '/courses',
        icon: 'book-open',
        sortOrder: 2,
      ),
      ResolvedNavigationItem(
        id: 'b3',
        code: 'NAV_TESTS',
        name: 'Tests',
        itemType: 'PAGE',
        kind: NavigationItemKind.page,
        route: '/tests',
        icon: 'file-text',
        permissionCode: 'tests.view',
        sortOrder: 3,
      ),
      ResolvedNavigationItem(
        id: 'b4',
        code: 'NAV_PROFILE',
        name: 'Profile',
        itemType: 'PAGE',
        kind: NavigationItemKind.page,
        route: '/profile',
        icon: 'user',
        sortOrder: 4,
      ),
    ],
  );
}

AuthState _authStateForRole(
  String role, {
  List<String> permissions = const [
    'dashboard.view',
    'courses.view',
    'tests.view',
  ],
  String userId = 'user-1',
}) {
  return AuthState(
    status: AuthStatus.authenticated,
    user: AuthUserSummary(
      id: userId,
      fullName: '$role User',
      mobileNumber: '9000000001',
      email: 'user@example.com',
      roles: [role],
    ),
    accessToken: 'token',
    roles: [role],
    permissions: permissions,
    navigation: _fourTabNavigation(),
  );
}

Widget _buildShellApp({
  required AuthState initialAuth,
  _TestAuthController? controllerOut,
  void Function(WidgetRef ref)? onRef,
}) {
  final storage = InMemorySecureStorage();
  final tokenManager = TokenManager(storage: storage);
  const config = AppConfig(
    apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
    allowInsecureHttp: true,
  );
  final adapter = MockHttpClientAdapter((options) async {
    if (options.path == ApiEndpoints.sessions) {
      return MockHttpClientAdapter.envelope(data: const []);
    }
    if (options.path == ApiEndpoints.users) {
      return MockHttpClientAdapter.envelope(
        data: {
          'items': const [],
          'total': 0,
          'page': 1,
          'page_size': 1,
          'total_pages': 1,
        },
      );
    }
    return MockHttpClientAdapter.envelope(data: null);
  });
  final client = ApiClient(
    config: config,
    tokenManager: tokenManager,
    httpClientAdapter: adapter,
  );

  return ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      secureStorageProvider.overrideWithValue(storage),
      tokenManagerProvider.overrideWithValue(tokenManager),
      apiClientProvider.overrideWithValue(client),
      authProvider.overrideWith(
        () => controllerOut ?? _TestAuthController(initialAuth),
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Consumer(
        builder: (context, ref, _) {
          onRef?.call(ref);
          return const DashboardScreen();
        },
      ),
    ),
  );
}

void main() {
  test('AppTheme configures Android PredictiveBackPageTransitionsBuilder', () {
    final builder = AppTheme
        .lightTheme
        .pageTransitionsTheme
        .builders[TargetPlatform.android];
    expect(builder, isA<PredictiveBackPageTransitionsBuilder>());
  });

  test('ActiveRouteNotifier tracks deduplicated history and pops cleanly', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(activeRouteProvider.notifier);
    expect(container.read(activeRouteProvider), '/dashboard');
    expect(notifier.history, ['/dashboard']);
    expect(notifier.canPop, isFalse);

    notifier.selectRoute('/courses');
    notifier.selectRoute('/tests');
    notifier.selectRoute('/profile');
    expect(notifier.history, ['/dashboard', '/courses', '/tests', '/profile']);
    expect(notifier.canPop, isTrue);

    // Selecting an already-visited route moves it to top without duplicates.
    notifier.selectRoute('/courses');
    expect(notifier.history, ['/dashboard', '/tests', '/profile', '/courses']);

    expect(notifier.popRoute(), isTrue);
    expect(container.read(activeRouteProvider), '/profile');
    expect(notifier.popRoute(), isTrue);
    expect(container.read(activeRouteProvider), '/tests');
    expect(notifier.popRoute(), isTrue);
    expect(container.read(activeRouteProvider), '/dashboard');
    expect(notifier.popRoute(), isFalse);

    // Returning to /dashboard resets history stack to root.
    notifier.selectRoute('/profile');
    notifier.selectRoute('/dashboard');
    expect(notifier.history, ['/dashboard']);
    expect(notifier.canPop, isFalse);
  });

  testWidgets(
    'System back walks Dashboard -> Profile -> ChangePasswordScreen -> Profile -> Dashboard -> Exit dialog',
    (tester) async {
      tester.view.physicalSize = const Size(560, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      var systemPopCalled = false;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'SystemNavigator.pop') {
              systemPopCalled = true;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      late WidgetRef shellRef;
      await tester.pumpWidget(
        _buildShellApp(
          initialAuth: _authStateForRole('STUDENT'),
          onRef: (ref) => shellRef = ref,
        ),
      );
      await tester.pumpAndSettle();

      // Open Profile via top-right avatar
      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();
      expect(shellRef.read(activeRouteProvider), '/profile');
      await tester.scrollUntilVisible(
        find.text('CHANGE PASSWORD'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('CHANGE PASSWORD'), findsOneWidget);

      // Push Change Password child screen
      await tester.tap(find.text('CHANGE PASSWORD'));
      await tester.pumpAndSettle();
      expect(find.text('Change Password'), findsOneWidget);

      // System back #1: ChangePasswordScreen -> Profile (no exit dialog)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Change Password'), findsNothing);
      expect(shellRef.read(activeRouteProvider), '/profile');
      expect(find.text('Exit App'), findsNothing);

      // System back #2: Profile -> Dashboard (no exit dialog)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(shellRef.read(activeRouteProvider), '/dashboard');
      expect(find.text('Exit App'), findsNothing);

      // System back #3: Root Dashboard -> Exit confirmation dialog
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Exit App'), findsOneWidget);
      expect(systemPopCalled, isFalse);

      // Cancel exit -> stays on Dashboard
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(find.text('Exit App'), findsNothing);
      expect(systemPopCalled, isFalse);

      // Trigger again and confirm exit -> calls SystemNavigator.pop
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit'));
      await tester.pumpAndSettle();
      expect(systemPopCalled, isTrue);
    },
  );

  testWidgets(
    'System back closes open drawer first before popping route or exiting',
    (tester) async {
      tester.view.physicalSize = const Size(560, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      late WidgetRef shellRef;
      await tester.pumpWidget(
        _buildShellApp(
          initialAuth: _authStateForRole('TEACHER'),
          onRef: (ref) => shellRef = ref,
        ),
      );
      await tester.pumpAndSettle();

      // Navigate to Courses tab
      await tester.tap(find.text('Courses'));
      await tester.pumpAndSettle();
      expect(shellRef.read(activeRouteProvider), '/courses');

      // Open drawer via 3-line menu icon
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      expect(find.text('My Courses'), findsOneWidget);

      // System back closes drawer while staying on /courses
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(shellRef.read(activeRouteProvider), '/courses');
      expect(find.text('Exit App'), findsNothing);
    },
  );

  testWidgets(
    'Bottom navigation supports 4 tabs across roles without recreating visited screens',
    (tester) async {
      tester.view.physicalSize = const Size(560, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      Finder navTab(String label) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );

      for (final role in const ['TUTOR', 'TEACHER', 'STUDENT']) {
        late WidgetRef shellRef;
        await tester.pumpWidget(
          KeyedSubtree(
            key: ValueKey('role_scope_$role'),
            child: _buildShellApp(
              initialAuth: _authStateForRole(role),
              onRef: (ref) => shellRef = ref,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // All 4 tabs present in NavigationBar, no More tab
        expect(navTab('Dashboard'), findsOneWidget);
        expect(navTab('Courses'), findsOneWidget);
        expect(navTab('Tests'), findsOneWidget);
        expect(navTab('Profile'), findsOneWidget);
        expect(navTab('More'), findsNothing);

        final initialDashboardElement = tester.element(
          find.byKey(const ValueKey('shell_route_/dashboard')),
        );

        await tester.tap(navTab('Courses'));
        await tester.pumpAndSettle();
        expect(shellRef.read(activeRouteProvider), '/courses');

        await tester.tap(navTab('Tests'));
        await tester.pumpAndSettle();
        expect(shellRef.read(activeRouteProvider), '/tests');

        await tester.tap(navTab('Profile'));
        await tester.pumpAndSettle();
        expect(shellRef.read(activeRouteProvider), '/profile');

        // Back walks Profile -> Tests -> Courses -> Dashboard, preserving state/element
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(shellRef.read(activeRouteProvider), '/tests');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(shellRef.read(activeRouteProvider), '/courses');

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(shellRef.read(activeRouteProvider), '/dashboard');

        final restoredDashboardElement = tester.element(
          find.byKey(const ValueKey('shell_route_/dashboard')),
        );
        expect(
          identical(initialDashboardElement, restoredDashboardElement),
          isTrue,
        );
      }
    },
  );

  testWidgets(
    'Server-driven bottom nav shows mapped tabs for any role while AppRouter still guards admin routes',
    (tester) async {
      tester.view.physicalSize = const Size(560, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      late WidgetRef shellRef;
      await tester.pumpWidget(
        _buildShellApp(
          initialAuth: _authStateForRole(
            'STUDENT',
            permissions: const ['dashboard.view', 'courses.view'],
          ),
          onRef: (ref) => shellRef = ref,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Courses'), findsOneWidget);
      expect(find.text('Tests'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Tutor-only routes are still protected when navigated directly by Student.
      shellRef.read(activeRouteProvider.notifier).selectRoute('/users');
      await tester.pumpAndSettle();
      expect(find.text('Access Denied'), findsOneWidget);
    },
  );
}
