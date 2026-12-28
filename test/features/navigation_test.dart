import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/permissions/permission_checker.dart';
import 'package:my_first_app/features/navigation/data/models/navigation_models.dart';
import 'package:my_first_app/features/navigation/providers/navigation_provider.dart';
import 'package:my_first_app/features/navigation/widgets/app_bottom_navigation.dart';
import 'package:my_first_app/features/navigation/widgets/app_drawer.dart';
import 'package:my_first_app/features/navigation/widgets/dashboard_quick_actions.dart';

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

    test('reserves More destination when bottom items exceed 5', () {
      final computed = ComputedBottomNavigation.compute(
        bottomItems: List.generate(6, makeItem),
        moreItems: [makeItem(99)],
      );
      expect(computed.visibleItems.length, 4);
      expect(computed.showMoreDestination, isTrue);
      expect(computed.overflowItems.length, 3);
    });

    test('keeps 5 items intact and flags app bar more access', () {
      final computed = ComputedBottomNavigation.compute(
        bottomItems: List.generate(5, makeItem),
        moreItems: [makeItem(99)],
      );
      expect(computed.visibleItems.length, 5);
      expect(computed.showMoreDestination, isFalse);
      expect(computed.overflowItems.length, 1);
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
  });
}
