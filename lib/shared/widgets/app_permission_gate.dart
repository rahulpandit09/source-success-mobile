import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/authentication/providers/auth_provider.dart';

/// Shows [child] only when the authenticated user satisfies the required
/// backend permission codes (and optional role codes).
class AppPermissionGate extends ConsumerWidget {
  final String? permission;
  final List<String> anyOf;
  final List<String> allOf;
  final List<String> anyRole;
  final Widget child;
  final Widget fallback;

  const AppPermissionGate({
    super.key,
    this.permission,
    this.anyOf = const [],
    this.allOf = const [],
    this.anyRole = const [],
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checker = ref.watch(permissionCheckerProvider);

    var allowed = true;
    if (permission != null && permission!.trim().isNotEmpty) {
      allowed = allowed && checker.hasPermission(permission!);
    }
    if (anyOf.isNotEmpty) {
      allowed = allowed && checker.hasAnyPermission(anyOf);
    }
    if (allOf.isNotEmpty) {
      allowed = allowed && checker.hasAllPermissions(allOf);
    }
    if (anyRole.isNotEmpty) {
      allowed = allowed && checker.hasAnyRole(anyRole);
    }

    return allowed ? child : fallback;
  }
}
