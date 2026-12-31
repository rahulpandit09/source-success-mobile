import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/permissions/permission_checker.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/features/dashboard/presentation/dashboard_screen.dart';
import 'package:my_first_app/features/navigation/data/models/navigation_models.dart';
import 'package:my_first_app/features/navigation/providers/navigation_provider.dart';
import 'package:my_first_app/features/navigation/widgets/app_bottom_navigation.dart';
import 'package:my_first_app/features/navigation/widgets/app_drawer.dart';
import 'package:my_first_app/features/navigation/widgets/dashboard_quick_actions.dart';
import 'package:my_first_app/features/navigation_management/presentation/navigation_management_screen.dart';

import '../helpers/mock_http_adapter.dart';

void main() {
  group('Navigation models and filtering', () {
    test(
      'parses recursively, sorts siblings, and falls back unknown icons',
      () {
        final nav = ResolvedNavigation.fromJson({
          'drawer': [
            {
              'id': 'g1',
              'code': 'GRP_ACADEMIC',
              'name': 'Academic',
              'item_type': 'GROUP',
              'route': null,
              'icon': 'book',
              'permission_code': null,
              'sort_order': 2,
              'children': [
                {
                  'id': 'c2',
                  'code': 'NAV_ATT',
                  'name': 'Attendance',
                  'item_type': 'PAGE',
                  'route': '/attendance',
                  'icon': 'check-square',
                  'permission_code': 'attendance.view',
                  'sort_order': 2,
                  'children': [],
                },
                {
                  'id': 'c1',
                  'code': 'NAV_COURSES',
                  'name': 'Courses',
                  'item_type': 'PAGE',
                  'route': '/courses',
                  'icon': 'book-open',
                  'permission_code': 'courses.view',
                  'sort_order': 1,
                  'children': [],
                },
              ],
            },
            {
              'id': 'p1',
              'code': 'NAV_DASH',
              'name': 'Dashboard',
              'item_type': 'PAGE',
              'route': '/dashboard',
              'icon': 'unknown-icon-xyz',
              'permission_code': 'dashboard.view',
              'sort_order': 1,
              'children': [],
            },
          ],
          'bottom_navigation': [],
          'more_menu': [],
          'quick_actions': [],
        });

        expect(nav.drawer.first.code, 'NAV_DASH');
        expect(nav.drawer[1].children.first.code, 'NAV_COURSES');
        expect(
          NavigationIconRegistry.resolve('unknown-icon-xyz'),
          Icons.apps_outlined,
        );
      },
    );

    test('hides inaccessible items and empty groups', () {
      final raw = [
        const ResolvedNavigationItem(
          id: 'g-empty',
          code: 'EMPTY',
          name: 'Restricted Group',
          itemType: 'GROUP',
          kind: NavigationItemKind.group,
          icon: 'folder',
          sortOrder: 1,
          children: [
            ResolvedNavigationItem(
              id: 'u1',
              code: 'USERS',
              name: 'Users',
              itemType: 'PAGE',
              kind: NavigationItemKind.page,
              route: '/users',
              icon: 'users',
              sortOrder: 1,
            ),
          ],
        ),
        const ResolvedNavigationItem(
          id: 'ok',
          code: 'DASH',
          name: 'Dashboard',
          itemType: 'PAGE',
          kind: NavigationItemKind.page,
          route: '/dashboard',
          icon: 'home',
          permissionCode: 'dashboard.view',
          sortOrder: 2,
        ),
      ];

      final checker = PermissionChecker(
        roles: const ['STUDENT'],
        permissions: const ['dashboard.view'],
      );
      final filtered = filterAccessibleNavigation(raw, checker);
      expect(filtered.length, 1);
      expect(filtered.first.code, 'DASH');
    });
  });

  group('Bottom navigation overflow handling', () {
    ResolvedNavigationItem makeItem(int i) => ResolvedNavigationItem(
      id: 'id-$i',
      code: 'C_$i',
      name: 'Item $i',
      itemType: 'PAGE',
      kind: NavigationItemKind.page,
      route: i == 0 ? '/dashboard' : '/courses/$i',
      icon: 'home',
      sortOrder: i,
    );

    test('caps bottom items at 4 with no More destination', () {
      final computed = ComputedBottomNavigation.compute(
        bottomItems: List.generate(6, makeItem),
        moreItems: [makeItem(99)],
      );
      expect(computed.visibleItems.length, 4);
      expect(computed.showMoreDestination, isFalse);
      expect(computed.overflowItems.length, 3);
    });

    test('never shows More destination even when moreItems are present', () {
      final computed = ComputedBottomNavigation.compute(
        bottomItems: List.generate(3, makeItem),
        moreItems: [makeItem(99)],
      );
      expect(computed.visibleItems.length, 3);
      expect(computed.showMoreDestination, isFalse);
      expect(computed.overflowItems.length, 1);
    });

    test('DashboardScreen merges overflow and more items into drawer without duplicates', () {
      final nav = ResolvedNavigation(
        drawer: [
          makeItem(0),
          ResolvedNavigationItem(
            id: 'grp-1',
            code: 'GRP',
            name: 'Academic',
            itemType: 'GROUP',
            kind: NavigationItemKind.group,
            icon: 'folder',
            sortOrder: 2,
            children: [makeItem(1)],
          ),
        ],
        bottomNavigation: List.generate(5, makeItem),
        moreMenu: [makeItem(1), makeItem(99)],
      );

      final drawerItems = DashboardScreen.buildDrawerItems(nav);
      expect(drawerItems.length, 4); // drawer (2) + item 4 + item 99
      expect(drawerItems[2].route, '/courses/4');
      expect(drawerItems[3].route, '/courses/99');
    });
  });

  group('Navigation widgets', () {
    testWidgets('renders QuickActionGrid and triggers route callback', (
      tester,
    ) async {
      String? tapped;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QuickActionGrid(
              items: const [
                ResolvedNavigationItem(
                  id: 'q1',
                  code: 'QA_MOCK',
                  name: 'Mock Tests',
                  itemType: 'ACTION',
                  kind: NavigationItemKind.action,
                  route: '/tests/mock',
                  icon: 'edit',
                  sortOrder: 1,
                ),
              ],
              onSelectRoute: (route) => tapped = route,
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mock Tests'));
      expect(tapped, '/tests/mock');
    });

    testWidgets('renders AppDrawer with groups and logout button', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: AppDrawer(
                items: const [
                  ResolvedNavigationItem(
                    id: 'g1',
                    code: 'GRP',
                    name: 'Academic',
                    itemType: 'GROUP',
                    kind: NavigationItemKind.group,
                    icon: 'folder',
                    sortOrder: 1,
                    children: [
                      ResolvedNavigationItem(
                        id: 'c1',
                        code: 'C1',
                        name: 'Courses',
                        itemType: 'PAGE',
                        kind: NavigationItemKind.page,
                        route: '/courses',
                        icon: 'book-open',
                        sortOrder: 1,
                      ),
                    ],
                  ),
                ],
                selectedRoute: '/courses',
                onSelectRoute: (_) {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Academic'), findsOneWidget);
      expect(find.text('Courses'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);
    });

    testWidgets('AppBottomNavigation renders at most 4 items and no More tab', (
      tester,
    ) async {
      String? tapped;
      final items = List.generate(
        6,
        (i) => ResolvedNavigationItem(
          id: 'b-$i',
          code: 'B_$i',
          name: 'Tab $i',
          itemType: 'PAGE',
          kind: NavigationItemKind.page,
          route: i == 0 ? '/dashboard' : '/courses/$i',
          icon: 'home',
          sortOrder: i,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: AppBottomNavigation(
              bottomItems: items,
              selectedRoute: '/dashboard',
              onSelectRoute: (route) => tapped = route,
            ),
          ),
        ),
      );

      expect(find.text('Tab 0'), findsOneWidget);
      expect(find.text('Tab 3'), findsOneWidget);
      expect(find.text('Tab 4'), findsNothing);
      expect(find.text('More'), findsNothing);

      await tester.tap(find.text('Tab 2'));
      expect(tapped, '/courses/2');
    });

    testWidgets(
      'NavigationManagementScreen displays submenu hierarchy and auto-checks parent group in Drawer',
      (tester) async {
        List<dynamic>? savedItems;
        final adapter = MockHttpClientAdapter((options) async {
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.adminNavigation) {
            return MockHttpClientAdapter.envelope(
              data: [
                {
                  'id': 'grp-admin',
                  'parent_id': null,
                  'code': 'GRP_ADMIN',
                  'name': 'Administration',
                  'item_type': 'GROUP',
                  'route': null,
                  'icon': 'shield',
                  'permission_id': null,
                  'permission_code': null,
                  'sort_order': 1,
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00Z',
                  'updated_at': '2026-01-01T00:00:00Z',
                },
                {
                  'id': 'nav-profile',
                  'parent_id': 'grp-admin',
                  'code': 'NAV_PROFILE',
                  'name': 'Profile',
                  'item_type': 'PAGE',
                  'route': '/profile',
                  'icon': 'user',
                  'permission_id': null,
                  'permission_code': null,
                  'sort_order': 2,
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00Z',
                  'updated_at': '2026-01-01T00:00:00Z',
                },
              ],
            );
          }
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.adminRoles) {
            return MockHttpClientAdapter.envelope(
              data: [
                {
                  'id': 'role-tutor',
                  'role_code': 'TUTOR',
                  'role_name': 'Tutor',
                  'description': 'Admin',
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00Z',
                  'updated_at': '2026-01-01T00:00:00Z',
                },
              ],
            );
          }
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.roleNavigation('role-tutor')) {
            return MockHttpClientAdapter.envelope(
              data: {
                'role': {'id': 'role-tutor', 'role_code': 'TUTOR'},
                'items': const [],
              },
            );
          }
          if (options.method == 'PUT' &&
              options.path == ApiEndpoints.roleNavigation('role-tutor')) {
            savedItems = (options.data as Map)['items'] as List<dynamic>;
            return MockHttpClientAdapter.envelope(
              message: 'Role navigation updated',
              data: {
                'role': {'id': 'role-tutor', 'role_code': 'TUTOR'},
                'items': const [],
              },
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

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(config),
              secureStorageProvider.overrideWithValue(storage),
              tokenManagerProvider.overrideWithValue(tokenManager),
              apiClientProvider.overrideWithValue(client),
            ],
            child: const MaterialApp(
              home: NavigationManagementScreen(initialTabIndex: 0),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Items tab shows summary counts and submenu count per group.
        expect(find.text('1 Menus (GROUP)'), findsOneWidget);
        expect(find.text('1 Submenus'), findsOneWidget);
        expect(find.text('0 Standalone'), findsOneWidget);
        expect(find.text('1 submenu'), findsOneWidget);

        await tester.tap(find.text('Role Mapping'));
        await tester.pumpAndSettle();

        expect(find.text('Administration'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(
          find.text('Submenu of Administration • /profile'),
          findsOneWidget,
        );

        // Check only the Profile submenu checkbox (index 1); parent Administration (index 0) auto-checks.
        await tester.tap(find.byType(Checkbox).at(1));
        await tester.pumpAndSettle();

        await tester.tap(find.text('SAVE MAPPING'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(savedItems, isNotNull);
        final ids = savedItems!
            .map((e) => (e as Map)['navigation_item_id'])
            .toSet();
        expect(ids, {'grp-admin', 'nav-profile'});
      },
    );

    testWidgets(
      'NavigationManagementScreen Quick Actions shows Perm badge and reactivates disabled entries',
      (tester) async {
        List<dynamic>? savedItems;
        final adapter = MockHttpClientAdapter((options) async {
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.adminNavigation) {
            return MockHttpClientAdapter.envelope(
              data: [
                {
                  'id': 'nav-tests',
                  'parent_id': null,
                  'code': 'NAV_TESTS',
                  'name': 'Mock Tests',
                  'item_type': 'ACTION',
                  'route': '/tests/mock',
                  'icon': 'edit',
                  'permission_id': 'perm-tests',
                  'permission_code': 'tests.view',
                  'sort_order': 1,
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00Z',
                  'updated_at': '2026-01-01T00:00:00Z',
                },
              ],
            );
          }
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.adminRoles) {
            return MockHttpClientAdapter.envelope(
              data: [
                {
                  'id': 'role-student',
                  'role_code': 'STUDENT',
                  'role_name': 'Student',
                  'description': 'Learner',
                  'is_active': true,
                  'created_at': '2026-01-01T00:00:00Z',
                  'updated_at': '2026-01-01T00:00:00Z',
                },
              ],
            );
          }
          if (options.method == 'GET' &&
              options.path == ApiEndpoints.roleNavigation('role-student')) {
            return MockHttpClientAdapter.envelope(
              data: {
                'role': {'id': 'role-student', 'role_code': 'STUDENT'},
                'items': [
                  {
                    'id': 'map-1',
                    'role_id': 'role-student',
                    'navigation_item_id': 'nav-tests',
                    'code': 'NAV_TESTS',
                    'name': 'Mock Tests',
                    'item_type': 'ACTION',
                    'route': '/tests/mock',
                    'icon': 'edit',
                    'permission_code': 'tests.view',
                    'show_in_drawer': false,
                    'show_in_bottom_nav': false,
                    'show_in_more': false,
                    'show_in_quick_actions': false,
                    'drawer_order': 0,
                    'bottom_nav_order': 0,
                    'more_order': 0,
                    'quick_action_order': 0,
                    'is_active': false,
                  },
                ],
              },
            );
          }
          if (options.method == 'PUT' &&
              options.path == ApiEndpoints.roleNavigation('role-student')) {
            savedItems = (options.data as Map)['items'] as List<dynamic>;
            return MockHttpClientAdapter.envelope(
              message: 'Role navigation updated',
              data: {
                'role': {'id': 'role-student', 'role_code': 'STUDENT'},
                'items': const [],
              },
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

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(config),
              secureStorageProvider.overrideWithValue(storage),
              tokenManagerProvider.overrideWithValue(tokenManager),
              apiClientProvider.overrideWithValue(client),
            ],
            child: const MaterialApp(
              home: NavigationManagementScreen(initialTabIndex: 1),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Quick Actions'));
        await tester.pumpAndSettle();

        expect(find.text('Perm: tests.view'), findsOneWidget);
        await tester.tap(find.byType(Checkbox).first);
        await tester.pumpAndSettle();

        await tester.tap(find.text('SAVE MAPPING'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();

        expect(savedItems, isNotNull);
        final saved = Map<String, dynamic>.from(savedItems!.single as Map);
        expect(saved['navigation_item_id'], 'nav-tests');
        expect(saved['show_in_quick_actions'], isTrue);
        expect(saved['is_active'], isTrue);
      },
    );
  });
}
