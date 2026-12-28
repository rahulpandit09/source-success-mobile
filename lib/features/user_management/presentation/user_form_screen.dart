import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../authentication/data/models/auth_models.dart';
import '../../locations/data/models/location_models.dart';
import '../../locations/providers/location_providers.dart';
import '../../role_management/data/models/role_permission_models.dart';
import '../../role_management/providers/role_permission_providers.dart';
import '../data/models/user_management_models.dart';
import '../providers/user_management_providers.dart';

class UserFormScreen extends ConsumerStatefulWidget {
  final UserProfile? existingUser;

  const UserFormScreen({super.key, this.existingUser});

  bool get isEditing => existingUser != null;

  @override
  ConsumerState<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends ConsumerState<UserFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _mobileController;
  late final TextEditingController _emailController;
  late final TextEditingController _usernameController;
  final _passwordController = TextEditingController();
  bool _useTemporaryPassword = true;
  bool _obscurePassword = true;

  List<RoleModel> _roles = const [];
  String? _selectedRoleCode;
  bool _loadingRoles = false;

  List<StateOption> _states = const [];
  List<String> _districts = const [];
  String? _selectedState;
  String? _selectedDistrict;
  bool _loadingStates = false;
  bool _loadingDistricts = false;
  CancelToken? _districtCancel;
  int _districtReqId = 0;

  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = widget.existingUser;
    _nameController = TextEditingController(text: user?.fullName ?? '');
    _mobileController = TextEditingController(text: user?.mobileNumber ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _usernameController = TextEditingController(text: user?.username ?? '');
    _selectedState = user?.state;
    _selectedDistrict = user?.district;

    if (!widget.isEditing) {
      _loadRoles();
    }
    _loadStates();
    if (_selectedState != null && _selectedState!.isNotEmpty) {
      _loadDistricts(_selectedState!, keepExisting: true);
    }
  }

  @override
  void dispose() {
    _districtCancel?.cancel();
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    setState(() => _loadingRoles = true);
    try {
      final fetched = await ref.read(rolePermissionServiceProvider).listRoles();
      if (!mounted) return;
      final activeRoles = fetched.where((r) => r.isActive).toList();
      setState(() {
        _roles = activeRoles;
        _selectedRoleCode ??= activeRoles
            .where((r) => r.roleCode.toUpperCase() == AppConstants.roleTeacher)
            .map((r) => r.roleCode)
            .firstOrNull;
        _selectedRoleCode ??= activeRoles.firstOrNull?.roleCode;
        _loadingRoles = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loadingRoles = false;
      });
    }
  }

  Future<void> _loadStates() async {
    setState(() => _loadingStates = true);
    try {
      final states = await ref.read(locationServiceProvider).getStates();
      if (!mounted) return;
      setState(() {
        _states = states;
        _loadingStates = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingStates = false);
    }
  }

  Future<void> _loadDistricts(
    String stateName, {
    bool keepExisting = false,
  }) async {
    _districtCancel?.cancel();
    final cancelToken = CancelToken();
    _districtCancel = cancelToken;
    final reqId = ++_districtReqId;

    setState(() {
      _loadingDistricts = true;
      if (!keepExisting) {
        _selectedDistrict = null;
        _districts = const [];
      }
    });

    try {
      final data = await ref
          .read(locationServiceProvider)
          .getDistricts(stateName, cancelToken: cancelToken);
      if (!mounted || reqId != _districtReqId) return;
      setState(() {
        _districts = data.districts;
        if (!data.districts.contains(_selectedDistrict)) {
          _selectedDistrict = null;
        }
        _loadingDistricts = false;
      });
    } catch (_) {
      if (!mounted || reqId != _districtReqId) return;
      setState(() => _loadingDistricts = false);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    final service = ref.read(userManagementServiceProvider);

    try {
      if (widget.isEditing) {
        final response = await service.updateUser(
          widget.existingUser!.id,
          UserUpdatePayload(
            fullName: _nameController.text.trim(),
            mobileNumber: _mobileController.text.trim(),
            email: _emailController.text.trim(),
            username: _usernameController.text.trim(),
            state: _selectedState,
            district: _selectedDistrict,
          ),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : 'User updated successfully.',
            ),
          ),
        );
        Navigator.of(context).pop(response.data ?? true);
      } else {
        final pwd = _passwordController.text;
        final response = await service.createUser(
          UserCreatePayload(
            accountType: _selectedRoleCode!,
            fullName: _nameController.text.trim(),
            mobileNumber: _mobileController.text.trim(),
            email: _emailController.text.trim(),
            username: _usernameController.text.trim(),
            password: !_useTemporaryPassword && pwd.isNotEmpty ? pwd : null,
            temporaryPassword: _useTemporaryPassword && pwd.isNotEmpty
                ? pwd
                : null,
            state: _selectedState,
            district: _selectedDistrict,
          ),
        );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              response.message.isNotEmpty
                  ? response.message
                  : 'User created successfully.',
            ),
          ),
        );
        Navigator.of(context).pop(response.data ?? true);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.fieldErrors.isNotEmpty
            ? '${e.message}\n${e.fieldErrors.values.join('\n')}'
            : e.message;
      });
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final roleCodes = _roles.map((r) => r.roleCode).toList();
    final stateNames = _states.map((s) => s.name).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'Edit User' : 'Add User'),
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
                        AppDropdown(
                          hintText: _loadingRoles
                              ? 'Loading roles...'
                              : 'Account type',
                          value: roleCodes.contains(_selectedRoleCode)
                              ? _selectedRoleCode
                              : null,
                          items: roleCodes,
                          icon: Icons.badge_outlined,
                          enabled: !_loadingRoles && !_isSubmitting,
                          onChanged: (val) =>
                              setState(() => _selectedRoleCode = val),
                          validator: (val) =>
                              val == null ? 'Select an account type' : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      AppTextField(
                        controller: _nameController,
                        labelText: 'Full Name *',
                        hintText: 'Enter full name',
                        enabled: !_isSubmitting,
                        prefixIcon: const Icon(
                          Icons.person_outline,
                          color: AppColors.primary,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Enter at least 2 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _mobileController,
                        labelText: 'Mobile Number *',
                        hintText: '10-digit mobile number',
                        keyboardType: TextInputType.phone,
                        enabled: !_isSubmitting,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(15),
                        ],
                        prefixIcon: const Icon(
                          Icons.phone_outlined,
                          color: AppColors.primary,
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 10) {
                            return 'Enter a valid mobile number (min 10 digits)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _emailController,
                        labelText: 'Email',
                        hintText: 'Email address (optional)',
                        keyboardType: TextInputType.emailAddress,
                        enabled: !_isSubmitting,
                        prefixIcon: const Icon(
                          Icons.email_outlined,
                          color: AppColors.primary,
                        ),
                        validator: (v) {
                          final text = v?.trim() ?? '';
                          if (text.isEmpty) return null;
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(text)) {
                            return 'Enter a valid email address';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        controller: _usernameController,
                        labelText: 'Username',
                        hintText: 'Username (optional)',
                        enabled: !_isSubmitting,
                        prefixIcon: const Icon(
                          Icons.alternate_email,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppDropdown(
                        hintText: _loadingStates
                            ? 'Loading states...'
                            : 'State / UT (optional)',
                        value: stateNames.contains(_selectedState)
                            ? _selectedState
                            : null,
                        items: stateNames,
                        icon: Icons.location_on_outlined,
                        enabled: !_loadingStates && !_isSubmitting,
                        onChanged: (val) {
                          setState(() {
                            _selectedState = val;
                            _selectedDistrict = null;
                          });
                          if (val != null) {
                            _loadDistricts(val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      AppDropdown(
                        hintText: _loadingDistricts
                            ? 'Loading districts...'
                            : 'District (optional)',
                        value: _districts.contains(_selectedDistrict)
                            ? _selectedDistrict
                            : null,
                        items: _districts,
                        icon: Icons.map_outlined,
                        enabled:
                            _selectedState != null &&
                            !_loadingDistricts &&
                            !_isSubmitting &&
                            _districts.isNotEmpty,
                        onChanged: (val) =>
                            setState(() => _selectedDistrict = val),
                      ),
                      if (!widget.isEditing) ...[
                        const SizedBox(height: 14),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          value: _useTemporaryPassword,
                          onChanged: _isSubmitting
                              ? null
                              : (val) =>
                                    setState(() => _useTemporaryPassword = val),
                          title: const Text(
                            'Temporary password',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: const Text(
                            'Prompts user to change password on first sign in.',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 8),
                        AppTextField(
                          controller: _passwordController,
                          labelText: _useTemporaryPassword
                              ? 'Temporary Password'
                              : 'Password',
                          hintText: 'Minimum 8 characters',
                          obscureText: _obscurePassword,
                          enabled: !_isSubmitting,
                          textInputAction: TextInputAction.done,
                          prefixIcon: const Icon(
                            Icons.lock_outline,
                            color: AppColors.primary,
                          ),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                              color: AppColors.primary,
                            ),
                          ),
                          validator: (v) {
                            final text = v ?? '';
                            if (text.isEmpty) {
                              return 'Enter a password for the new account';
                            }
                            if (text.length < 8) {
                              return 'Password must be at least 8 characters';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 20),
                      AppButton(
                        text: widget.isEditing ? 'SAVE CHANGES' : 'CREATE USER',
                        isLoading: _isSubmitting,
                        onPressed: _isSubmitting ? null : _submit,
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
