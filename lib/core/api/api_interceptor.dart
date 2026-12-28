import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_manager.dart';
import 'api_endpoints.dart';
import 'api_exception.dart';
import 'api_response.dart';

typedef SessionExpiredCallback = void Function(String reason);

/// Handles access-token injection, single-flight refresh token rotation,
/// safe idempotent retries, and definitive session expiration callbacks.
///
/// Uses a dedicated [refreshDio] instance without this interceptor so refresh
/// requests can never recurse.
class AuthInterceptor extends Interceptor {
  final Dio _retryDio;
  final Dio _refreshDio;
  final TokenManager _tokenManager;
  final AppConfig _config;
  final SessionExpiredCallback? onSessionExpired;

  Completer<bool>? _refreshCompleter;

  static const Set<String> _idempotentMethods = {'GET', 'HEAD', 'OPTIONS'};

  static const Set<String> _authPathsNoRefresh = {
    ApiEndpoints.login,
    ApiEndpoints.register,
    ApiEndpoints.refresh,
    ApiEndpoints.forgotPassword,
    ApiEndpoints.resetPassword,
    ApiEndpoints.logout,
  };

  AuthInterceptor({
    required this._retryDio,
    required this._refreshDio,
    required this._tokenManager,
    required this._config,
    this.onSessionExpired,
  });

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final skipAuth = options.extra['skipAuth'] == true;
    final token = _tokenManager.accessToken;

    if (!skipAuth &&
        token != null &&
        token.isNotEmpty &&
        _isTrustedRequest(options)) {
      options.headers['Authorization'] = 'Bearer $token';
    }

    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final response = err.response;
    final options = err.requestOptions;

    // Never refresh for non-401 (including 403 Forbidden), already-retried,
    // or explicitly excluded auth/public endpoints.
    final shouldRefresh =
        response?.statusCode == 401 &&
        options.extra['skipAuth'] != true &&
        options.extra['skipRefresh'] != true &&
        options.extra['retried'] != true &&
        !_isExcludedPath(options.path);

    if (!shouldRefresh) {
      handler.next(err);
      return;
    }

    final generationAtFailure = _tokenManager.sessionGeneration;
    final refreshResult = await _performSingleFlightRefresh(
      generationAtFailure,
    );

    if (refreshResult.networkError != null) {
      // Preserve session on transient network failure.
      handler.next(
        DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: refreshResult.networkError,
        ),
      );
      return;
    }

    if (!refreshResult.succeeded) {
      handler.next(err);
      return;
    }

    // Do not blindly replay non-idempotent write operations.
    final method = options.method.toUpperCase();
    final allowRetry =
        _idempotentMethods.contains(method) ||
        options.extra['allowRetryAfterRefresh'] == true;

    if (!allowRetry) {
      handler.next(
        DioException(
          requestOptions: options,
          response: response,
          type: DioExceptionType.badResponse,
          error: const ApiException(
            message: 'Your session was refreshed. Please retry submitting this action.',
            statusCode: 401,
          ),
        ),
      );
      return;
    }

    final newAccessToken = _tokenManager.accessToken;
    if (newAccessToken == null || newAccessToken.isEmpty) {
      handler.next(err);
      return;
    }

    try {
      final retryOptions = options.copyWith(
        headers: {
          ...options.headers,
          if (_isTrustedRequest(options))
            'Authorization': 'Bearer $newAccessToken',
        },
        extra: {...options.extra, 'retried': true},
      );
      final retryResponse = await _retryDio.fetch<dynamic>(retryOptions);
      handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  /// Exposes single-flight refresh for startup session restoration.
  Future<RefreshAttemptResult> refreshSession() {
    return _performSingleFlightRefresh(_tokenManager.sessionGeneration);
  }

  Future<RefreshAttemptResult> _performSingleFlightRefresh(
    int expectedGeneration,
  ) async {
    final existing = _refreshCompleter;
    if (existing != null) {
      final succeeded = await existing.future;
      return RefreshAttemptResult(
        succeeded:
            succeeded && expectedGeneration == _tokenManager.sessionGeneration,
      );
    }

    final completer = Completer<bool>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _tokenManager.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        await _expireIfSameGeneration(
          expectedGeneration,
          'Your session has expired. Please sign in again.',
        );
        completer.complete(false);
        return const RefreshAttemptResult(succeeded: false);
      }

      final deviceId = await _tokenManager.getOrCreateDeviceId();

      final response = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.refresh,
        data: {'refresh_token': refreshToken, 'device_id': deviceId},
        options: Options(extra: const {'skipAuth': true, 'skipRefresh': true}),
      );

      final body = response.data;
      if (body == null) {
        await _expireIfSameGeneration(
          expectedGeneration,
          'Your session has expired. Please sign in again.',
        );
        completer.complete(false);
        return const RefreshAttemptResult(succeeded: false);
      }

      final envelope = ApiResponse<Map<String, dynamic>>.fromJson(
        body,
        fromData: (raw) => Map<String, dynamic>.from(raw as Map),
      );
      final data = envelope.data;
      final newAccess = data?['access_token']?.toString();
      final newRefresh = data?['refresh_token']?.toString();

      if (!envelope.success ||
          newAccess == null ||
          newAccess.isEmpty ||
          newRefresh == null ||
          newRefresh.isEmpty) {
        await _expireIfSameGeneration(
          expectedGeneration,
          'Your session has expired. Please sign in again.',
        );
        completer.complete(false);
        return const RefreshAttemptResult(succeeded: false);
      }

      final applied = await _tokenManager.applyRefreshedTokens(
        expectedGeneration: expectedGeneration,
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      completer.complete(applied);
      return RefreshAttemptResult(succeeded: applied);
    } on DioException catch (dioError) {
      final apiError = ApiException.fromDioException(dioError);
      if (apiError.isRecoverableNetworkFailure) {
        // Keep persisted refresh token intact when offline or timed out.
        completer.complete(false);
        return RefreshAttemptResult(succeeded: false, networkError: apiError);
      }

      // Definitive rejection (401/403/400/422) from refresh endpoint.
      await _expireIfSameGeneration(
        expectedGeneration,
        apiError.isUnauthorized
            ? 'Your session has expired. Please sign in again.'
            : apiError.message,
      );
      completer.complete(false);
      return const RefreshAttemptResult(succeeded: false);
    } catch (_) {
      completer.complete(false);
      return const RefreshAttemptResult(
        succeeded: false,
        networkError: ApiException(
          message: 'Unable to refresh your session right now.',
          isNetworkError: true,
        ),
      );
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> _expireIfSameGeneration(
    int expectedGeneration,
    String reason,
  ) async {
    if (expectedGeneration == _tokenManager.sessionGeneration) {
      await _tokenManager.clearSession();
      onSessionExpired?.call(reason);
    }
  }

  bool _isExcludedPath(String path) {
    final normalized = path.split('?').first;
    return _authPathsNoRefresh.any(
      (excluded) => normalized == excluded || normalized.endsWith(excluded),
    );
  }

  bool _isTrustedRequest(RequestOptions options) {
    final url = options.uri.toString();
    return _config.isTrustedBackendUrl(url);
  }
}

class RefreshAttemptResult {
  final bool succeeded;
  final ApiException? networkError;

  const RefreshAttemptResult({required this.succeeded, this.networkError});
}
