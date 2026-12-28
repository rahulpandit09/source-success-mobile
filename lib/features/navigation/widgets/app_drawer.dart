import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/routing/route_registry.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/models/navigation_models.dart';

class AppDrawer extends ConsumerWidget {
  final List<ResolvedNavigationItem> items;
  final String selectedRoute;
  final ValueChanged<String> onSelectRoute;

  const AppDrawer({
    super.key,
    required this.items,
    required this.selectedRoute,
    required this.onSelectRoute,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final config = ref.watch(appConfigProvider);
    final user = auth.user;

    return Drawer(
      backgroundColor: AppColors.white,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(
              user?.fullName ?? 'User',
              user?.profileImageUrl,
              auth.roles,
              config,
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: items.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No menu items assigned.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      children: items
                          .map((item) => _buildDrawerItem(context, item))
                          .toList(),
                    ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: const Icon(Icons.logout, color: AppColors.error),
                title: const Text(
                  'Logout',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
                onTap: () => _confirmLogout(context, ref),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    String fullName,
    String? profileImageUrl,
    List<String> roles,
    dynamic config,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.gradientStart, AppColors.white],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppLogo(size: 40),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConstants.appName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      AppConstants.coachingName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              AppAvatar(
                name: fullName,
                imageUrl: profileImageUrl,
                config: config,
                radius: 24,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      roles.isEmpty ? 'Member' : roles.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, ResolvedNavigationItem item) {
    final iconData = NavigationIconRegistry.resolve(item.icon);

    if (item.kind == NavigationItemKind.group) {
      final hasSelectedChild = _groupContainsRoute(item, selectedRoute);
      return Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: ValueKey('drawer_group_${item.id}'),
          initiallyExpanded: hasSelectedChild,
          leading: Icon(
            iconData,
            color: hasSelectedChild
                ? AppColors.primary
                : AppColors.textSecondary,
          ),
          title: Text(
            item.name,
            style: TextStyle(
              fontSize: 14,
              fontWeight: hasSelectedChild ? FontWeight.w700 : FontWeight.w600,
              color: hasSelectedChild
                  ? AppColors.primary
                  : AppColors.textPrimary,
            ),
          ),
          childrenPadding: const EdgeInsets.only(left: 16),
          children: item.children
              .map((child) => _buildLeafTile(context, child))
              .toList(),
        ),
      );
    }

    return _buildLeafTile(context, item);
  }

  Widget _buildLeafTile(BuildContext context, ResolvedNavigationItem item) {
    final route = item.route;
    final normalized = route == null ? '' : RouteRegistry.normalize(route);
    final isSelected =
        normalized.isNotEmpty &&
        normalized == RouteRegistry.normalize(selectedRoute);

    return ListTile(
      key: ValueKey('drawer_item_${item.id}'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      selected: isSelected,
      selectedTileColor: AppColors.infoBackground,
      leading: Icon(
        NavigationIconRegistry.resolve(item.icon),
        color: isSelected ? AppColors.primary : AppColors.textSecondary,
      ),
      title: Text(
        item.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? AppColors.primary : AppColors.textPrimary,
        ),
      ),
      onTap: route == null
          ? null
          : () {
              Navigator.of(context).pop();
              onSelectRoute(route);
            },
    );
  }

  bool _groupContainsRoute(ResolvedNavigationItem group, String route) {
    final normalizedTarget = RouteRegistry.normalize(route);
    for (final child in group.children) {
      if (child.kind == NavigationItemKind.group) {
        if (_groupContainsRoute(child, route)) return true;
      } else if (child.route != null &&
          RouteRegistry.normalize(child.route!) == normalizedTarget) {
        return true;
      }
    }
    return false;
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Logout',
      message: 'Are you sure you want to sign out from VidyaSetu?',
      confirmText: 'Logout',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;
    Navigator.of(context).pop();
    await ref.read(authProvider.notifier).logout();
  }
}
