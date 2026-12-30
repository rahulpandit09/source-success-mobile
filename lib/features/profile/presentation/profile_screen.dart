import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../authentication/data/models/auth_models.dart';
import '../../authentication/presentation/change_password_screen.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/profile_service.dart';

final profileServiceProvider = Provider<ProfileService>((ref) {
  return ProfileService(ref.watch(apiClientProvider));
});

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  List<SessionInfo> _sessions = const [];
  bool _loadingSessions = false;
  String? _sessionError;
  bool _removingImage = false;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _refreshProfile() async {
    setState(() => _refreshing = true);
    try {
      await ref.read(authProvider.notifier).refreshCurrentUser();
      await _loadSessions();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loadingSessions = true;
      _sessionError = null;
    });
    try {
      final sessions = await ref.read(authRepositoryProvider).getSessions();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _loadingSessions = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _sessionError = e.message;
        _loadingSessions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sessionError = 'Unable to load active sessions.';
        _loadingSessions = false;
      });
    }
  }

  Future<void> _removeProfileImage() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Remove Profile Image',
      message: 'Are you sure you want to remove your current profile photo?',
      confirmText: 'Remove',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _removingImage = true);
    try {
      final response = await ref
          .read(profileServiceProvider)
          .deleteProfileImage();
      if (!mounted) return;
      ref
          .read(authProvider.notifier)
          .updateProfileImageUrl(response.data?.profileImageUrl);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response.message.isNotEmpty
                ? response.message
                : 'Profile image removed.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _removingImage = false);
    }
  }

  Future<void> _revokeSession(SessionInfo session) async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Revoke Session',
      message: 'Sign out device "${session.deviceName}"?',
      confirmText: 'Revoke',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(authRepositoryProvider).revokeSession(session.id);
      if (!mounted) return;
      if (session.isCurrent) {
        await ref.read(authProvider.notifier).logout();
      } else {
        await _loadSessions();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _logout() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Logout',
      message: 'Are you sure you want to sign out of this device?',
      confirmText: 'Logout',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(authProvider.notifier).logout();
  }

  Future<void> _logoutAll() async {
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Logout All Devices',
      message: 'This will revoke all active sessions across all your devices. Continue?',
      confirmText: 'Logout All',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(authProvider.notifier).logoutAll();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final config = ref.watch(appConfigProvider);
    final user = auth.user;

    if (user == null) {
      return const Center(child: Text('No authenticated user found.'));
    }

    return RefreshIndicator(
      onRefresh: _refreshProfile,
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                AppAvatar(
                  name: user.fullName,
                  imageUrl: user.profileImageUrl,
                  config: config,
                  radius: 42,
                ),
                const SizedBox(height: 12),
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: user.roles
                      .map((role) => AppStatusBadge(label: role))
                      .toList(),
                ),
                if (user.profileImageUrl != null &&
                    user.profileImageUrl!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  TextButton.icon(
                    onPressed: _removingImage ? null : _removeProfileImage,
                    icon: const Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AppColors.error,
                    ),
                    label: Text(
                      _removingImage ? 'Removing...' : 'Remove photo',
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
                if (_refreshing) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(minHeight: 2),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Account Details',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _detailRow('Mobile Number', user.mobileNumber, Icons.phone),
                if (user.email != null)
                  _detailRow('Email', user.email!, Icons.email_outlined),
                if (user.username != null)
                  _detailRow('Username', user.username!, Icons.alternate_email),
                if (user.studentId != null)
                  _detailRow(
                    'Student ID',
                    user.studentId!,
                    Icons.badge_outlined,
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Profile details are managed by your coaching administrator.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Security',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  text: 'CHANGE PASSWORD',
                  isOutlined: true,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ChangePasswordScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                AppButton(text: 'LOGOUT', onPressed: _logout),
                if (auth.permissionChecker.hasRole(AppConstants.roleTutor)) ...[
                  const SizedBox(height: 10),
                  Center(
                    child: TextButton(
                      onPressed: _logoutAll,
                      child: const Text(
                        'Sign out from all devices',
                        style: TextStyle(
                          color: AppColors.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Active Sessions',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh sessions',
                      onPressed: _loadingSessions ? null : _loadSessions,
                      icon: const Icon(Icons.refresh, color: AppColors.primary),
                    ),
                  ],
                ),
                if (_loadingSessions)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_sessionError != null)
                  Text(
                    _sessionError!,
                    style: const TextStyle(color: AppColors.error),
                  )
                else if (_sessions.isEmpty)
                  const Text(
                    'No active sessions returned.',
                    style: TextStyle(color: AppColors.textSecondary),
                  )
                else
                  ..._sessions.map((session) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        session.isCurrent
                            ? Icons.phone_android
                            : Icons.devices_outlined,
                        color: session.isCurrent
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              session.deviceName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (session.isCurrent)
                            const AppStatusBadge.active(label: 'This device'),
                        ],
                      ),
                      subtitle: Text(
                        '${session.platform}${session.ipAddress != null ? ' • ${session.ipAddress}' : ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Revoke session',
                        icon: const Icon(
                          Icons.logout,
                          size: 20,
                          color: AppColors.error,
                        ),
                        onPressed: () => _revokeSession(session),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
