import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/authentication/presentation/change_password_screen.dart';
import 'features/authentication/presentation/login_screen.dart';
import 'features/authentication/presentation/splash_screen.dart';
import 'features/authentication/providers/auth_provider.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return switch (authState.status) {
      AuthStatus.initializing => const SplashScreen(),
      AuthStatus.failure when authState.hasRecoverableRestoreError =>
        const SplashScreen(),
      AuthStatus.authenticated when authState.mustChangePassword =>
        const ChangePasswordScreen(isMandatory: true),
      AuthStatus.authenticated => const DashboardScreen(),
      AuthStatus.unauthenticated ||
      AuthStatus.authenticating ||
      AuthStatus.sessionExpired ||
      AuthStatus.failure => const LoginScreen(),
    };
  }
}
