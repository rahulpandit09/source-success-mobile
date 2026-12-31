import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_loading_state.dart';
import '../../../shared/widgets/app_permission_gate.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../authentication/data/models/auth_models.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/models/user_management_models.dart';
import '../providers/user_management_providers.dart';
import 'user_detail_screen.dart';
import 'user_form_screen.dart';

class UsersListScreen extends ConsumerStatefulWidget {
  final String? initialRoleFilter;

  const UsersListScreen({super.key, this.initialRoleFilter});

  @override
  ConsumerState<UsersListScreen> createState() => _UsersListScreenState();
}

class _UsersListScreenState extends ConsumerState<UsersListScreen> {
  final _searchController = TextEditingController();
  CancelToken? _cancelToken;

  UserListResult? _result;
  int _page = 1;
  String? _roleFilter;
  bool? _activeFilter;
  bool _loading = true;
  String? _error;
  final Set<String> _togglingUserIds = <String>{};

  @override
  void initState() {
    super.initState();
    _roleFilter = widget.initialRoleFilter;
    _fetchUsers();
  }

  @override
  void dispose() {
    _cancelToken?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchUsers({int page = 1}) async {
    _cancelToken?.cancel();
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;

    setState(() {
      _loading = true;
      _error = null;
      _page = page;
    });

    try {
      final result = await ref
          .read(userManagementServiceProvider)
          .listUsers(
            page: page,
            pageSize: 20,
            search: _searchController.text.trim().isEmpty
                ? null
                : _searchController.text.trim(),
            role: _roleFilter,
            isActive: _activeFilter,
            cancelToken: cancelToken,
          );
      if (!mounted) return;
      setState(() {
        _result = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (e.isCancelled || !mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _openCreateUser() async {
    final created = await Navigator.of(
      context,
    ).push<Object?>(MaterialPageRoute(builder: (_) => const UserFormScreen()));
    if (created != null && mounted) {
      await _fetchUsers(page: 1);
    }
  }

  Future<void> _openUserDetail(String userId) async {
    final changed = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(builder: (_) => UserDetailScreen(userId: userId)),
    );
    if (changed != null && mounted) {
      await _fetchUsers(page: _page);
    }
  }

  Future<void> _toggleUserStatus(UserProfile user) async {
    if (!ref.read(permissionCheckerProvider).hasRole(AppConstants.roleTutor)) {
      return;
    }
    if (_togglingUserIds.contains(user.id)) return;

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

    setState(() => _togglingUserIds.add(user.id));
    try {
      final response = await ref
          .read(userManagementServiceProvider)
          .updateUserStatus(userId: user.id, isActive: nextStatus);
      if (!mounted) return;

      final updatedUser = response.data;
      if (_activeFilter != null) {
        await _fetchUsers(page: _page);
      } else if (_result != null && updatedUser != null) {
        final updatedItems = _result!.items
            .map((entry) => entry.id == user.id ? updatedUser : entry)
            .toList(growable: false);
        setState(() {
          _result = UserListResult(
            items: updatedItems,
            total: _result!.total,
            page: _result!.page,
            pageSize: _result!.pageSize,
            totalPages: _result!.totalPages,
          );
        });
      } else {
        await _fetchUsers(page: _page);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : (nextStatus
                        ? '${user.fullName} activated.'
                        : '${user.fullName} deactivated.'),
            ),
          ),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(e.detailedMessage)));
    } finally {
      if (mounted) {
        setState(() => _togglingUserIds.remove(user.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    final currentUserId = ref.watch(authProvider).user?.id;
    final colors = context.appColors;

    return Scaffold(
      backgroundColor: colors.scaffoldBackground,
      floatingActionButton: AppPermissionGate(
        anyRole: const ['TUTOR'],
        child: FloatingActionButton.extended(
          onPressed: _openCreateUser,
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Add User'),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                AppSearchField(
                  controller: _searchController,
                  hintText: 'Search by name, mobile, email...',
                  onSubmitted: () => _fetchUsers(page: 1),
                  onClear: () => _fetchUsers(page: 1),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _roleChip('All', null),
                      const SizedBox(width: 6),
                      _roleChip('Tutor', 'TUTOR'),
                      const SizedBox(width: 6),
                      _roleChip('Teacher', 'TEACHER'),
                      const SizedBox(width: 6),
                      _roleChip('Student', 'STUDENT'),
                      const SizedBox(width: 12),
                      _statusChip('Any', null),
                      const SizedBox(width: 6),
                      _statusChip('Active', true),
                      const SizedBox(width: 6),
                      _statusChip('Inactive', false),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const AppLoadingState(message: 'Loading users...')
                : _error != null
                ? AppErrorState(
                    message: _error!,
                    onRetry: () => _fetchUsers(page: _page),
                  )
                : (_result == null || _result!.items.isEmpty)
                ? AppEmptyState(
                    icon: Icons.people_outline,
                    title: 'No users found',
                    message:
                        'Adjust your search or filters, or create a new user.',
                  )
                : RefreshIndicator(
                    onRefresh: () => _fetchUsers(page: _page),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 92),
                      itemCount: _result!.items.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (index == _result!.items.length) {
                          return _buildPaginationBar();
                        }
                        final user = _result!.items[index];
                        final isSelf =
                            currentUserId != null && user.id == currentUserId;
                        final isToggling = _togglingUserIds.contains(user.id);
                        return AppCard(
                          onTap: () => _openUserDetail(user.id),
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              AppAvatar(
                                name: user.fullName,
                                imageUrl: user.profileImageUrl,
                                config: config,
                                radius: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isSelf
                                          ? '${user.fullName} (You)'
                                          : user.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: colors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user.email != null
                                          ? '${user.mobileNumber} • ${user.email}'
                                          : user.mobileNumber,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: colors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        user.isActive
                                            ? const AppStatusBadge.active()
                                            : const AppStatusBadge.inactive(),
                                        ...user.roles.map(
                                          (r) => AppStatusBadge(
                                            label: r,
                                            tone: StatusBadgeTone.info,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              AppPermissionGate(
                                anyRole: const ['TUTOR'],
                                child: isToggling
                                    ? const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 10,
                                        ),
                                        child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      )
                                    : Tooltip(
                                        message: isSelf
                                            ? 'You cannot deactivate your own account'
                                            : (user.isActive
                                                  ? 'Deactivate user'
                                                  : 'Activate user'),
                                        child: Switch.adaptive(
                                          value: user.isActive,
                                          onChanged: isSelf
                                              ? null
                                              : (_) => _toggleUserStatus(user),
                                        ),
                                      ),
                              ),
                              Icon(
                                Icons.chevron_right,
                                color: colors.textSecondary,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _roleChip(String label, String? role) {
    final selected = _roleFilter == role;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _roleFilter = role);
        _fetchUsers(page: 1);
      },
    );
  }

  Widget _statusChip(String label, bool? active) {
    final selected = _activeFilter == active;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _activeFilter = active);
        _fetchUsers(page: 1);
      },
    );
  }

  Widget _buildPaginationBar() {
    final result = _result!;
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Total: ${result.total} • Page ${result.page}/${result.totalPages}',
            style: TextStyle(fontSize: 12.5, color: colors.textSecondary),
          ),
          Row(
            children: [
              IconButton(
                onPressed: result.page > 1
                    ? () => _fetchUsers(page: result.page - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                onPressed: result.page < result.totalPages
                    ? () => _fetchUsers(page: result.page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
