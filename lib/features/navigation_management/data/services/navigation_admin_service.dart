import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_response.dart';
import '../models/navigation_admin_models.dart';

class NavigationAdminService {
  final ApiClient _client;

  NavigationAdminService(this._client);

  Future<List<NavigationItemAdmin>> listItems({
    String? itemType,
    bool? isActive,
  }) async {
    final response = await _client.get<List<NavigationItemAdmin>>(
      ApiEndpoints.adminNavigation,
      queryParameters: {'item_type': itemType, 'is_active': isActive},
      fromData: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (item) =>
                  NavigationItemAdmin.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      },
    );
    return response.data ?? const [];
  }

  Future<NavigationItemAdmin> getItem(String navigationId) async {
    final response = await _client.get<NavigationItemAdmin>(
      ApiEndpoints.adminNavigationById(navigationId),
      fromData: (raw) =>
          NavigationItemAdmin.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return response.requireData();
  }

  Future<ApiResponse<NavigationItemAdmin>> createItem(
    NavigationItemCreatePayload payload,
  ) {
    return _client.post<NavigationItemAdmin>(
      ApiEndpoints.adminNavigation,
      data: payload.toJson(),
      fromData: (raw) =>
          NavigationItemAdmin.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<NavigationItemAdmin>> updateItem(
    String navigationId,
    NavigationItemUpdatePayload payload,
  ) {
    return _client.patch<NavigationItemAdmin>(
      ApiEndpoints.adminNavigationById(navigationId),
      data: payload.toJson(),
      fromData: (raw) =>
          NavigationItemAdmin.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<NavigationItemAdmin>> updateItemStatus({
    required String navigationId,
    required bool isActive,
  }) {
    return _client.patch<NavigationItemAdmin>(
      ApiEndpoints.adminNavigationStatus(navigationId),
      data: {'is_active': isActive},
      fromData: (raw) =>
          NavigationItemAdmin.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<RoleNavigationData> getRoleNavigation(String roleId) async {
    final response = await _client.get<RoleNavigationData>(
      ApiEndpoints.roleNavigation(roleId),
      fromData: (raw) =>
          RoleNavigationData.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return response.requireData();
  }

  Future<ApiResponse<RoleNavigationData>> updateRoleNavigation({
    required String roleId,
    required List<RoleNavigationEntryInput> items,
  }) {
    return _client.put<RoleNavigationData>(
      ApiEndpoints.roleNavigation(roleId),
      data: {'items': items.map((entry) => entry.toJson()).toList()},
      fromData: (raw) =>
          RoleNavigationData.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }
}
