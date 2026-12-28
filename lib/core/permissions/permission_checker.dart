/// Centralized RBAC helper using exact backend-provided role and permission
/// codes. Never infers or grants permissions solely from a role code.
class PermissionChecker {
  final Set<String> _roles;
  final Set<String> _permissions;

  PermissionChecker({
    Iterable<String> roles = const [],
    Iterable<String> permissions = const [],
  }) : _roles = roles
           .map((role) => role.trim())
           .where((role) => role.isNotEmpty)
           .toSet(),
       _permissions = permissions
           .map((code) => code.trim())
           .where((code) => code.isNotEmpty)
           .toSet();

  const PermissionChecker.empty() : _roles = const {}, _permissions = const {};

  Set<String> get roles => Set.unmodifiable(_roles);
  Set<String> get permissions => Set.unmodifiable(_permissions);

  bool hasPermission(String permissionCode) {
    final normalized = permissionCode.trim();
    if (normalized.isEmpty) return false;
    return _permissions.contains(normalized);
  }

  bool hasAnyPermission(Iterable<String> permissionCodes) {
    for (final code in permissionCodes) {
      if (hasPermission(code)) return true;
    }
    return false;
  }

  bool hasAllPermissions(Iterable<String> permissionCodes) {
    final codes = permissionCodes
        .map((code) => code.trim())
        .where((code) => code.isNotEmpty)
        .toList();
    if (codes.isEmpty) return false;
    return codes.every(_permissions.contains);
  }

  bool hasRole(String roleCode) {
    final normalized = roleCode.trim().toUpperCase();
    if (normalized.isEmpty) return false;
    return _roles.any((r) => r.toUpperCase() == normalized);
  }

  bool hasAnyRole(Iterable<String> roleCodes) {
    for (final code in roleCodes) {
      if (hasRole(code)) return true;
    }
    return false;
  }

  /// Deterministic dashboard selection preference for multi-role accounts:
  /// TUTOR > TEACHER > STUDENT.
  ///
  /// Choosing a dashboard never grants additional permissions.
  String? get primaryDashboardRole {
    if (hasRole('TUTOR')) return 'TUTOR';
    if (hasRole('TEACHER')) return 'TEACHER';
    if (hasRole('STUDENT')) return 'STUDENT';
    return _roles.isEmpty ? null : _roles.first.toUpperCase();
  }
}
