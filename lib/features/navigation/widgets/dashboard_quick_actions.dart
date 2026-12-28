import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../data/models/navigation_models.dart';

class QuickActionCard extends StatelessWidget {
  final ResolvedNavigationItem item;
  final VoidCallback onTap;

  const QuickActionCard({super.key, required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      borderRadius: 18,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.infoBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              NavigationIconRegistry.resolve(item.icon),
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            item.name,
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class QuickActionGrid extends StatelessWidget {
  final List<ResolvedNavigationItem> items;
  final ValueChanged<String> onSelectRoute;

  const QuickActionGrid({
    super.key,
    required this.items,
    required this.onSelectRoute,
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 700
            ? 4
            : constraints.maxWidth >= 460
            ? 3
            : 2;

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: crossAxisCount == 2 ? 1.45 : 1.15,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return QuickActionCard(
              item: item,
              onTap: () {
                final route = item.route;
                if (route != null && route.isNotEmpty) {
                  onSelectRoute(route);
                }
              },
            );
          },
        );
      },
    );
  }
}
