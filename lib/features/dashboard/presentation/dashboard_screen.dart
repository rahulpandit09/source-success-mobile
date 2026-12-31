import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/permissions/permission_checker.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/routing/route_registry.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../navigation/data/models/navigation_models.dart';
import '../../navigation/providers/navigation_provider.dart';
import '../../navigation/widgets/app_bottom_navigation.dart';
import '../../navigation/widgets/app_drawer.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  static List<ResolvedNavigationItem> buildDrawerItems(ResolvedNavigation nav) {
    final existingRoutes = <String>{};
    void collectRoutes(List<ResolvedNavigationItem> items) {
      for (final item in items) {
        if (item.kind == NavigationItemKind.group) {
          collectRoutes(item.children);
        } else if (item.route != null && item.route!.trim().isNotEmpty) {
          existingRoutes.add(RouteRegistry.normalize(item.route!));
        }
      }
    }

    collectRoutes(nav.drawer);

    final computedBottom = ComputedBottomNavigation.compute(
      bottomItems: nav.bottomNavigation,
      moreItems: nav.moreMenu,
    );

    final extraItems = <ResolvedNavigationItem>[];
    for (final item in computedBottom.overflowItems) {
      final route = item.route;
      if (route == null || route.trim().isEmpty) continue;
      final normalized = RouteRegistry.normalize(route);
      if (existingRoutes.add(normalized)) {
        extraItems.add(item);
      }
    }

    if (extraItems.isEmpty) return nav.drawer;
    return List.unmodifiable([...nav.drawer, ...extraItems]);
  }

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final Map<String, Widget> _cachedScreens = <String, Widget>{};

  String? _cachedUserId;
  String? _cachedRbacSignature;
  bool _showingExitDialog = false;

  void _selectRoute(String route) {
    ref.read(activeRouteProvider.notifier).selectRoute(route);
  }

  void _syncCacheForSession(String? userId, PermissionChecker checker) {
    if (_cachedUserId != userId) {
      _cachedUserId = userId;
      _cachedScreens.clear();
    }

    final sortedRoles = checker.roles.toList()..sort();
    final sortedPerms = checker.permissions.toList()..sort();
    final rbacSignature = '${sortedRoles.join(',')}|${sortedPerms.join(',')}';

    if (_cachedRbacSignature != rbacSignature) {
      _cachedRbacSignature = rbacSignature;
      _cachedScreens.removeWhere(
        (route, _) => !RouteRegistry.canAccess(route, checker),
      );
    }
  }

  Widget _buildBody({
    required BuildContext context,
    required String selectedRoute,
    required PermissionChecker checker,
  }) {
    final normalized = RouteRegistry.normalize(selectedRoute);
    if (!RouteRegistry.canAccess(normalized, checker)) {
      return AppRouter.buildScreen(
        context: context,
        route: selectedRoute,
        checker: checker,
        onNavigate: _selectRoute,
      );
    }

    _cachedScreens.putIfAbsent(
      normalized,
      () => KeyedSubtree(
        key: ValueKey('shell_route_$normalized'),
        child: AppRouter.buildScreen(
          context: context,
          route: normalized,
          checker: checker,
          onNavigate: _selectRoute,
        ),
      ),
    );

    final routes = _cachedScreens.keys.toList(growable: false);
    final activeIndex = routes.indexOf(normalized);

    return IndexedStack(
      index: activeIndex < 0 ? 0 : activeIndex,
      children: routes.map((r) => _cachedScreens[r]!).toList(growable: false),
    );
  }

  Future<void> _handleSystemBack(bool didPop) async {
    if (didPop) return;

    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
      return;
    }

    if (ref.read(activeRouteProvider.notifier).popRoute()) {
      return;
    }

    if (_showingExitDialog || !mounted) return;
    _showingExitDialog = true;
    try {
      final shouldExit = await AppDialog.confirm(
        context,
        title: 'Exit App',
        message: 'Are you sure you want to exit VidyaSetu?',
        confirmText: 'Exit',
        cancelText: 'Stay',
      );
      if (shouldExit && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _showingExitDialog = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final config = ref.watch(appConfigProvider);
    final nav = ref.watch(accessibleNavigationProvider);
    final selectedRoute = ref.watch(activeRouteProvider);
    final checker = auth.permissionChecker;
    final user = auth.user;

    _syncCacheForSession(user?.id, checker);
    final drawerItems = DashboardScreen.buildDrawerItems(nav);
    final colors = context.appColors;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        _handleSystemBack(didPop);
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: colors.scaffoldBackground,
        appBar: AppBar(
          backgroundColor: colors.surface,
          foregroundColor: colors.textPrimary,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
          title: Text(
            AppRouter.titleForRoute(selectedRoute),
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => _selectRoute('/profile'),
                child: Tooltip(
                  message: 'Profile',
                  child: AppAvatar(
                    key: ValueKey(
                      '${user?.profileImageUrl}_${auth.profileImageRevision}',
                    ),
                    name: user?.fullName ?? 'User',
                    imageUrl: user?.profileImageUrl,
                    config: config,
                    radius: 17,
                  ),
                ),
              ),
            ),
          ],
        ),
        drawer: AppDrawer(
          items: drawerItems,
          selectedRoute: selectedRoute,
          onSelectRoute: _selectRoute,
        ),
        body: _buildBody(
          context: context,
          selectedRoute: selectedRoute,
          checker: checker,
        ),
        bottomNavigationBar: AppBottomNavigation(
          bottomItems: nav.bottomNavigation,
          selectedRoute: selectedRoute,
          onSelectRoute: _selectRoute,
        ),
      ),
    );
  }
}
