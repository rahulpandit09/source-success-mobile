import 'package:material_ui/material_ui.dart';

import '../../shared/widgets/app_empty_state.dart';
import '../../shared/widgets/app_error_state.dart';
import '../permissions/permission_checker.dart';
import '../theme/app_colors.dart';
import 'route_registry.dart';

class AppRouter {
  AppRouter._();

  static String titleForRoute(String route) {
    return RouteRegistry.find(route)?.title ?? 'Unavailable';
  }

  /// Resolves [route] safely against [RouteRegistry] and [PermissionChecker].
  /// Returns an unavailable screen for unknown routes and an access-denied
  /// screen when the user lacks the required permission or role.
  static Widget buildScreen({
    required BuildContext context,
    required String route,
    required PermissionChecker checker,
    required ValueChanged<String> onNavigate,
  }) {
    final normalized = RouteRegistry.normalize(route);
    final def = RouteRegistry.find(normalized);

    if (def == null) {
      return UnavailableRouteScreen(
        route: normalized.isEmpty ? route : normalized,
        onBackToDashboard: () => onNavigate('/dashboard'),
      );
    }

    if (!RouteRegistry.canAccess(normalized, checker)) {
      return AccessDeniedScreen(
        routeTitle: def.title,
        onBackToDashboard: () => onNavigate('/dashboard'),
      );
    }

    return def.builder(context, checker, onNavigate);
  }
}

class AccessDeniedScreen extends StatelessWidget {
  final String routeTitle;
  final VoidCallback onBackToDashboard;

  const AccessDeniedScreen({
    super.key,
    required this.routeTitle,
    required this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    return AppErrorState(
      icon: Icons.lock_outline,
      title: 'Access Denied',
      message: 'You do not have permission to open "$routeTitle".',
      retryLabel: 'Go to Dashboard',
      onRetry: onBackToDashboard,
    );
  }
}

class UnavailableRouteScreen extends StatelessWidget {
  final String route;
  final VoidCallback onBackToDashboard;

  const UnavailableRouteScreen({
    super.key,
    required this.route,
    required this.onBackToDashboard,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AppEmptyState(
      icon: Icons.extension_off_outlined,
      title: 'Page Unavailable',
      message:
          'The requested route ($route) is not supported in this version of the app.',
      action: ElevatedButton.icon(
        onPressed: onBackToDashboard,
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
        ),
        icon: const Icon(Icons.home_outlined),
        label: const Text('Go to Dashboard'),
      ),
    );
  }
}
