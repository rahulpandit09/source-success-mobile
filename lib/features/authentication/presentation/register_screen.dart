import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/constants/location_data.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_dropdown.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/app_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  String? _selectedState;
  String? _selectedDistrict;

  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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
      return 'Please enter your email';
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

  void _handleRegister() {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Validation successful. Registration API is not connected yet.',
        ),
      ),
    );
  }

  void _handleStateChange(String? value) {
    setState(() {
      _selectedState = value;
      _selectedDistrict = null;
    });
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

            const SizedBox(height: 16),

            AppButton(text: 'REGISTER', onPressed: _handleRegister),

            const SizedBox(height: 12),

            TextButton(
              onPressed: _handleLogin,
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
      validator: _validateName,
      prefixIcon: const Icon(Icons.person, color: AppColors.primary),
    );
  }

  Widget _buildMobileField() {
    return AppTextField(
      controller: _mobileController,
      hintText: 'Mobile number',
      keyboardType: TextInputType.phone,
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
      hintText: 'Email',
      keyboardType: TextInputType.emailAddress,
      validator: _validateEmail,
      prefixIcon: const Icon(Icons.email, color: AppColors.primary),
    );
  }

  Widget _buildStateDropdown() {
    return AppDropdown(
      hintText: 'State / UT',
      value: _selectedState,
      items: LocationData.states,
      icon: Icons.location_on,
      onChanged: _handleStateChange,
      validator: (value) {
        return value == null ? 'Please select your state' : null;
      },
    );
  }

  Widget _buildDistrictDropdown() {
    return AppDropdown(
      hintText: 'District',
      value: _selectedDistrict,
      items: LocationData.districtsFor(_selectedState),
      icon: Icons.location_on,
      enabled: _selectedState != null,
      onChanged: _handleDistrictChange,
      validator: (value) {
        return value == null ? 'Please select your district' : null;
      },
    );
  }

  Widget _buildPasswordField() {
    return AppTextField(
      controller: _passwordController,
      hintText: 'Password',
      obscureText: _obscurePassword,
      validator: _validatePassword,
      textInputAction: TextInputAction.done,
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
}
