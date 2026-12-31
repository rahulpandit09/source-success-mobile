import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_dialog.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../providers/auth_provider.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  final bool isMandatory;

  const ChangePasswordScreen({super.key, this.isMandatory = false});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isSubmitting = false;
  bool _showingExitDialog = false;
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final message = await ref
          .read(authRepositoryProvider)
          .changePassword(
            currentPassword: _currentController.text,
            newPassword: _newController.text,
          );
      if (!mounted) return;
      ref.read(authProvider.notifier).markPasswordChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message.isNotEmpty ? message : 'Password updated successfully.',
          ),
        ),
      );
      if (!widget.isMandatory && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.detailedMessage);
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _handleMandatoryBack(bool didPop) async {
    if (didPop || _showingExitDialog || !mounted) return;
    _showingExitDialog = true;
    try {
      final shouldExit = await AppDialog.confirm(
        context,
        title: 'Exit App',
        message: 'Are you sure you want to exit VidyaSetu?',
        confirmText: 'Exit',
        cancelText: 'Stay',
      );
      if (shouldExit && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _showingExitDialog = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final scaffold = Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isMandatory ? 'Update Password Required' : 'Change Password',
        ),
        automaticallyImplyLeading: !widget.isMandatory,
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        actions: [
          if (widget.isMandatory)
            TextButton(
              onPressed: _isSubmitting
                  ? null
                  : () => ref.read(authProvider.notifier).logout(),
              child: const Text('Logout'),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppCard(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.isMandatory) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.warningBackground,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: colors.warning,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'For your security, please set a new password before continuing to your dashboard.',
                                  style: TextStyle(
                                    color: colors.warning,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      if (_error != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.errorBackground,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: colors.error,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      AppTextField(
                        controller: _currentController,
                        hintText: 'Current password',
                        obscureText: _obscureCurrent,
                        enabled: !_isSubmitting,
                        prefixIcon: Icon(
                          Icons.lock_outline,
                          color: colors.primary,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureCurrent = !_obscureCurrent,
                          ),
                          icon: Icon(
                            _obscureCurrent
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: colors.primary,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Enter your current password';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _newController,
                        hintText: 'New password',
                        obscureText: _obscureNew,
                        enabled: !_isSubmitting,
                        prefixIcon: Icon(
                          Icons.lock_reset_outlined,
                          color: colors.primary,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _obscureNew = !_obscureNew),
                          icon: Icon(
                            _obscureNew
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: colors.primary,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.length < 8) {
                            return 'New password must be at least 8 characters';
                          }
                          if (value == _currentController.text) {
                            return 'New password must differ from current password';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _confirmController,
                        hintText: 'Confirm new password',
                        obscureText: _obscureConfirm,
                        enabled: !_isSubmitting,
                        textInputAction: TextInputAction.done,
                        prefixIcon: Icon(
                          Icons.lock_outline,
                          color: colors.primary,
                        ),
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility
                                : Icons.visibility_off,
                            color: colors.primary,
                          ),
                        ),
                        validator: (value) {
                          if (value != _newController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      AppButton(
                        text: 'UPDATE PASSWORD',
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

    if (!widget.isMandatory) {
      return scaffold;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        _handleMandatoryBack(didPop);
      },
      child: scaffold,
    );
  }
}
