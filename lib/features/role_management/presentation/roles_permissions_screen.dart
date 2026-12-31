import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_checkbox.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_loading_state.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../authentication/providers/auth_provider.dart';
import '../data/models/role_permission_models.dart';
import '../providers/role_permission_providers.dart';

class RolesPermissionsScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const RolesPermissionsScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<RolesPermissionsScreen> createState() =>
      _RolesPermissionsScreenState();
}

class _RolesPermissionsScreenState extends ConsumerState<RolesPermissionsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchController = TextEditingController();

  List<RoleModel> _roles = const [];
  List<PermissionModel> _allPermissions = const [];
  RoleModel? _selectedRole;
  Set<String> _assignedPermissionIds = {};
  Set<String> _initialPermissionIds = {};

  bool _loading = true;
  bool _loadingRolePerms = false;
  bool _saving = false;
  String? _error;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    _loadInitial();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final service = ref.read(rolePermissionServiceProvider);
      final roles = await service.listRoles();
      final permissions = await service.listPermissions();
      if (!mounted) return;
      final selected = _selectedRole != null
          ? roles.where((r) => r.id == _selectedRole!.id).firstOrNull ??
                roles.firstOrNull
          : roles.firstOrNull;
      setState(() {
        _roles = roles;
        _allPermissions = permissions;
        _selectedRole = selected;
        _loading = false;
      });
      if (selected != null) {
        await _loadPermissionsForRole(selected);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadPermissionsForRole(RoleModel role) async {
    setState(() {
      _selectedRole = role;
      _loadingRolePerms = true;
    });
    try {
      final data = await ref
          .read(rolePermissionServiceProvider)
          .getRolePermissions(role.id);
      if (!mounted) return;
      final ids = data.permissions.map((p) => p.id).toSet();
      setState(() {
        _assignedPermissionIds = {...ids};
        _initialPermissionIds = {...ids};
        _loadingRolePerms = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingRolePerms = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  bool get _hasChanges =>
      _assignedPermissionIds.length != _initialPermissionIds.length ||
      !_assignedPermissionIds.containsAll(_initialPermissionIds);

  Future<void> _savePermissions() async {
    final role = _selectedRole;
    if (role == null || _saving) return;

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Replace Role Permissions',
      message:
          'Save ${_assignedPermissionIds.length} permissions for role "${role.roleName}" (${role.roleCode})? This replaces its full permission set.',
      confirmText: 'Save',
    );
    if (!confirmed || !mounted) return;

    setState(() => _saving = true);
    try {
      final response = await ref
          .read(rolePermissionServiceProvider)
          .replaceRolePermissions(
            roleId: role.id,
            // Full set preserved even when search filters hide checked items.
            permissionIds: _assignedPermissionIds.toList(),
          );
      if (!mounted) return;

      final savedIds =
          response.data?.permissions.map((p) => p.id).toSet() ??
          {..._assignedPermissionIds};
      setState(() {
        _assignedPermissionIds = {...savedIds};
        _initialPermissionIds = {...savedIds};
      });

      final currentRoles = ref.read(authProvider).roles;
      if (currentRoles.any(
        (code) => code.toUpperCase() == role.roleCode.toUpperCase(),
      )) {
        try {
          await ref.read(authProvider.notifier).refreshCurrentUser();
        } catch (_) {
          // Non-fatal: role permissions are already persisted.
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response.message.isNotEmpty
                ? response.message
                : 'Permissions updated successfully.',
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AppLoadingState(message: 'Loading roles and permissions...');
    }
    if (_error != null) {
      return AppErrorState(message: _error!, onRetry: _loadInitial);
    }

    final colors = context.appColors;
    return Column(
      children: [
        Material(
          color: colors.surface,
          child: TabBar(
            controller: _tabController,
            labelColor: colors.primary,
            unselectedLabelColor: colors.textSecondary,
            indicatorColor: colors.primary,
            tabs: const [
              Tab(text: 'Roles'),
              Tab(text: 'Permissions'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildRolesTab(), _buildPermissionsTab()],
          ),
        ),
      ],
    );
  }

  Widget _buildRolesTab() {
    if (_roles.isEmpty) {
      return const AppEmptyState(
        icon: Icons.admin_panel_settings_outlined,
        title: 'No roles available',
        message: 'No roles were returned from the server.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _roles.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final role = _roles[index];
          final isSelected = _selectedRole?.id == role.id;
          final colors = context.appColors;

          return AppCard(
            onTap: () {
              _loadPermissionsForRole(role);
              _tabController.animateTo(1);
            },
            color: isSelected ? colors.infoBackground : colors.surface,
            child: Row(
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  color: colors.primary,
                  size: 28,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        role.roleName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        role.roleCode,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.primary,
                        ),
                      ),
                      if (role.description != null &&
                          role.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          role.description!,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                role.isActive
                    ? const AppStatusBadge.active()
                    : const AppStatusBadge.inactive(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPermissionsTab() {
    final role = _selectedRole;
    if (role == null) {
      return const AppEmptyState(
        icon: Icons.lock_outline,
        title: 'Select a role',
        message: 'Choose a role from the Roles tab to manage permissions.',
      );
    }

    final query = _searchQuery.trim().toLowerCase();
    final filtered = _allPermissions.where((p) {
      if (query.isEmpty) return true;
      return p.permissionName.toLowerCase().contains(query) ||
          p.permissionCode.toLowerCase().contains(query) ||
          p.resource.toLowerCase().contains(query) ||
          p.action.toLowerCase().contains(query);
    }).toList();

    final grouped = <String, List<PermissionModel>>{};
    for (final perm in filtered) {
      grouped.putIfAbsent(perm.resource, () => []).add(perm);
    }
    final sortedResources = grouped.keys.toList()..sort();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: role.id,
                      decoration: const InputDecoration(
                        labelText: 'Managing Role',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      items: _roles
                          .map(
                            (r) => DropdownMenuItem(
                              value: r.id,
                              child: Text('${r.roleName} (${r.roleCode})'),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (roleId) {
                              final next = _roles
                                  .where((r) => r.id == roleId)
                                  .firstOrNull;
                              if (next != null) {
                                _loadPermissionsForRole(next);
                              }
                            },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppSearchField(
                controller: _searchController,
                hintText: 'Filter permissions by module or code...',
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
              const SizedBox(height: 6),
              Text(
                '${_assignedPermissionIds.length} assigned (all hidden filtered items are preserved on save)',
                style: TextStyle(
                  fontSize: 12,
                  color: context.appColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingRolePerms
              ? const AppLoadingState(message: 'Loading role permissions...')
              : sortedResources.isEmpty
              ? const AppEmptyState(
                  icon: Icons.filter_list_off,
                  title: 'No matching permissions',
                  message: 'Clear your search filter to view all permissions.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  itemCount: sortedResources.length,
                  itemBuilder: (context, index) {
                    final resource = sortedResources[index];
                    final perms = grouped[resource]!;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              resource.replaceAll('_', ' ').toUpperCase(),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: context.appColors.primary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...perms.map((perm) {
                              final checked = _assignedPermissionIds.contains(
                                perm.id,
                              );
                              return AppCheckbox(
                                value: checked,
                                label: perm.permissionName,
                                subtitle:
                                    '${perm.permissionCode} • ${perm.action}',
                                onChanged: _saving
                                    ? null
                                    : (next) {
                                        setState(() {
                                          if (next == true) {
                                            _assignedPermissionIds.add(perm.id);
                                          } else {
                                            _assignedPermissionIds.remove(
                                              perm.id,
                                            );
                                          }
                                        });
                                      },
                              );
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.appColors.surface,
              border: Border(top: BorderSide(color: context.appColors.border)),
            ),
            child: AppButton(
              text: 'SAVE PERMISSIONS',
              isLoading: _saving,
              onPressed: (_saving || _loadingRolePerms || !_hasChanges)
                  ? null
                  : _savePermissions,
            ),
          ),
        ),
      ],
    );
  }
}
