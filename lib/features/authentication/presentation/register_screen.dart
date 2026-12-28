import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../locations/data/models/location_models.dart';
import '../../locations/providers/location_providers.dart';
import '../data/models/auth_models.dart';
import '../providers/auth_provider.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  List<StateOption> _states = const [];
  List<String> _districts = const [];
  String? _selectedState;
  String? _selectedDistrict;

  bool _loadingStates = false;
  bool _loadingDistricts = false;
  String? _statesError;
  String? _districtsError;

  int _districtRequestVersion = 0;
  CancelToken? _districtCancelToken;

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  String? _apiError;

  @override
  void initState() {
    super.initState();
    _loadStates();
  }

  @override
  void dispose() {
    _districtCancelToken?.cancel();
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadStates() async {
    setState(() {
      _loadingStates = true;
      _statesError = null;
    });

    try {
      final result = await ref.read(locationServiceProvider).getStates();
      if (!mounted) return;
      setState(() {
        _states = result;
        _loadingStates = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _statesError = e.message;
        _loadingStates = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statesError = 'Unable to load states. Please retry.';
        _loadingStates = false;
      });
    }
  }

  Future<void> _loadDistrictsForState(String stateName) async {
    _districtCancelToken?.cancel();
    final cancelToken = CancelToken();
    _districtCancelToken = cancelToken;
    final version = ++_districtRequestVersion;

    setState(() {
      _loadingDistricts = true;
      _districtsError = null;
      _districts = const [];
    });

    try {
      final response = await ref
          .read(locationServiceProvider)
          .getDistricts(stateName, cancelToken: cancelToken);
      if (!mounted || version != _districtRequestVersion) return;

      setState(() {
        _districts = response.districts;
        _loadingDistricts = false;
      });
    } on ApiException catch (e) {
      if (e.isCancelled || !mounted || version != _districtRequestVersion) {
        return;
      }
      setState(() {
        _districtsError = e.message;
        _loadingDistricts = false;
      });
    } catch (_) {
      if (!mounted || version != _districtRequestVersion) return;
      setState(() {
        _districtsError = 'Unable to load districts. Please retry.';
        _loadingDistricts = false;
      });
    }
  }

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) {
      return 'Please enter your full name';
    }
    if (name.length < 2) {
      return 'Name must contain at least 2 characters';
    }
    return null;
  }

  String? _validateMobile(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your mobile number';
    }
    if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(value.trim())) {
      return 'Enter a valid 10-digit mobile number';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return null; // Email is optional in StudentRegisterRequest.
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      return 'Enter a valid email address';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 8) {
      return 'Password must contain at least 8 characters';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != _passwordController.text) {
      return 'Passwords do not match';
    }
    return null;
  }

  Future<void> _handleRegister() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _apiError = null);

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final created = await ref
          .read(authRepositoryProvider)
          .registerStudent(
            StudentRegisterRequest(
              fullName: _nameController.text.trim(),
              mobileNumber: _mobileController.text.trim(),
              email: _emailController.text.trim().isEmpty
                  ? null
                  : _emailController.text.trim(),
              state: _selectedState!,
              district: _selectedDistrict!,
              password: _passwordController.text,
            ),
          );

      if (!mounted) return;
      final studentId = created.studentId;
      final message = studentId != null && studentId.isNotEmpty
          ? 'Your student account has been created.\n\n'
                'Student ID: $studentId\n\n'
                'Please sign in with your mobile number, email, or Student ID.'
          : 'Your student account has been created. Please sign in to continue.';

      await AppDialog.info(
        context,
        title: 'Registration Successful',
        message: message,
        buttonText: 'GO TO LOGIN',
      );
      if (mounted) {
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      final detailedMessage = e.fieldErrors.isNotEmpty
          ? '${e.message}\n${e.fieldErrors.values.join('\n')}'
          : e.message;
      setState(() => _apiError = detailedMessage);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _apiError = 'Unable to register right now. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _handleStateChange(String? value) {
    setState(() {
      _selectedState = value;
      _selectedDistrict = null;
      _districts = const [];
      _districtsError = null;
    });
    if (value != null && value.isNotEmpty) {
      _loadDistrictsForState(value);
    }
  }

  void _handleDistrictChange(String? value) {
    setState(() {
      _selectedDistrict = value;
    });
  }

  void _handleLogin() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.gradientStart, AppColors.white],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    const AppLogo(size: 120),
                    const SizedBox(height: 20),
                    const Text(
                      'Create account',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Join ${AppConstants.coachingName} today',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    _buildRegistrationCard(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegistrationCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            if (_apiError != null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  _apiError!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            _buildNameField(),
            const SizedBox(height: 12),
            _buildMobileField(),
            const SizedBox(height: 12),
            _buildEmailField(),
            const SizedBox(height: 12),
            _buildStateDropdown(),
            const SizedBox(height: 12),
            _buildDistrictDropdown(),
            const SizedBox(height: 12),
            _buildPasswordField(),
            const SizedBox(height: 12),
            _buildConfirmPasswordField(),
            const SizedBox(height: 16),
            AppButton(
              text: 'REGISTER',
              isLoading: _isSubmitting,
              onPressed: _isSubmitting ? null : _handleRegister,
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: _isSubmitting ? null : _handleLogin,
              child: const Text(
                'Already have an account? Log in',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNameField() {
    return AppTextField(
      controller: _nameController,
      hintText: 'Full name',
      keyboardType: TextInputType.name,
      enabled: !_isSubmitting,
      validator: _validateName,
      prefixIcon: const Icon(Icons.person, color: AppColors.primary),
    );
  }

  Widget _buildMobileField() {
    return AppTextField(
      controller: _mobileController,
      hintText: 'Mobile number',
      keyboardType: TextInputType.phone,
      enabled: !_isSubmitting,
      validator: _validateMobile,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(AppConstants.mobileNumberLength),
      ],
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 14, right: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.phone, color: AppColors.primary, size: 21),
            SizedBox(width: 10),
            Text('🇮🇳', style: TextStyle(fontSize: 17)),
            SizedBox(width: 8),
            Text(
              AppConstants.countryCode,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmailField() {
    return AppTextField(
      controller: _emailController,
      hintText: 'Email (optional)',
      keyboardType: TextInputType.emailAddress,
      enabled: !_isSubmitting,
      validator: _validateEmail,
      prefixIcon: const Icon(Icons.email, color: AppColors.primary),
    );
  }

  Widget _buildStateDropdown() {
    final stateNames = _states.map((s) => s.name).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDropdown(
          hintText: _loadingStates ? 'Loading states...' : 'State / UT',
          value: stateNames.contains(_selectedState) ? _selectedState : null,
          items: stateNames,
          icon: Icons.location_on,
          enabled: !_loadingStates && !_isSubmitting && stateNames.isNotEmpty,
          onChanged: _handleStateChange,
          validator: (value) {
            return value == null ? 'Please select your state' : null;
          },
        ),
        if (_statesError != null)
          _buildLocationRetryRow(_statesError!, _loadStates)
        else if (!_loadingStates && stateNames.isEmpty)
          _buildLocationRetryRow('No states available.', _loadStates),
      ],
    );
  }

  Widget _buildDistrictDropdown() {
    final enabled =
        _selectedState != null &&
        !_loadingDistricts &&
        !_isSubmitting &&
        _districts.isNotEmpty;

    final hint = _selectedState == null
        ? 'Select state first'
        : _loadingDistricts
        ? 'Loading districts...'
        : 'District';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDropdown(
          hintText: hint,
          value: _districts.contains(_selectedDistrict)
              ? _selectedDistrict
              : null,
          items: _districts,
          icon: Icons.location_on,
          enabled: enabled,
          onChanged: _handleDistrictChange,
          validator: (value) {
            return value == null ? 'Please select your district' : null;
          },
        ),
        if (_districtsError != null && _selectedState != null)
          _buildLocationRetryRow(
            _districtsError!,
            () => _loadDistrictsForState(_selectedState!),
          )
        else if (_selectedState != null &&
            !_loadingDistricts &&
            _districts.isEmpty)
          _buildLocationRetryRow(
            'No districts found for $_selectedState.',
            () => _loadDistrictsForState(_selectedState!),
          ),
      ],
    );
  }

  Widget _buildLocationRetryRow(String message, VoidCallback onRetry) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, left: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'Retry',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField() {
    return AppTextField(
      controller: _passwordController,
      hintText: 'Password',
      obscureText: _obscurePassword,
      enabled: !_isSubmitting,
      validator: _validatePassword,
      prefixIcon: const Icon(Icons.lock_outline, color: AppColors.primary),
      suffixIcon: IconButton(
        tooltip: _obscurePassword ? 'Show password' : 'Hide password',
        onPressed: () {
          setState(() {
            _obscurePassword = !_obscurePassword;
          });
        },
        icon: Icon(
          _obscurePassword ? Icons.visibility : Icons.visibility_off,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildConfirmPasswordField() {
    return AppTextField(
      controller: _confirmPasswordController,
      hintText: 'Confirm password',
      obscureText: _obscureConfirmPassword,
      enabled: !_isSubmitting,
      validator: _validateConfirmPassword,
      textInputAction: TextInputAction.done,
      prefixIcon: const Icon(Icons.lock_outline, color: AppColors.primary),
      suffixIcon: IconButton(
        tooltip: _obscureConfirmPassword
            ? 'Show confirm password'
            : 'Hide confirm password',
        onPressed: () {
          setState(() {
            _obscureConfirmPassword = !_obscureConfirmPassword;
          });
        },
        icon: Icon(
          _obscureConfirmPassword ? Icons.visibility : Icons.visibility_off,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
