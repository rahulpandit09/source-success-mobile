import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_response.dart';
import '../../../authentication/data/models/auth_models.dart';
import '../models/user_management_models.dart';

class UserManagementService {
  final ApiClient _client;

  UserManagementService(this._client);

  Future<UserListResult> listUsers({
    int page = 1,
    int pageSize = 20,
    String? search,
    String? role,
    bool? isActive,
    CancelToken? cancelToken,
  }) async {
    final response = await _client.get<UserListResult>(
      ApiEndpoints.users,
      cancelToken: cancelToken,
      queryParameters: {
        'page': page,
        'page_size': pageSize,
        'search': search,
        'role': role,
        'is_active': isActive,
      },
      fromData: (raw) =>
          UserListResult.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return response.requireData();
  }

  Future<UserProfile> getUser(String userId) async {
    final response = await _client.get<UserProfile>(
      ApiEndpoints.userById(userId),
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return response.requireData();
  }

  Future<ApiResponse<UserProfile>> createUser(UserCreatePayload payload) {
    return _client.post<UserProfile>(
      ApiEndpoints.users,
      data: payload.toJson(),
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<UserProfile>> updateUser(
    String userId,
    UserUpdatePayload payload,
  ) {
    return _client.put<UserProfile>(
      ApiEndpoints.userById(userId),
      data: payload.toJson(),
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<UserProfile>> updateUserStatus({
    required String userId,
    required bool isActive,
  }) {
    return _client.patch<UserProfile>(
      ApiEndpoints.userStatus(userId),
      data: {'is_active': isActive},
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<void>> deleteUser(String userId) {
    return _client.delete<void>(ApiEndpoints.userById(userId));
  }
}
