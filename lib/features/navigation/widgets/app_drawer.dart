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
    final colors = context.appColors;

    final hasDefaultProfile = !_containsAnyRoute(items, const ['/profile']);
    final hasDefaultSettings = !_containsAnyRoute(items, const [
      '/settings',
      '/admin/settings',
    ]);

    return Drawer(
      backgroundColor: colors.surface,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(
              context,
              user?.fullName ?? 'User',
              user?.profileImageUrl,
              auth.profileImageRevision,
              auth.roles,
              config,
            ),
            Divider(height: 1, color: colors.border),
            Expanded(
              child: items.isEmpty && !hasDefaultProfile && !hasDefaultSettings
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No menu items assigned.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.textSecondary),
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      children: [
                        ...items.map((item) => _buildDrawerItem(context, item)),
                        if (hasDefaultProfile || hasDefaultSettings) ...[
                          if (items.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Divider(height: 1, color: colors.border),
                            ),
                          if (hasDefaultProfile)
                            _buildDefaultTile(
                              context,
                              colors: colors,
                              icon: Icons.person_outline,
                              label: 'Profile',
                              route: '/profile',
                            ),
                          if (hasDefaultSettings)
                            _buildDefaultTile(
                              context,
                              colors: colors,
                              icon: Icons.settings_outlined,
                              label: 'Settings',
                              route: '/settings',
                              matchRoutes: const ['/admin/settings'],
                            ),
                        ],
                      ],
                    ),
            ),
            Divider(height: 1, color: colors.border),
            Padding(
              padding: const EdgeInsets.all(12),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                leading: Icon(Icons.logout, color: colors.error),
                title: Text(
                  'Logout',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: colors.error,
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
    BuildContext context,
    String fullName,
    String? profileImageUrl,
    int profileImageRevision,
    List<String> roles,
    dynamic config,
  ) {
    final colors = context.appColors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.gradientStart, colors.surface],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const AppLogo(size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConstants.appName,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      AppConstants.coachingName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).pop();
              onSelectRoute('/profile');
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  AppAvatar(
                    key: ValueKey('${profileImageUrl}_$profileImageRevision'),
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
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          roles.isEmpty ? 'Member' : roles.join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(BuildContext context, ResolvedNavigationItem item) {
    final colors = context.appColors;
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
            color: hasSelectedChild ? colors.primary : colors.textSecondary,
          ),
          title: Text(
            item.name,
            style: TextStyle(
              fontSize: 14,
              fontWeight: hasSelectedChild ? FontWeight.w700 : FontWeight.w600,
              color: hasSelectedChild ? colors.primary : colors.textPrimary,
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
    final colors = context.appColors;
    final route = item.route;
    final normalized = route == null ? '' : RouteRegistry.normalize(route);
    final isSelected =
        normalized.isNotEmpty &&
        normalized == RouteRegistry.normalize(selectedRoute);

    return ListTile(
      key: ValueKey('drawer_item_${item.id}'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      selected: isSelected,
      selectedTileColor: colors.infoBackground,
      leading: Icon(
        NavigationIconRegistry.resolve(item.icon),
        color: isSelected ? colors.primary : colors.textSecondary,
      ),
      title: Text(
        item.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? colors.primary : colors.textPrimary,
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

  Widget _buildDefaultTile(
    BuildContext context, {
    required AppThemeColors colors,
    required IconData icon,
    required String label,
    required String route,
    List<String> matchRoutes = const [],
  }) {
    final normalizedSelected = RouteRegistry.normalize(selectedRoute);
    final candidates = [route, ...matchRoutes].map(RouteRegistry.normalize);
    final isSelected = candidates.contains(normalizedSelected);

    return ListTile(
      key: ValueKey('drawer_default_$route'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      selected: isSelected,
      selectedTileColor: colors.infoBackground,
      leading: Icon(
        icon,
        color: isSelected ? colors.primary : colors.textSecondary,
      ),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? colors.primary : colors.textPrimary,
        ),
      ),
      onTap: () {
        Navigator.of(context).pop();
        onSelectRoute(route);
      },
    );
  }

  bool _containsAnyRoute(
    List<ResolvedNavigationItem> list,
    List<String> targetRoutes,
  ) {
    final normalizedTargets = targetRoutes.map(RouteRegistry.normalize).toSet();
    for (final item in list) {
      if (item.kind == NavigationItemKind.group) {
        if (_containsAnyRoute(item.children, targetRoutes)) return true;
      } else if (item.route != null &&
          normalizedTargets.contains(RouteRegistry.normalize(item.route!))) {
        return true;
      }
    }
    return false;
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
