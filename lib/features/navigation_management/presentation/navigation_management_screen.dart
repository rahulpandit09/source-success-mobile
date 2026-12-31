import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_loading_state.dart';
import '../../../shared/widgets/app_status_badge.dart';
import '../../authentication/providers/auth_provider.dart';
import '../../navigation/data/models/navigation_models.dart';
import '../../role_management/data/models/role_permission_models.dart';
import '../../role_management/providers/role_permission_providers.dart';
import '../data/models/navigation_admin_models.dart';
import '../providers/navigation_admin_providers.dart';
import 'navigation_item_form_screen.dart';

class NavigationManagementScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;

  const NavigationManagementScreen({super.key, this.initialTabIndex = 0});

  @override
  ConsumerState<NavigationManagementScreen> createState() =>
      _NavigationManagementScreenState();
}

class _NavigationManagementScreenState
    extends ConsumerState<NavigationManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  List<NavigationItemAdmin> _items = const [];
  List<RoleModel> _roles = const [];
  RoleModel? _selectedRole;
  Map<String, RoleNavigationEntryInput> _roleMappings = {};

  bool _loading = true;
  bool _loadingRoleMap = false;
  bool _savingMapping = false;
  String? _error;
  String _placementTab = 'DRAWER';

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(
          length: 2,
          vsync: this,
          initialIndex: widget.initialTabIndex.clamp(0, 1),
        )..addListener(() {
          if (mounted) setState(() {});
        });
    _loadInitial();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final navService = ref.read(navigationAdminServiceProvider);
      final roleService = ref.read(rolePermissionServiceProvider);
      final items = await navService.listItems();
      final roles = await roleService.listRoles();
      if (!mounted) return;
      final selected = _selectedRole != null
          ? roles.where((r) => r.id == _selectedRole!.id).firstOrNull ??
                roles.firstOrNull
          : roles.firstOrNull;
      setState(() {
        _items = items;
        _roles = roles;
        _selectedRole = selected;
        _loading = false;
      });
      if (selected != null) {
        await _loadRoleNavigation(selected);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadRoleNavigation(RoleModel role) async {
    setState(() {
      _selectedRole = role;
      _loadingRoleMap = true;
    });
    try {
      final data = await ref
          .read(navigationAdminServiceProvider)
          .getRoleNavigation(role.id);
      if (!mounted) return;
      final map = <String, RoleNavigationEntryInput>{};
      for (final mapping in data.items) {
        map[mapping.navigationItemId] = RoleNavigationEntryInput.fromMapping(
          mapping,
        );
      }
      for (final item in _items) {
        map.putIfAbsent(
          item.id,
          () => RoleNavigationEntryInput(navigationItemId: item.id),
        );
      }
      setState(() {
        _roleMappings = map;
        _loadingRoleMap = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingRoleMap = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _openForm([NavigationItemAdmin? existing]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            NavigationItemFormScreen(existingItem: existing, allItems: _items),
      ),
    );
    if (changed == true && mounted) {
      await _loadInitial();
    }
  }

  Future<void> _toggleItemStatus(NavigationItemAdmin item) async {
    final next = !item.isActive;
    final confirmed = await AppDialog.confirm(
      context,
      title: next ? 'Activate Item' : 'Deactivate Item',
      message:
          '${next ? 'Activate' : 'Deactivate'} navigation item "${item.name}"?',
      confirmText: next ? 'Activate' : 'Deactivate',
      isDestructive: !next,
    );
    if (!confirmed || !mounted) return;

    try {
      await ref
          .read(navigationAdminServiceProvider)
          .updateItemStatus(navigationId: item.id, isActive: next);
      await _loadInitial();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _saveRoleNavigation() async {
    final role = _selectedRole;
    if (role == null || _savingMapping) return;

    final entriesToSave = _roleMappings.values
        .where(
          (entry) =>
              entry.showInDrawer ||
              entry.showInBottomNav ||
              entry.showInMore ||
              entry.showInQuickActions,
        )
        .toList();

    final confirmed = await AppDialog.confirm(
      context,
      title: 'Save Role Navigation',
      message:
          'Replace navigation mapping for "${role.roleName}" with ${entriesToSave.length} active placement entries?\n\nNote: Navigation placement does not grant backend permissions.',
      confirmText: 'Save',
    );
    if (!confirmed || !mounted) return;

    setState(() => _savingMapping = true);
    try {
      final response = await ref
          .read(navigationAdminServiceProvider)
          .updateRoleNavigation(roleId: role.id, items: entriesToSave);
      if (!mounted) return;

      final currentRoles = ref.read(authProvider).roles;
      if (currentRoles.any(
        (code) => code.toUpperCase() == role.roleCode.toUpperCase(),
      )) {
        try {
          await ref.read(authProvider.notifier).refreshCurrentUser();
        } catch (_) {}
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response.message.isNotEmpty
                ? response.message
                : 'Role navigation updated.',
          ),
        ),
      );
      await _loadRoleNavigation(role);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.detailedMessage)));
    } finally {
      if (mounted) setState(() => _savingMapping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AppLoadingState(message: 'Loading navigation settings...');
    }
    if (_error != null) {
      return AppErrorState(message: _error!, onRetry: _loadInitial);
    }

    final colors = context.appColors;
    return Scaffold(
      backgroundColor: colors.scaffoldBackground,
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openForm(),
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              icon: const Icon(Icons.add),
              label: const Text('New Item'),
            )
          : null,
      body: Column(
        children: [
          Material(
            color: colors.surface,
            child: TabBar(
              controller: _tabController,
              labelColor: colors.primary,
              unselectedLabelColor: colors.textSecondary,
              indicatorColor: colors.primary,
              tabs: const [
                Tab(text: 'Items'),
                Tab(text: 'Role Mapping'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [_buildItemsTab(), _buildRoleMappingTab()],
            ),
          ),
        ],
      ),
    );
  }

  List<({NavigationItemAdmin item, bool isChild, String? parentName})>
  get _orderedMenuEntries {
    final byId = {for (final item in _items) item.id: item};
    final childrenByParent = <String, List<NavigationItemAdmin>>{};
    final topLevel = <NavigationItemAdmin>[];

    for (final item in _items) {
      final parentId = item.parentId;
      if (parentId != null && byId.containsKey(parentId)) {
        childrenByParent.putIfAbsent(parentId, () => []).add(item);
      } else {
        topLevel.add(item);
      }
    }

    int compareItems(NavigationItemAdmin a, NavigationItemAdmin b) {
      final orderCmp = a.sortOrder.compareTo(b.sortOrder);
      return orderCmp != 0 ? orderCmp : a.name.compareTo(b.name);
    }

    topLevel.sort(compareItems);
    for (final children in childrenByParent.values) {
      children.sort(compareItems);
    }

    final result =
        <({NavigationItemAdmin item, bool isChild, String? parentName})>[];
    final visited = <String>{};

    void appendWithChildren(
      NavigationItemAdmin node, {
      required bool isChild,
      String? parentName,
    }) {
      if (!visited.add(node.id)) return;
      result.add((item: node, isChild: isChild, parentName: parentName));
      final children = childrenByParent[node.id];
      if (children != null) {
        for (final child in children) {
          appendWithChildren(child, isChild: true, parentName: node.name);
        }
      }
    }

    for (final item in topLevel) {
      appendWithChildren(item, isChild: false);
    }
    for (final item in _items) {
      appendWithChildren(item, isChild: false);
    }
    return result;
  }

  Widget _buildItemsTab() {
    if (_items.isEmpty) {
      return const AppEmptyState(
        icon: Icons.menu_outlined,
        title: 'No navigation items',
        message: 'Create a group, page, or action item to get started.',
      );
    }

    final ordered = _orderedMenuEntries;
    final submenuCounts = <String, int>{};
    for (final node in ordered) {
      final pid = node.item.parentId;
      if (node.isChild && pid != null) {
        submenuCounts[pid] = (submenuCounts[pid] ?? 0) + 1;
      }
    }
    final colors = context.appColors;
    final menuCount = ordered
        .where((n) => n.item.itemType.toUpperCase() == 'GROUP')
        .length;
    final submenuCount = ordered.where((n) => n.isChild).length;
    final standaloneCount = ordered
        .where((n) => !n.isChild && n.item.itemType.toUpperCase() != 'GROUP')
        .length;

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 92),
        itemCount: ordered.length + 1,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                AppStatusBadge(
                  label: '$menuCount Menus (GROUP)',
                  tone: StatusBadgeTone.info,
                ),
                AppStatusBadge(
                  label: '$submenuCount Submenus',
                  tone: StatusBadgeTone.success,
                ),
                AppStatusBadge(
                  label: '$standaloneCount Standalone',
                  tone: StatusBadgeTone.neutral,
                ),
              ],
            );
          }

          final node = ordered[index - 1];
          final item = node.item;
          final parentName = node.parentName;
          final isGroup = item.itemType.toUpperCase() == 'GROUP';
          final childCount = submenuCounts[item.id] ?? 0;

          return Padding(
            padding: EdgeInsets.only(left: node.isChild ? 20 : 0),
            child: AppCard(
              onTap: () => _openForm(item),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  if (node.isChild) ...[
                    Icon(
                      Icons.subdirectory_arrow_right,
                      size: 18,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Icon(
                    NavigationIconRegistry.resolve(item.icon),
                    color: colors.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${item.code} • ${item.itemType}${item.route != null ? ' • ${item.route}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            item.isActive
                                ? const AppStatusBadge.active()
                                : const AppStatusBadge.inactive(),
                            AppStatusBadge(
                              label: 'Order ${item.sortOrder}',
                              tone: StatusBadgeTone.neutral,
                            ),
                            if (isGroup)
                              AppStatusBadge(
                                label: childCount == 1
                                    ? '1 submenu'
                                    : '$childCount submenus',
                                tone: StatusBadgeTone.info,
                              ),
                            if (parentName != null)
                              AppStatusBadge(
                                label: 'Submenu of $parentName',
                                tone: StatusBadgeTone.info,
                              ),
                            if (item.permissionCode != null)
                              AppStatusBadge(
                                label: item.permissionCode!,
                                tone: StatusBadgeTone.warning,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: item.isActive ? 'Deactivate' : 'Activate',
                    icon: Icon(
                      item.isActive
                          ? Icons.toggle_on
                          : Icons.toggle_off_outlined,
                      color: item.isActive
                          ? colors.success
                          : colors.textSecondary,
                      size: 30,
                    ),
                    onPressed: () => _toggleItemStatus(item),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRoleMappingTab() {
    final role = _selectedRole;
    final colors = context.appColors;
    if (role == null) {
      return const AppEmptyState(
        icon: Icons.admin_panel_settings_outlined,
        title: 'No roles found',
        message: 'Roles must exist on the backend before configuring menus.',
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ValueKey(role.id),
                initialValue: role.id,
                decoration: const InputDecoration(
                  labelText: 'Configure Navigation For Role',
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
                onChanged: _savingMapping
                    ? null
                    : (roleId) {
                        final next = _roles
                            .where((r) => r.id == roleId)
                            .firstOrNull;
                        if (next != null) _loadRoleNavigation(next);
                      },
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _placementChip('Drawer', 'DRAWER'),
                    const SizedBox(width: 6),
                    _placementChip('Bottom Nav', 'BOTTOM'),
                    const SizedBox(width: 6),
                    _placementChip('More (Drawer)', 'MORE'),
                    const SizedBox(width: 6),
                    _placementChip('Quick Actions', 'QUICK'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colors.infoBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _placementHelperText(role.roleName),
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.textPrimary,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loadingRoleMap
              ? const AppLoadingState(message: 'Loading role mapping...')
              : Builder(
                  builder: (context) {
                    final ordered = _orderedMenuEntries;
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                      itemCount: ordered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final node = ordered[index];
                        final item = node.item;
                        final isGroup = item.itemType.toUpperCase() == 'GROUP';
                        final groupOnlyBlocked =
                            isGroup &&
                            (_placementTab == 'BOTTOM' ||
                                _placementTab == 'QUICK');
                        final entry =
                            _roleMappings[item.id] ??
                            RoleNavigationEntryInput(navigationItemId: item.id);

                        final (enabled, order) = switch (_placementTab) {
                          'BOTTOM' => (
                            entry.showInBottomNav,
                            entry.bottomNavOrder,
                          ),
                          'MORE' => (entry.showInMore, entry.moreOrder),
                          'QUICK' => (
                            entry.showInQuickActions,
                            entry.quickActionOrder,
                          ),
                          _ => (entry.showInDrawer, entry.drawerOrder),
                        };

                        final subtitle = groupOnlyBlocked
                            ? 'Menu folder (assign under Drawer)'
                            : node.parentName != null
                            ? 'Submenu of ${node.parentName} • ${item.route ?? ''}'
                            : isGroup
                            ? 'Menu folder (expandable in Drawer)'
                            : '${item.itemType} • ${item.route ?? 'group'}';

                        return Padding(
                          padding: EdgeInsets.only(left: node.isChild ? 20 : 0),
                          child: AppCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                if (node.isChild) ...[
                                  Icon(
                                    Icons.subdirectory_arrow_right,
                                    size: 18,
                                    color: colors.textSecondary,
                                  ),
                                  const SizedBox(width: 2),
                                ],
                                Checkbox(
                                  value: groupOnlyBlocked ? false : enabled,
                                  activeColor: colors.primary,
                                  onChanged:
                                      (_savingMapping || groupOnlyBlocked)
                                      ? null
                                      : (val) => _togglePlacement(
                                          item: item,
                                          entry: entry,
                                          checked: val == true,
                                        ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        subtitle,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: colors.textSecondary,
                                        ),
                                      ),
                                      if (!item.isActive ||
                                          item.permissionCode != null) ...[
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            if (!item.isActive)
                                              const AppStatusBadge.inactive(
                                                label: 'Item Inactive',
                                              ),
                                            if (item.permissionCode != null)
                                              AppStatusBadge(
                                                label:
                                                    'Perm: ${item.permissionCode}',
                                                tone: StatusBadgeTone.warning,
                                              ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (enabled && !groupOnlyBlocked)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Move earlier',
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                          size: 20,
                                        ),
                                        onPressed: order <= 0
                                            ? null
                                            : () => _updateOrder(
                                                item.id,
                                                entry,
                                                order - 1,
                                              ),
                                      ),
                                      Text(
                                        '$order',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Move later',
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                          size: 20,
                                        ),
                                        onPressed: () => _updateOrder(
                                          item.id,
                                          entry,
                                          order + 1,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: BoxDecoration(
              color: colors.surface,
              border: Border(top: BorderSide(color: colors.border)),
            ),
            child: AppButton(
              text: 'SAVE MAPPING',
              isLoading: _savingMapping,
              onPressed: (_savingMapping || _loadingRoleMap)
                  ? null
                  : _saveRoleNavigation,
            ),
          ),
        ),
      ],
    );
  }

  String _placementHelperText(String roleName) {
    return switch (_placementTab) {
      'BOTTOM' =>
        'Bottom Nav: Shows up to 4 top-level pages at the bottom bar for $roleName. Items with a Perm badge also require that permission in Roles & Permissions.',
      'MORE' =>
        'More (Drawer): Additional items routed into the 3-line side Drawer for $roleName.',
      'QUICK' =>
        'Quick Actions: Shortcut cards shown on the $roleName Dashboard. Active items only appear if $roleName also has any required Perm in Roles & Permissions.',
      _ =>
        'Drawer: Shows in the 3-line side menu for $roleName. Checking a submenu automatically includes its parent menu.',
    };
  }

  void _togglePlacement({
    required NavigationItemAdmin item,
    required RoleNavigationEntryInput entry,
    required bool checked,
  }) {
    setState(() {
      final updated = switch (_placementTab) {
        'BOTTOM' => entry.copyWith(showInBottomNav: checked),
        'MORE' => entry.copyWith(showInMore: checked),
        'QUICK' => entry.copyWith(showInQuickActions: checked),
        _ => entry.copyWith(showInDrawer: checked),
      };
      final anyPlacementEnabled =
          updated.showInDrawer ||
          updated.showInBottomNav ||
          updated.showInMore ||
          updated.showInQuickActions;
      _roleMappings[item.id] = updated.copyWith(
        isActive: anyPlacementEnabled ? true : updated.isActive,
      );

      if (_placementTab == 'DRAWER') {
        if (checked && item.parentId != null) {
          // Ensure the parent menu group is enabled whenever a submenu is checked.
          final parentId = item.parentId!;
          final parentEntry =
              _roleMappings[parentId] ??
              RoleNavigationEntryInput(navigationItemId: parentId);
          _roleMappings[parentId] = parentEntry.copyWith(
            showInDrawer: true,
            isActive: true,
          );
        } else if (!checked && item.itemType.toUpperCase() == 'GROUP') {
          // Unchecking a menu group also unchecks its submenus in Drawer.
          for (final child in _items.where((c) => c.parentId == item.id)) {
            final childEntry =
                _roleMappings[child.id] ??
                RoleNavigationEntryInput(navigationItemId: child.id);
            _roleMappings[child.id] = childEntry.copyWith(showInDrawer: false);
          }
        }
      }
    });
  }

  void _updateOrder(
    String itemId,
    RoleNavigationEntryInput entry,
    int newOrder,
  ) {
    setState(() {
      _roleMappings[itemId] = switch (_placementTab) {
        'BOTTOM' => entry.copyWith(bottomNavOrder: newOrder),
        'MORE' => entry.copyWith(moreOrder: newOrder),
        'QUICK' => entry.copyWith(quickActionOrder: newOrder),
        _ => entry.copyWith(drawerOrder: newOrder),
      };
    });
  }

  Widget _placementChip(String label, String key) {
    return ChoiceChip(
      label: Text(label),
      selected: _placementTab == key,
      onSelected: (_) => setState(() => _placementTab = key),
    );
  }
}
