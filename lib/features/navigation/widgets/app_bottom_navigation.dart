import 'package:material_ui/material_ui.dart';

import '../../../core/routing/route_registry.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/navigation_models.dart';

class ComputedBottomNavigation {
  final List<ResolvedNavigationItem> visibleItems;
  final List<ResolvedNavigationItem> overflowItems;
  final bool showMoreDestination;

  const ComputedBottomNavigation({
    required this.visibleItems,
    required this.overflowItems,
    required this.showMoreDestination,
  });

  /// Computes up to 5 bottom bar destinations without silently discarding
  /// any backend bottom-navigation or more-menu items.
  factory ComputedBottomNavigation.compute({
    required List<ResolvedNavigationItem> bottomItems,
    required List<ResolvedNavigationItem> moreItems,
  }) {
    if (bottomItems.length > 5) {
      final visible = bottomItems.take(4).toList();
      final overflow = [...bottomItems.skip(4), ...moreItems];
      return ComputedBottomNavigation(
        visibleItems: visible,
        overflowItems: _dedupeByRoute(overflow),
        showMoreDestination: true,
      );
    }

    if (bottomItems.length <= 4 && moreItems.isNotEmpty) {
      return ComputedBottomNavigation(
        visibleItems: bottomItems,
        overflowItems: moreItems,
        showMoreDestination: true,
      );
    }

    return ComputedBottomNavigation(
      visibleItems: bottomItems,
      overflowItems: moreItems,
      showMoreDestination: false,
    );
  }

  static List<ResolvedNavigationItem> _dedupeByRoute(
    List<ResolvedNavigationItem> items,
  ) {
    final seen = <String>{};
    final result = <ResolvedNavigationItem>[];
    for (final item in items) {
      final key = item.route != null
          ? RouteRegistry.normalize(item.route!)
          : item.id;
      if (seen.add(key)) {
        result.add(item);
      }
    }
    return result;
  }
}

class AppBottomNavigation extends StatelessWidget {
  final List<ResolvedNavigationItem> bottomItems;
  final List<ResolvedNavigationItem> moreItems;
  final String selectedRoute;
  final ValueChanged<String> onSelectRoute;
  final VoidCallback onOpenMore;

  const AppBottomNavigation({
    super.key,
    required this.bottomItems,
    required this.moreItems,
    required this.selectedRoute,
    required this.onSelectRoute,
    required this.onOpenMore,
  });

  @override
  Widget build(BuildContext context) {
    final computed = ComputedBottomNavigation.compute(
      bottomItems: bottomItems,
      moreItems: moreItems,
    );

    final totalDestinations =
        computed.visibleItems.length + (computed.showMoreDestination ? 1 : 0);

    // Material NavigationBar requires at least 2 destinations.
    if (totalDestinations < 2) {
      return const SizedBox.shrink();
    }

    final normalizedSelected = RouteRegistry.normalize(selectedRoute);
    int selectedIndex = computed.visibleItems.indexWhere(
      (item) =>
          item.route != null &&
          RouteRegistry.normalize(item.route!) == normalizedSelected,
    );

    if (selectedIndex == -1 && computed.showMoreDestination) {
      final inMore = computed.overflowItems.any(
        (item) =>
            item.route != null &&
            RouteRegistry.normalize(item.route!) == normalizedSelected,
      );
      if (inMore) {
        selectedIndex = computed.visibleItems.length;
      }
    }

    if (selectedIndex == -1) {
      selectedIndex = 0;
    }

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: NavigationBar(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.infoBackground,
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          if (computed.showMoreDestination &&
              index == computed.visibleItems.length) {
            onOpenMore();
            return;
          }
          final item = computed.visibleItems[index];
          final route = item.route;
          if (route != null && route.isNotEmpty) {
            onSelectRoute(route);
          }
        },
        destinations: [
          for (final item in computed.visibleItems)
            NavigationDestination(
              icon: Icon(NavigationIconRegistry.resolve(item.icon)),
              label: item.name,
            ),
          if (computed.showMoreDestination)
            const NavigationDestination(
              icon: Icon(Icons.more_horiz),
              label: 'More',
            ),
        ],
      ),
    );
  }
}
