import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/permissions/permission_checker.dart';
import '../../../core/routing/route_registry.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/models/navigation_models.dart';

class ActiveRouteNotifier extends Notifier<String> {
  static const String rootRoute = '/dashboard';
  List<String> _history = <String>[rootRoute];

  @override
  String build() {
    // Reset route and navigation history whenever user session changes.
    ref.watch(authProvider.select((s) => s.user?.id));
    _history = <String>[rootRoute];
    return rootRoute;
  }

  /// Immutable snapshot of the in-shell navigation stack, rooted at `/dashboard`.
  List<String> get history => List.unmodifiable(_history);

  /// Whether there is an in-shell previous route to return to on Back.
  bool get canPop => _history.length > 1;

  void selectRoute(String route) {
    final normalized = RouteRegistry.normalize(route);
    if (normalized.isEmpty) return;

    if (normalized == rootRoute) {
      resetToRoot();
      return;
    }

    if (state == normalized) return;

    _history = <String>[
      ..._history.where((entry) => entry != normalized),
      normalized,
    ];
    state = normalized;
  }

  /// Pops the current in-shell route back to the previous route in [_history].
  /// Returns `true` if a route was popped, or `false` if already at root.
  bool popRoute() {
    if (_history.length <= 1) {
      return false;
    }
    _history = _history.sublist(0, _history.length - 1);
    state = _history.last;
    return true;
  }

  /// Returns to the root `/dashboard` route and clears intermediate tab history.
  void resetToRoot() {
    _history = <String>[rootRoute];
    if (state != rootRoute) {
      state = rootRoute;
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

/// Normalizes server-driven navigation items recursively without client-side
/// permission or route filtering so every item configured for a role displays.
List<ResolvedNavigationItem> normalizeServerNavigation(
  List<ResolvedNavigationItem> items,
) {
  final result = <ResolvedNavigationItem>[];

  for (final item in items) {
    if (item.kind == NavigationItemKind.group) {
      final children = normalizeServerNavigation(item.children);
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

    result.add(item);
  }

  result.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  return List.unmodifiable(result);
}

final accessibleNavigationProvider = Provider<ResolvedNavigation>((ref) {
  final nav = ref.watch(resolvedNavigationProvider);

  return ResolvedNavigation(
    drawer: normalizeServerNavigation(nav.drawer),
    bottomNavigation: normalizeServerNavigation(nav.bottomNavigation),
    moreMenu: normalizeServerNavigation(nav.moreMenu),
    quickActions: normalizeServerNavigation(nav.quickActions),
  );
});
