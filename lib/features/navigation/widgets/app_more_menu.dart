import 'package:material_ui/material_ui.dart';

import '../../../core/routing/route_registry.dart';
import '../../../core/theme/app_colors.dart';
import '../data/models/navigation_models.dart';

class AppMoreMenu {
  AppMoreMenu._();

  static Future<void> show(
    BuildContext context, {
    required List<ResolvedNavigationItem> items,
    required String selectedRoute,
    required ValueChanged<String> onSelectRoute,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.appColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final colors = sheetContext.appColors;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(sheetContext).size.height * 0.72,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Text(
                        'More Options',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: colors.border),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No additional menu items available.',
                      style: TextStyle(color: colors.textSecondary),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final route = item.route;
                        final isSelected =
                            route != null &&
                            RouteRegistry.normalize(route) ==
                                RouteRegistry.normalize(selectedRoute);

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          selected: isSelected,
                          selectedTileColor: colors.infoBackground,
                          leading: Icon(
                            NavigationIconRegistry.resolve(item.icon),
                            color: isSelected
                                ? colors.primary
                                : colors.textSecondary,
                          ),
                          title: Text(
                            item.name,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected
                                  ? colors.primary
                                  : colors.textPrimary,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right,
                            color: colors.textSecondary,
                          ),
                          onTap: route == null
                              ? null
                              : () {
                                  Navigator.of(sheetContext).pop();
                                  onSelectRoute(route);
                                },
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }
}
