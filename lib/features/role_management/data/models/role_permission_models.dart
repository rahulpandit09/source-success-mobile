class RoleModel {
  final String id;
  final String roleCode;
  final String roleName;
  final String? description;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const RoleModel({
    required this.id,
    required this.roleCode,
    required this.roleName,
    this.description,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: (json['id'] ?? '').toString(),
      roleCode: (json['role_code'] ?? '').toString(),
      roleName: (json['role_name'] ?? '').toString(),
      description: json['description']?.toString(),
      isActive: json['is_active'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
    );
  }
}

class PermissionModel {
  final String id;
  final String permissionCode;
  final String permissionName;
  final String resource;
  final String action;
  final String? description;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  const PermissionModel({
    required this.id,
    required this.permissionCode,
    required this.permissionName,
    required this.resource,
    required this.action,
    this.description,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory PermissionModel.fromJson(Map<String, dynamic> json) {
    return PermissionModel(
      id: (json['id'] ?? '').toString(),
      permissionCode: (json['permission_code'] ?? '').toString(),
      permissionName: (json['permission_name'] ?? '').toString(),
      resource: (json['resource'] ?? '').toString(),
      action: (json['action'] ?? '').toString(),
      description: json['description']?.toString(),
      isActive: json['is_active'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
    );
  }
}

class RolePermissionsData {
  final RoleModel role;
  final List<PermissionModel> permissions;

  const RolePermissionsData({required this.role, required this.permissions});

  factory RolePermissionsData.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    final permissions = rawPerms is List
        ? rawPerms
              .whereType<Map>()
              .map(
                (entry) =>
                    PermissionModel.fromJson(Map<String, dynamic>.from(entry)),
              )
              .toList()
        : const <PermissionModel>[];
    return RolePermissionsData(
      role: RoleModel.fromJson(Map<String, dynamic>.from(json['role'] as Map)),
      permissions: List.unmodifiable(permissions),
    );
  }
}
