import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_response.dart';
import '../models/role_permission_models.dart';

class RolePermissionService {
  final ApiClient _client;

  RolePermissionService(this._client);

  Future<List<RoleModel>> listRoles() async {
    final response = await _client.get<List<RoleModel>>(
      ApiEndpoints.adminRoles,
      fromData: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map((item) => RoleModel.fromJson(Map<String, dynamic>.from(item)))
            .toList();
      },
    );
    return response.data ?? const [];
  }

  Future<List<PermissionModel>> listPermissions({
    String? resource,
    bool? isActive,
  }) async {
    final response = await _client.get<List<PermissionModel>>(
      ApiEndpoints.adminPermissions,
      queryParameters: {'resource': resource, 'is_active': isActive},
      fromData: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (item) =>
                  PermissionModel.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      },
    );
    return response.data ?? const [];
  }

  Future<RolePermissionsData> getRolePermissions(String roleId) async {
    final response = await _client.get<RolePermissionsData>(
      ApiEndpoints.rolePermissions(roleId),
      fromData: (raw) =>
          RolePermissionsData.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return response.requireData();
  }

  /// Replaces the full permission set assigned to [roleId].
  Future<ApiResponse<RolePermissionsData>> replaceRolePermissions({
    required String roleId,
    required List<String> permissionIds,
  }) {
    return _client.put<RolePermissionsData>(
      ApiEndpoints.rolePermissions(roleId),
      data: {'permission_ids': permissionIds},
      fromData: (raw) =>
          RolePermissionsData.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }
}
