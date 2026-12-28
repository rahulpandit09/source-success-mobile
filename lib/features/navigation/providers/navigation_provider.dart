import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permission_checker.dart';
import '../../../core/routing/route_registry.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/models/navigation_models.dart';

class ActiveRouteNotifier extends Notifier<String> {
  @override
  String build() {
    // Reset selected route whenever user session changes.
    ref.watch(authProvider.select((s) => s.user?.id));
    return '/dashboard';
  }

  void selectRoute(String route) {
    final normalized = RouteRegistry.normalize(route);
    if (normalized.isNotEmpty) {
      state = normalized;
    }
  }
}

final activeRouteProvider = NotifierProvider<ActiveRouteNotifier, String>(
  ActiveRouteNotifier.new,
);

/// Filters backend navigation items recursively against [PermissionChecker]
/// and registered route requirements. Groups with no accessible children are
/// hidden.
List<ResolvedNavigationItem> filterAccessibleNavigation(
  List<ResolvedNavigationItem> items,
  PermissionChecker checker,
) {
  final result = <ResolvedNavigationItem>[];

  for (final item in items) {
    if (item.kind == NavigationItemKind.group) {
      final children = filterAccessibleNavigation(item.children, checker);
      if (children.isNotEmpty) {
        result.add(
          ResolvedNavigationItem(
            id: item.id,
            code: item.code,
            name: item.name,
            itemType: item.itemType,
            kind: item.kind,
            route: item.route,
            icon: item.icon,
            permissionCode: item.permissionCode,
            sortOrder: item.sortOrder,
            children: children,
          ),
        );
      }
      continue;
    }

    if (item.kind == NavigationItemKind.unknown) {
      continue;
    }

    final route = item.route;
    if (route == null || route.trim().isEmpty) {
      continue;
    }

    final itemPerm = item.permissionCode;
    if (itemPerm != null &&
        itemPerm.isNotEmpty &&
        !checker.hasPermission(itemPerm)) {
      continue;
    }

    if (!RouteRegistry.canAccess(route, checker)) {
      continue;
    }

    result.add(item);
  }

  result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  return List.unmodifiable(result);
}

final accessibleNavigationProvider = Provider<ResolvedNavigation>((ref) {
  final nav = ref.watch(resolvedNavigationProvider);
  final checker = ref.watch(permissionCheckerProvider);

  return ResolvedNavigation(
    drawer: filterAccessibleNavigation(nav.drawer, checker),
    bottomNavigation: filterAccessibleNavigation(nav.bottomNavigation, checker),
    moreMenu: filterAccessibleNavigation(nav.moreMenu, checker),
    quickActions: filterAccessibleNavigation(nav.quickActions, checker),
  );
});
