import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_permission_gate.dart';
import '../../../shared/widgets/dashboard_stat_card.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../navigation/providers/navigation_provider.dart';
import '../../navigation/widgets/dashboard_quick_actions.dart';
import '../../user_management/providers/user_management_providers.dart';
import '../widgets/welcome_banner.dart';

class TutorDashboardCounts {
  final int? totalStudents;
  final int? totalTeachers;
  final String? errorMessage;

  const TutorDashboardCounts({
    this.totalStudents,
    this.totalTeachers,
    this.errorMessage,
  });
}

class TutorDashboard extends ConsumerStatefulWidget {
  final ValueChanged<String> onSelectRoute;

  const TutorDashboard({super.key, required this.onSelectRoute});

  @override
  ConsumerState<TutorDashboard> createState() => _TutorDashboardState();
}

class _TutorDashboardState extends ConsumerState<TutorDashboard> {
  TutorDashboardCounts _counts = const TutorDashboardCounts();
  bool _loadingCounts = false;

  @override
  void initState() {
    super.initState();
    _loadCounts();
  }

  Future<void> _loadCounts() async {
    final checker = ref.read(permissionCheckerProvider);
    // Only invoke Tutor-only user APIs when authorized as Tutor.
    if (!checker.hasRole('TUTOR')) return;

    setState(() => _loadingCounts = true);
    try {
      final service = ref.read(userManagementServiceProvider);
      final students = await service.listUsers(
        page: 1,
        pageSize: 1,
        role: 'STUDENT',
      );
      final teachers = await service.listUsers(
        page: 1,
        pageSize: 1,
        role: 'TEACHER',
      );
      if (!mounted) return;
      setState(() {
        _counts = TutorDashboardCounts(
          totalStudents: students.total,
          totalTeachers: teachers.total,
        );
        _loadingCounts = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _counts = const TutorDashboardCounts(
          errorMessage: 'Unable to load user counts.',
        );
        _loadingCounts = false;
      });
    }
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(authProvider.notifier).refreshCurrentUser(),
      _loadCounts(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final nav = ref.watch(accessibleNavigationProvider);
    final user = auth.user;
    final colors = context.appColors;

    return RefreshIndicator(
      onRefresh: _refresh,
      color: colors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          WelcomeBanner(
            fullName: user?.fullName ?? 'Administrator',
            roles: auth.roles,
            subtitle: 'Manage users, roles, permissions, navigation, and academic operations.',
          ),
          const SizedBox(height: 20),
          Text(
            'Center Overview',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          _buildStatGrid(colors),
          if (_counts.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _counts.errorMessage!,
              style: TextStyle(fontSize: 12, color: colors.error),
            ),
          ],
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
              onSelectRoute: widget.onSelectRoute,
            ),
          ],
          const SizedBox(height: 22),
          AppPermissionGate(
            anyRole: const ['TUTOR'],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Administration',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                _buildAdminTile(
                  colors: colors,
                  icon: Icons.people_outline,
                  title: 'User Management',
                  subtitle: 'Create, edit, activate, or remove users',
                  onTap: () => widget.onSelectRoute('/users'),
                ),
                const SizedBox(height: 10),
                _buildAdminTile(
                  colors: colors,
                  icon: Icons.admin_panel_settings_outlined,
                  title: 'Roles & Permissions',
                  subtitle: 'Configure effective role permission sets',
                  onTap: () => widget.onSelectRoute('/admin/roles'),
                ),
                const SizedBox(height: 10),
                _buildAdminTile(
                  colors: colors,
                  icon: Icons.menu_open_outlined,
                  title: 'Navigation Management',
                  subtitle:
                      'Manage menus, drawers, bottom tabs & quick actions',
                  onTap: () => widget.onSelectRoute('/admin/navigation'),
                ),
                const SizedBox(height: 10),
                _buildAdminTile(
                  colors: colors,
                  icon: Icons.settings_outlined,
                  title: 'Settings',
                  subtitle: 'Appearance mode, corporate colors & typography',
                  onTap: () => widget.onSelectRoute('/admin/settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatGrid(AppThemeColors colors) {
    final studentValue = _loadingCounts
        ? '...'
        : (_counts.totalStudents?.toString() ?? '—');
    final teacherValue = _loadingCounts
        ? '...'
        : (_counts.totalTeachers?.toString() ?? '—');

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
              title: 'Total Students',
              value: studentValue,
              subtitle: _counts.totalStudents != null
                  ? 'Live from user directory'
                  : 'Tutor permission required',
              icon: Icons.school_outlined,
              onTap: () => widget.onSelectRoute('/users'),
            ),
            DashboardStatCard(
              title: 'Total Teachers',
              value: teacherValue,
              subtitle: _counts.totalTeachers != null
                  ? 'Live from user directory'
                  : 'Tutor permission required',
              icon: Icons.person_outline,
              accentColor: colors.success,
              onTap: () => widget.onSelectRoute('/users'),
            ),
            DashboardStatCard(
              title: 'Courses',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.auto_stories_outlined,
              accentColor: colors.warning,
              onTap: () => widget.onSelectRoute('/courses'),
            ),
            DashboardStatCard(
              title: 'Active Tests',
              value: '—',
              subtitle: 'API not configured',
              icon: Icons.fact_check_outlined,
              onTap: () => widget.onSelectRoute('/tests'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAdminTile({
    required AppThemeColors colors,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.infoBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12.5, color: colors.textSecondary),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: colors.textSecondary),
        ],
      ),
    );
  }
}
