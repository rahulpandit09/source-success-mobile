import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../navigation/providers/navigation_provider.dart';
import '../../navigation/widgets/app_bottom_navigation.dart';
import '../../navigation/widgets/app_drawer.dart';
import '../../navigation/widgets/app_more_menu.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final config = ref.watch(appConfigProvider);
    final nav = ref.watch(accessibleNavigationProvider);
    final selectedRoute = ref.watch(activeRouteProvider);
    final checker = auth.permissionChecker;

    void selectRoute(String route) {
      ref.read(activeRouteProvider.notifier).selectRoute(route);
    }

    final computedBottom = ComputedBottomNavigation.compute(
      bottomItems: nav.bottomNavigation,
      moreItems: nav.moreMenu,
    );

    void openMoreMenu() {
      AppMoreMenu.show(
        context,
        items: computedBottom.overflowItems,
        selectedRoute: selectedRoute,
        onSelectRoute: selectRoute,
      );
    }

    final needsAppBarMore =
        !computedBottom.showMoreDestination &&
        computedBottom.overflowItems.isNotEmpty;

    final user = auth.user;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          AppRouter.titleForRoute(selectedRoute),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (needsAppBarMore)
            IconButton(
              tooltip: 'More options',
              icon: const Icon(Icons.more_vert),
              onPressed: openMoreMenu,
            ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => selectRoute('/profile'),
              child: Tooltip(
                message: 'Profile',
                child: AppAvatar(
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
        items: nav.drawer,
        selectedRoute: selectedRoute,
        onSelectRoute: selectRoute,
      ),
      body: AppRouter.buildScreen(
        context: context,
        route: selectedRoute,
        checker: checker,
        onNavigate: selectRoute,
      ),
      bottomNavigationBar: AppBottomNavigation(
        bottomItems: nav.bottomNavigation,
        moreItems: nav.moreMenu,
        selectedRoute: selectedRoute,
        onSelectRoute: selectRoute,
        onOpenMore: openMoreMenu,
      ),
    );
  }
}
