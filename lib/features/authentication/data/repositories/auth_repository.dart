import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_exception.dart';
import '../../../../core/api/api_interceptor.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/storage/token_manager.dart';
import '../models/auth_models.dart';
import '../services/auth_service.dart';

class LogoutOutcome {
  final bool serverRevoked;
  final String? warningMessage;

  const LogoutOutcome({required this.serverRevoked, this.warningMessage});
}

class AuthRepository {
  final AuthService _service;
  final ApiClient _apiClient;
  final TokenManager _tokenManager;
  final AppConfig _config;

  AuthRepository({
    required this._service,
    required this._apiClient,
    required this._tokenManager,
    required this._config,
  });

  Future<LoginResponse> login({
    required String identifier,
    required String password,
  }) async {
    final deviceId = await _tokenManager.getOrCreateDeviceId();
    final response = await _service.login(
      LoginRequest(
        usernameOrEmail: identifier,
        password: password,
        deviceId: deviceId,
        deviceName: _config.deviceName,
        platform: _config.platform,
      ),
    );
    final data = response.requireData();
    await _tokenManager.saveSessionTokens(
      accessToken: data.accessToken,
      refreshToken: data.refreshToken,
    );
    return data;
  }

  Future<UserProfile> registerStudent(StudentRegisterRequest request) async {
    final response = await _service.register(request);
    return response.requireData();
  }

  Future<bool> hasStoredSession() => _tokenManager.hasRefreshToken();

  Future<RefreshAttemptResult> refreshSession() => _apiClient.refreshSession();

  Future<AuthMeResponse> fetchMe() async {
    final response = await _service.me();
    return response.requireData();
  }

  Future<LogoutOutcome> logout() async {
    final refreshToken = await _tokenManager.getRefreshToken();
    bool serverRevoked = false;
    String? warningMessage;

    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await _service.logout(refreshToken);
        serverRevoked = true;
      } on ApiException catch (e) {
        warningMessage =
            'Signed out locally, but server revocation could not be confirmed: ${e.message}';
      } catch (_) {
        warningMessage =
            'Signed out locally, but server revocation could not be confirmed.';
      }
    } else {
      serverRevoked = true;
    }

    await _tokenManager.clearSession();
    return LogoutOutcome(
      serverRevoked: serverRevoked,
      warningMessage: warningMessage,
    );
  }

  Future<int> logoutAll() async {
    final response = await _service.logoutAll();
    await _tokenManager.clearSession();
    final revoked = response.data?['revoked_sessions'];
    return revoked ?? 0;
  }

  Future<String> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _service.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    return response.message;
  }

  Future<String> forgotPassword(String email) async {
    final response = await _service.forgotPassword(email);
    return response.message;
  }

  Future<String> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    final response = await _service.resetPassword(
      token: token,
      newPassword: newPassword,
    );
    return response.message;
  }

  Future<List<SessionInfo>> getSessions() async {
    final response = await _service.getSessions();
    return response.data ?? const [];
  }

  Future<void> revokeSession(String sessionId) async {
    await _service.revokeSession(sessionId);
  }
}
