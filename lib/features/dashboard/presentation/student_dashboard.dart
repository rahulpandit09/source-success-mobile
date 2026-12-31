import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/dashboard_stat_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../navigation/providers/navigation_provider.dart';
import '../../navigation/widgets/dashboard_quick_actions.dart';
import '../widgets/welcome_banner.dart';

class StudentDashboard extends ConsumerWidget {
  final ValueChanged<String> onSelectRoute;

  const StudentDashboard({super.key, required this.onSelectRoute});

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
            fullName: user?.fullName ?? 'Student',
            roles: auth.roles,
            studentId: user?.studentId,
            subtitle: 'Continue learning with your courses, notes, and tests.',
          ),
          const SizedBox(height: 20),
          Text(
            'Learning Overview',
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
            'Course, test, and score statistics will populate automatically when the academic APIs are published.',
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
        final crossAxisCount = constraints.maxWidth >= 680 ? 4 : 2;
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.15,
          children: [
            DashboardStatCard(
              title: 'Enrolled Courses',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.auto_stories_outlined,
              onTap: () => onSelectRoute('/courses/my'),
            ),
            DashboardStatCard(
              title: 'Tests Completed',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.fact_check_outlined,
              accentColor: colors.success,
              onTap: () => onSelectRoute('/tests'),
            ),
            DashboardStatCard(
              title: 'Average Score',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.emoji_events_outlined,
              accentColor: colors.warning,
              onTap: () => onSelectRoute('/results'),
            ),
            DashboardStatCard(
              title: 'Upcoming Tests',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.calendar_today_outlined,
              accentColor: colors.primary,
              onTap: () => onSelectRoute('/tests/mock'),
            ),
          ],
        );
      },
    );
  }
}
