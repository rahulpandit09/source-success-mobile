import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/routing/route_registry.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../navigation/data/models/navigation_models.dart';
import '../../role_management/data/models/role_permission_models.dart';
import '../../role_management/providers/role_permission_providers.dart';
import '../data/models/navigation_admin_models.dart';
import '../providers/navigation_admin_providers.dart';

class NavigationItemFormScreen extends ConsumerStatefulWidget {
  final NavigationItemAdmin? existingItem;
  final List<NavigationItemAdmin> allItems;

  const NavigationItemFormScreen({
    super.key,
    this.existingItem,
    required this.allItems,
  });

  bool get isEditing => existingItem != null;

  @override
  ConsumerState<NavigationItemFormScreen> createState() =>
      _NavigationItemFormScreenState();
}

class _NavigationItemFormScreenState
    extends ConsumerState<NavigationItemFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _sortOrderController;

  late String _itemType;
  String? _parentId;
  String? _route;
  late String _icon;
  String? _permissionId;
  bool _isActive = true;

  List<PermissionModel> _permissions = const [];
  bool _loadingPerms = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.existingItem;
    _codeController = TextEditingController(text: item?.code ?? '');
    _nameController = TextEditingController(text: item?.name ?? '');
    _sortOrderController = TextEditingController(
      text: (item?.sortOrder ?? 0).toString(),
    );
    _itemType = item?.itemType.toUpperCase() ?? 'PAGE';
    _parentId = item?.parentId;
    _route = item?.route;
    _icon = item?.icon.isNotEmpty == true ? item!.icon : 'grid';
    _permissionId = item?.permissionId;
    _isActive = item?.isActive ?? true;
    _loadPermissions();
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _sortOrderController.dispose();
    super.dispose();
  }

  Future<void> _loadPermissions() async {
    try {
      final perms = await ref
          .read(rolePermissionServiceProvider)
          .listPermissions();
      if (!mounted) return;
      setState(() {
        _permissions = perms;
        _loadingPerms = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingPerms = false);
    }
  }

  List<NavigationItemAdmin> get _eligibleParents {
    return widget.allItems.where((candidate) {
      if (candidate.itemType.toUpperCase() != 'GROUP') return false;
      if (widget.existingItem != null &&
          candidate.id == widget.existingItem!.id) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final sortOrder = int.tryParse(_sortOrderController.text.trim()) ?? 0;

    setState(() => _saving = true);
    final service = ref.read(navigationAdminServiceProvider);

    try {
      if (widget.isEditing) {
        final response = await service.updateItem(
          widget.existingItem!.id,
          NavigationItemUpdatePayload(
            parentId: _itemType == 'GROUP' ? null : _parentId,
            name: _nameController.text.trim(),
            itemType: _itemType,
            route: _itemType == 'GROUP' ? null : _route,
            icon: _icon,
            permissionId: _permissionId,
            sortOrder: sortOrder,
          ),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : 'Navigation item updated.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      } else {
        final response = await service.createItem(
          NavigationItemCreatePayload(
            parentId: _itemType == 'GROUP' ? null : _parentId,
            code: _codeController.text.trim(),
            name: _nameController.text.trim(),
            itemType: _itemType,
            route: _itemType == 'GROUP' ? null : _route,
            icon: _icon,
            permissionId: _permissionId,
            sortOrder: sortOrder,
            isActive: _isActive,
          ),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : 'Navigation item created.',
            ),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.detailedMessage);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final routes = RouteRegistry.allRegisteredPaths;
    final icons = NavigationIconRegistry.knownIconKeys;
    final parents = _eligibleParents;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Navigation Item' : 'New Navigation Item',
        ),
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.textPrimary,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: AppCard(
                padding: const EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _error!,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      if (!widget.isEditing) ...[
                        AppTextField(
                          controller: _codeController,
                          labelText: 'Code *',
                          hintText: 'e.g. NAV_COURSES',
                          enabled: !_saving,
                          validator: (v) {
                            if (v == null || v.trim().length < 2) {
                              return 'Enter at least 2 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                      ],
                      AppTextField(
                        controller: _nameController,
                        labelText: 'Display Name *',
                        hintText: 'e.g. Courses',
                        enabled: !_saving,
                        validator: (v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Enter at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AppDropdown(
                        hintText: 'Item Type',
                        value: _itemType,
                        items: const ['GROUP', 'PAGE', 'ACTION'],
                        icon: Icons.category_outlined,
                        enabled: !_saving,
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() {
                            _itemType = val;
                            if (_itemType == 'GROUP') {
                              _route = null;
                              _parentId = null;
                            }
                          });
                        },
                      ),
                      if (_itemType != 'GROUP') ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String?>(
                          initialValue: parents.any((p) => p.id == _parentId)
                              ? _parentId
                              : null,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Parent Group (optional)',
                            prefixIcon: Icon(
                              Icons.account_tree_outlined,
                              color: AppColors.primary,
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('None (top-level)'),
                            ),
                            ...parents.map(
                              (p) => DropdownMenuItem<String?>(
                                value: p.id,
                                child: Text('${p.name} (${p.code})'),
                              ),
                            ),
                          ],
                          onChanged: _saving
                              ? null
                              : (val) => setState(() => _parentId = val),
                        ),
                        const SizedBox(height: 12),
                        AppDropdown(
                          hintText: 'Route',
                          value: routes.contains(_route) ? _route : null,
                          items: routes,
                          icon: Icons.route_outlined,
                          enabled: !_saving,
                          onChanged: (val) => setState(() => _route = val),
                          validator: (val) => val == null || val.isEmpty
                              ? 'Select a supported route'
                              : null,
                        ),
                      ],
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: icons.contains(_icon)
                            ? _icon
                            : icons.first,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Icon'),
                        items: icons.map((key) {
                          return DropdownMenuItem(
                            value: key,
                            child: Row(
                              children: [
                                Icon(
                                  NavigationIconRegistry.resolve(key),
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 10),
                                Text(key),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: _saving
                            ? null
                            : (val) {
                                if (val != null) setState(() => _icon = val);
                              },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String?>(
                        initialValue:
                            _permissions.any((p) => p.id == _permissionId)
                            ? _permissionId
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: _loadingPerms
                              ? 'Loading permissions...'
                              : 'Required Permission (optional)',
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: AppColors.primary,
                          ),
                        ),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('None'),
                          ),
                          ..._permissions.map(
                            (p) => DropdownMenuItem<String?>(
                              value: p.id,
                              child: Text(
                                '${p.permissionCode} — ${p.permissionName}',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (_saving || _loadingPerms)
                            ? null
                            : (val) => setState(() => _permissionId = val),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _sortOrderController,
                        labelText: 'Sort Order',
                        hintText: '0',
                        keyboardType: TextInputType.number,
                        enabled: !_saving,
                        textInputAction: TextInputAction.done,
                        validator: (v) {
                          final parsed = int.tryParse(v?.trim() ?? '');
                          if (parsed == null || parsed < 0) {
                            return 'Enter a non-negative integer';
                          }
                          return null;
                        },
                      ),
                      if (!widget.isEditing) ...[
                        const SizedBox(height: 8),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _isActive,
                          onChanged: _saving
                              ? null
                              : (val) => setState(() => _isActive = val),
                          title: const Text('Active'),
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppButton(
                        text: widget.isEditing ? 'SAVE CHANGES' : 'CREATE ITEM',
                        isLoading: _saving,
                        onPressed: _saving ? null : _submit,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
