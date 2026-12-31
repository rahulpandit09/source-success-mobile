import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/dashboard_stat_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../navigation/providers/navigation_provider.dart';
import '../../navigation/widgets/dashboard_quick_actions.dart';
import '../widgets/welcome_banner.dart';

class TeacherDashboard extends ConsumerWidget {
  final ValueChanged<String> onSelectRoute;

  const TeacherDashboard({super.key, required this.onSelectRoute});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final nav = ref.watch(accessibleNavigationProvider);
    final user = auth.user;
    final colors = context.appColors;

    return RefreshIndicator(
      onRefresh: () => ref.read(authProvider.notifier).refreshCurrentUser(),
      color: colors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WelcomeBanner(
            fullName: user?.fullName ?? 'Teacher',
            roles: auth.roles,
            subtitle: 'Manage your teaching schedule, batches, and students.',
          ),
          const SizedBox(height: 20),
          Text(
            'Teaching Overview',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _buildStatGrid(colors),
          if (nav.quickActions.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: colors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            QuickActionGrid(
              items: nav.quickActions,
              onSelectRoute: onSelectRoute,
            ),
          ],
          const SizedBox(height: 16),
          AppCard(
            onTap: () => onSelectRoute('/settings'),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.infoBackground,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.settings_outlined, color: colors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Settings',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Appearance mode, corporate colors & typography',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right, color: colors.textSecondary),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Assigned courses, batches, and class metrics will display here once the corresponding backend APIs are available.',
            style: TextStyle(
              fontSize: 12,
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatGrid(AppThemeColors colors) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth >= 720 ? 3 : 2;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: [
            DashboardStatCard(
              title: 'Assigned Courses',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.auto_stories_outlined,
              onTap: () => onSelectRoute('/courses'),
            ),
            DashboardStatCard(
              title: 'My Batches',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.groups_outlined,
              onTap: () => onSelectRoute('/batches'),
            ),
            DashboardStatCard(
              title: 'Assigned Students',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.school_outlined,
              accentColor: colors.success,
              onTap: () => onSelectRoute('/attendance'),
            ),
            DashboardStatCard(
              title: 'Tests Created',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.assignment_outlined,
              accentColor: colors.warning,
              onTap: () => onSelectRoute('/tests'),
            ),
            DashboardStatCard(
              title: 'Today\'s Classes',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.video_camera_front_outlined,
              onTap: () => onSelectRoute('/live-classes'),
            ),
          ],
        );
      },
    );
  }
}
