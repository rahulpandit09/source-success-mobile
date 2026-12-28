import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../storage/token_manager.dart';
import 'api_exception.dart';
import 'api_interceptor.dart';
import 'api_response.dart';

class ApiClient {
  final AppConfig config;
  final TokenManager tokenManager;
  final Dio _dio;
  final Dio _refreshDio;
  late final AuthInterceptor _authInterceptor;

  ApiClient({
    required this.config,
    required this.tokenManager,
    SessionExpiredCallback? onSessionExpired,
    HttpClientAdapter? httpClientAdapter,
    HttpClientAdapter? refreshHttpClientAdapter,
  }) : _dio = Dio(_buildBaseOptions(config)),
       _refreshDio = Dio(_buildBaseOptions(config)) {
    config.validate();

    if (httpClientAdapter != null) {
      _dio.httpClientAdapter = httpClientAdapter;
    }
    if (refreshHttpClientAdapter != null) {
      _refreshDio.httpClientAdapter = refreshHttpClientAdapter;
    } else if (httpClientAdapter != null) {
      _refreshDio.httpClientAdapter = httpClientAdapter;
    }

    _authInterceptor = AuthInterceptor(
      retryDio: _dio,
      refreshDio: _refreshDio,
      tokenManager: tokenManager,
      config: config,
      onSessionExpired: onSessionExpired,
    );

    _dio.interceptors.add(_authInterceptor);
  }

  static BaseOptions _buildBaseOptions(AppConfig config) {
    return BaseOptions(
      baseUrl: config.apiBaseUrl,
      connectTimeout: config.connectTimeout,
      receiveTimeout: config.receiveTimeout,
      sendTimeout: config.sendTimeout,
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
      headers: const {'Accept': 'application/json'},
    );
  }

  Future<RefreshAttemptResult> refreshSession() =>
      _authInterceptor.refreshSession();

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    T Function(Object? raw)? fromData,
    bool skipAuth = false,
    bool skipRefresh = false,
    CancelToken? cancelToken,
  }) async {
    return _request<T>(
      () => _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(
          extra: {'skipAuth': skipAuth, 'skipRefresh': skipRefresh},
        ),
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? raw)? fromData,
    bool skipAuth = false,
    bool skipRefresh = false,
    CancelToken? cancelToken,
    String? contentType,
  }) async {
    return _request<T>(
      () => _dio.post<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(
          contentType: contentType,
          extra: {'skipAuth': skipAuth, 'skipRefresh': skipRefresh},
        ),
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? raw)? fromData,
    bool skipAuth = false,
    bool skipRefresh = false,
    CancelToken? cancelToken,
    String? contentType,
  }) async {
    return _request<T>(
      () => _dio.put<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(
          contentType: contentType,
          extra: {'skipAuth': skipAuth, 'skipRefresh': skipRefresh},
        ),
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? raw)? fromData,
    bool skipAuth = false,
    bool skipRefresh = false,
    CancelToken? cancelToken,
  }) async {
    return _request<T>(
      () => _dio.patch<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(
          extra: {'skipAuth': skipAuth, 'skipRefresh': skipRefresh},
        ),
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    T Function(Object? raw)? fromData,
    bool skipAuth = false,
    bool skipRefresh = false,
    CancelToken? cancelToken,
  }) async {
    return _request<T>(
      () => _dio.delete<Map<String, dynamic>>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(
          extra: {'skipAuth': skipAuth, 'skipRefresh': skipRefresh},
        ),
      ),
      fromData: fromData,
    );
  }

  Future<ApiResponse<T>> _request<T>(
    Future<Response<Map<String, dynamic>>> Function() execute, {
    T Function(Object? raw)? fromData,
  }) async {
    try {
      final response = await execute();
      final body = response.data;
      if (body == null) {
        throw const ApiException(message: 'Empty response from server.');
      }
      final parsed = ApiResponse<T>.fromJson(body, fromData: fromData);
      if (!parsed.success) {
        final fieldErrors = <String, String>{};
        for (final entry in parsed.errors ?? const <Map<String, String>>[]) {
          final field = entry['field'] ?? entry['loc'];
          final msg = entry['message'] ?? entry['msg'];
          if (field != null && field.isNotEmpty && msg != null) {
            fieldErrors[field] = msg;
          }
        }
        throw ApiException(
          message: parsed.message.isNotEmpty
              ? parsed.message
              : 'The request could not be completed.',
          statusCode: response.statusCode,
          fieldErrors: fieldErrors,
          errors: parsed.errors ?? const [],
        );
      }
      return parsed;
    } on ApiException {
      rethrow;
    } on DioException catch (error) {
      throw ApiException.fromDioException(error);
    } catch (_) {
      throw const ApiException(
        message: 'Unexpected error while processing the server response.',
      );
    }
  }

  Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, dynamic>{};
    query.forEach((key, value) {
      if (value != null) {
        if (value is String && value.trim().isEmpty) return;
        cleaned[key] = value;
      }
    });
    return cleaned.isEmpty ? null : cleaned;
  }
}
