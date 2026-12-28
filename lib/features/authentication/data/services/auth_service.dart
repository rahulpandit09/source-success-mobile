import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../../../../core/api/api_response.dart';
import '../models/auth_models.dart';

class AuthService {
  final ApiClient _client;

  AuthService(this._client);

  Future<ApiResponse<LoginResponse>> login(LoginRequest request) {
    return _client.post<LoginResponse>(
      ApiEndpoints.login,
      data: request.toJson(),
      skipAuth: true,
      skipRefresh: true,
      fromData: (raw) =>
          LoginResponse.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<UserProfile>> register(StudentRegisterRequest request) {
    return _client.post<UserProfile>(
      ApiEndpoints.register,
      data: request.toJson(),
      skipAuth: true,
      skipRefresh: true,
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<AuthMeResponse>> me() {
    return _client.get<AuthMeResponse>(
      ApiEndpoints.me,
      fromData: (raw) =>
          AuthMeResponse.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  Future<ApiResponse<void>> logout(String refreshToken) {
    return _client.post<void>(
      ApiEndpoints.logout,
      data: {'refresh_token': refreshToken},
      skipRefresh: true,
    );
  }

  Future<ApiResponse<Map<String, int>>> logoutAll() {
    return _client.post<Map<String, int>>(
      ApiEndpoints.logoutAll,
      fromData: (raw) {
        if (raw is Map) {
          return raw.map(
            (key, value) =>
                MapEntry(key.toString(), value is num ? value.toInt() : 0),
          );
        }
        return const <String, int>{};
      },
    );
  }

  Future<ApiResponse<void>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _client.post<void>(
      ApiEndpoints.changePassword,
      data: {'current_password': currentPassword, 'new_password': newPassword},
    );
  }

  Future<ApiResponse<void>> forgotPassword(String email) {
    return _client.post<void>(
      ApiEndpoints.forgotPassword,
      data: {'email': email.trim()},
      skipAuth: true,
      skipRefresh: true,
    );
  }

  Future<ApiResponse<void>> resetPassword({
    required String token,
    required String newPassword,
  }) {
    return _client.post<void>(
      ApiEndpoints.resetPassword,
      data: {'token': token.trim(), 'new_password': newPassword},
      skipAuth: true,
      skipRefresh: true,
    );
  }

  Future<ApiResponse<List<SessionInfo>>> getSessions() {
    return _client.get<List<SessionInfo>>(
      ApiEndpoints.sessions,
      fromData: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (item) => SessionInfo.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      },
    );
  }

  Future<ApiResponse<void>> revokeSession(String sessionId) {
    return _client.delete<void>(ApiEndpoints.sessionById(sessionId));
  }
}
