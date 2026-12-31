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
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_loading_state.dart';
import '../../../shared/widgets/app_permission_gate.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../authentication/data/models/auth_models.dart';
import '../../authentication/providers/auth_provider.dart';
import '../providers/user_management_providers.dart';
import 'user_form_screen.dart';

class UserDetailScreen extends ConsumerStatefulWidget {
  final String userId;

  const UserDetailScreen({super.key, required this.userId});

  @override
  ConsumerState<UserDetailScreen> createState() => _UserDetailScreenState();
}

class _UserDetailScreenState extends ConsumerState<UserDetailScreen> {
  UserProfile? _user;
  bool _loading = true;
  bool _mutating = false;
  bool _hasChanges = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await ref
          .read(userManagementServiceProvider)
          .getUser(widget.userId);
      if (!mounted) return;
      setState(() {
        _user = user;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _editUser() async {
    final user = _user;
    if (user == null) return;
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(builder: (_) => UserFormScreen(existingUser: user)),
    );
    if (result != null && mounted) {
      _hasChanges = true;
      await _load();
    }
  }

  Future<void> _toggleStatus() async {
    final user = _user;
    if (user == null || _mutating) return;
    if (!ref.read(permissionCheckerProvider).hasRole(AppConstants.roleTutor)) {
      return;
    }
    final currentUserId = ref.read(authProvider).user?.id;
    if (currentUserId != null && user.id == currentUserId) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text('You cannot deactivate your own account.'),
          ),
        );
      return;
    }

    final nextStatus = !user.isActive;
    final confirmed = await AppDialog.confirm(
      context,
      title: nextStatus ? 'Activate User' : 'Deactivate User',
      message: nextStatus
          ? 'Are you sure you want to activate ${user.fullName}? They will be able to sign in again.'
          : 'Are you sure you want to deactivate ${user.fullName}? This will revoke their active sessions and prevent them from signing in.',
      confirmText: nextStatus ? 'Activate' : 'Deactivate',
      isDestructive: !nextStatus,
    );
    if (!confirmed || !mounted) return;

    setState(() => _mutating = true);
    try {
      final response = await ref
          .read(userManagementServiceProvider)
          .updateUserStatus(userId: user.id, isActive: nextStatus);
      if (!mounted) return;
      setState(() {
        _hasChanges = true;
        _user = response.data ?? user;
      });
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : 'User status updated.',
            ),
          ),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.detailedMessage)));
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  Future<void> _deleteUser() async {
    final user = _user;
    if (user == null || _mutating) return;
    final confirmed = await AppDialog.confirm(
      context,
      title: 'Delete User',
      message:
          'This will soft-delete ${user.fullName}. Do you want to continue?',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _mutating = true);
    try {
      final response = await ref
          .read(userManagementServiceProvider)
          .deleteUser(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response.message.isNotEmpty
                ? response.message
                : 'User deleted successfully.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final currentUserId = ref.watch(authProvider).user?.id;
    final isSelf =
        _user != null && currentUserId != null && _user!.id == currentUserId;
    final colors = context.appColors;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && mounted) {
          Navigator.of(context).pop(true);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('User Details'),
          backgroundColor: colors.surface,
          foregroundColor: colors.textPrimary,
          actions: [
            if (_user != null)
              AppPermissionGate(
                anyRole: const ['TUTOR'],
                child: IconButton(
                  tooltip: 'Edit user',
                  onPressed: _mutating ? null : _editUser,
                  icon: const Icon(Icons.edit_outlined),
                ),
              ),
          ],
        ),
        body: _loading
            ? const AppLoadingState(message: 'Loading user details...')
            : _error != null
            ? AppErrorState(message: _error!, onRetry: _load)
            : _user == null
            ? const AppErrorState(message: 'User not found.')
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          AppAvatar(
                            name: _user!.fullName,
                            imageUrl: _user!.profileImageUrl,
                            config: config,
                            radius: 38,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _user!.fullName,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              _user!.isActive
                                  ? const AppStatusBadge.active()
                                  : const AppStatusBadge.inactive(),
                              ..._user!.roles.map(
                                (role) => AppStatusBadge(label: role),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _row('Account Type', _user!.accountType),
                          _row('Mobile Number', _user!.mobileNumber),
                          _row('Email', _user!.email ?? '—'),
                          _row('Username', _user!.username ?? '—'),
                          if (_user!.studentId != null)
                            _row('Student ID', _user!.studentId!),
                          _row('State / UT', _user!.state ?? '—'),
                          _row('District', _user!.district ?? '—'),
                          _row(
                            'Must Change Password',
                            _user!.mustChangePassword ? 'Yes' : 'No',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppPermissionGate(
                      anyRole: const ['TUTOR'],
                      child: Column(
                        children: [
                          AppButton(
                            text: _user!.isActive
                                ? 'DEACTIVATE USER'
                                : 'ACTIVATE USER',
                            isOutlined: true,
                            isLoading: _mutating,
                            onPressed: (_mutating || isSelf)
                                ? null
                                : _toggleStatus,
                          ),
                          if (isSelf) ...[
                            const SizedBox(height: 6),
                            Text(
                              'You cannot deactivate your own account.',
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: OutlinedButton.icon(
                              onPressed: (_mutating || isSelf)
                                  ? null
                                  : _deleteUser,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colors.error,
                                side: BorderSide(color: colors.error),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              icon: const Icon(Icons.delete_outline),
                              label: const Text(
                                'DELETE USER',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _row(String label, String value) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
