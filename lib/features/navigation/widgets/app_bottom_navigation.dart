import 'package:material_ui/material_ui.dart';

import '../../../core/routing/route_registry.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/navigation_models.dart';

class ComputedBottomNavigation {
  static const int maxBottomDestinations = 4;

  final List<ResolvedNavigationItem> visibleItems;
  final List<ResolvedNavigationItem> overflowItems;
  final bool showMoreDestination;

  const ComputedBottomNavigation({
    required this.visibleItems,
    required this.overflowItems,
    required this.showMoreDestination,
  });

  /// Shows up to 4 bottom navigation destinations directly with no "More"
  /// destination; any remaining items are surfaced in the sidebar drawer.
  factory ComputedBottomNavigation.compute({
    required List<ResolvedNavigationItem> bottomItems,
    List<ResolvedNavigationItem> moreItems = const [],
  }) {
    final visible = bottomItems.take(maxBottomDestinations).toList();
    final overflow = [...bottomItems.skip(maxBottomDestinations), ...moreItems];
    return ComputedBottomNavigation(
      visibleItems: visible,
      overflowItems: _dedupeByRoute(overflow),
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
  final String selectedRoute;
  final ValueChanged<String> onSelectRoute;

  const AppBottomNavigation({
    super.key,
    required this.bottomItems,
    required this.selectedRoute,
    required this.onSelectRoute,
  });

  @override
  Widget build(BuildContext context) {
    final computed = ComputedBottomNavigation.compute(bottomItems: bottomItems);

    // Material NavigationBar requires at least 2 destinations.
    if (computed.visibleItems.length < 2) {
      return const SizedBox.shrink();
    }

    final normalizedSelected = RouteRegistry.normalize(selectedRoute);
    var selectedIndex = computed.visibleItems.indexWhere(
      (item) =>
          item.route != null &&
          RouteRegistry.normalize(item.route!) == normalizedSelected,
    );

    if (selectedIndex == -1) {
      var bestMatchLength = -1;
      for (var i = 0; i < computed.visibleItems.length; i++) {
        final rawRoute = computed.visibleItems[i].route;
        if (rawRoute == null || rawRoute.trim().isEmpty) continue;
        final itemRoute = RouteRegistry.normalize(rawRoute);
        if (itemRoute != '/' &&
            normalizedSelected.startsWith('$itemRoute/') &&
            itemRoute.length > bestMatchLength) {
          bestMatchLength = itemRoute.length;
          selectedIndex = i;
        }
      }
    }

    if (selectedIndex == -1) {
      selectedIndex = 0;
    }

    final colors = context.appColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: NavigationBar(
        backgroundColor: colors.surface,
        indicatorColor: colors.infoBackground,
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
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
        ],
      ),
    );
  }
}
