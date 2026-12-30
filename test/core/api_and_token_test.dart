import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/api/api_exception.dart';
import 'package:my_first_app/core/api/api_response.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/storage/secure_storage.dart';
import 'package:my_first_app/core/storage/token_manager.dart';

import '../helpers/mock_http_adapter.dart';

void main() {
  group('AppConfig', () {
    test('rejects cleartext HTTP when allowInsecureHttp is false', () {
      const config = AppConfig(
        apiBaseUrl: 'http://example.com/api/v1',
        allowInsecureHttp: false,
      );
      expect(config.validate, throwsStateError);
    });

    test('resolves relative media URLs and identifies trusted origins', () {
      const config = AppConfig(
        apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
        allowInsecureHttp: true,
      );
      expect(config.backendOrigin, 'http://10.0.2.2:8000');
      expect(
        config.resolveMediaUrl('/api/v1/profile/images/a.png'),
        'http://10.0.2.2:8000/api/v1/profile/images/a.png',
      );
      expect(
        config.resolveMediaUrl('https://cdn.example.com/a.png'),
        'https://cdn.example.com/a.png',
      );
      expect(
        config.isTrustedBackendUrl(
          'http://10.0.2.2:8000/api/v1/profile/images/a.png',
        ),
        isTrue,
      );
      expect(
        config.isTrustedBackendUrl('https://untrusted.example.com/a.png'),
        isFalse,
      );
    });
  });

  group('ApiResponse and ApiException', () {
    test('parses nullable data and errors in envelope', () {
      final parsed = ApiResponse<Map<String, dynamic>>.fromJson({
        'success': true,
        'message': 'Done',
        'data': null,
        'errors': null,
      });
      expect(parsed.success, isTrue);
      expect(parsed.message, 'Done');
      expect(parsed.data, isNull);
      expect(parsed.errors, isNull);
      expect(parsed.requireData, throwsStateError);
    });

    test('parses FastAPI 422 validation detail and 429 retry-after', () {
      final err422 = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/test'),
            statusCode: 422,
            data: {
              'detail': [
                {
                  'loc': ['body', 'email'],
                  'msg': 'value is not a valid email address',
                  'type': 'value_error',
                },
              ],
            },
          ),
        ),
      );
      expect(err422.isValidationError, isTrue);
      expect(err422.fieldError('email'), 'value is not a valid email address');

      final headers = Headers()..set('retry-after', '30');
      final err429 = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/test'),
            statusCode: 429,
            headers: headers,
            data: const {},
          ),
        ),
      );
      expect(err429.isRateLimited, isTrue);
      expect(err429.retryAfterSeconds, 30);
      expect(err429.message, contains('30 seconds'));

      final envelope422 = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/users'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/users'),
            statusCode: 422,
            data: {
              'success': false,
              'message': 'Validation error',
              'data': null,
              'errors': [
                {
                  'field': 'body.username',
                  'detail': 'Username may only contain letters and numbers',
                },
              ],
            },
          ),
        ),
      );
      expect(
        envelope422.fieldError('username'),
        'Username may only contain letters and numbers',
      );
      expect(
        envelope422.detailedMessage,
        contains('Username: Username may only contain letters and numbers'),
      );
    });

    test('handles 403, 404, 409, 500, timeout and cancel cleanly', () {
      for (final code in [403, 404, 409, 500]) {
        final ex = ApiException.fromDioException(
          DioException(
            requestOptions: RequestOptions(path: '/x'),
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: RequestOptions(path: '/x'),
              statusCode: code,
              data: const {},
            ),
          ),
        );
        expect(ex.statusCode, code);
        expect(ex.message, isNotEmpty);
      }

      final timeout = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(timeout.isRecoverableNetworkFailure, isTrue);

      final cancelled = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.cancel,
        ),
      );
      expect(cancelled.isCancelled, isTrue);
    });
  });

  group('TokenManager', () {
    test('persists device UUID across logout and clears auth tokens', () async {
      final storage = InMemorySecureStorage();
      final manager = TokenManager(storage: storage);

      final firstDeviceId = await manager.getOrCreateDeviceId();
      final secondDeviceId = await manager.getOrCreateDeviceId();
      expect(secondDeviceId, firstDeviceId);

      await manager.saveSessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-token-value-111111',
      );
      expect(manager.accessToken, 'access-1');
      expect(await manager.getRefreshToken(), 'refresh-token-value-111111');
      // Access token must NOT be persisted in secure storage.
      expect(storage.dump.values.contains('access-1'), isFalse);

      await manager.clearSession();
      expect(manager.accessToken, isNull);
      expect(await manager.getRefreshToken(), isNull);
      expect(await storage.read(StorageKeys.deviceId), firstDeviceId);
    });

    test('rejects stale refresh tokens when generation changed', () async {
      final storage = InMemorySecureStorage();
      final manager = TokenManager(storage: storage);

      await manager.saveSessionTokens(
        accessToken: 'access-1',
        refreshToken: 'refresh-token-value-111111',
      );
      final oldGen = manager.sessionGeneration;
      await manager.clearSession();

      final applied = await manager.applyRefreshedTokens(
        expectedGeneration: oldGen,
        accessToken: 'stale-access',
        refreshToken: 'stale-refresh-value-222222',
      );
      expect(applied, isFalse);
      expect(manager.accessToken, isNull);
      expect(await manager.getRefreshToken(), isNull);
    });
  });

  group('AuthInterceptor single-flight refresh', () {
    const config = AppConfig(
      apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
      allowInsecureHttp: true,
    );

    test(
      'concurrent 401 GET requests share one refresh and retry once',
      () async {
        final storage = InMemorySecureStorage();
        final tokenManager = TokenManager(storage: storage);
        await tokenManager.getOrCreateDeviceId();
        await tokenManager.saveSessionTokens(
          accessToken: 'expired-access',
          refreshToken: 'initial-refresh-token-123456',
        );

        var refreshCount = 0;
        final refreshAdapter = MockHttpClientAdapter((options) async {
          refreshCount++;
          await Future<void>.delayed(const Duration(milliseconds: 25));
          return MockHttpClientAdapter.envelope(
            data: {
              'access_token': 'fresh-access',
              'refresh_token': 'rotated-refresh-token-789012',
              'token_type': 'Bearer',
              'expires_in': 900,
            },
          );
        });

        final adapter = MockHttpClientAdapter((options) async {
          final auth = options.headers['Authorization'];
          if (auth == 'Bearer fresh-access') {
            return MockHttpClientAdapter.envelope(data: {'ok': true});
          }
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Token expired',
            statusCode: 401,
          );
        });

        final client = ApiClient(
          config: config,
          tokenManager: tokenManager,
          httpClientAdapter: adapter,
          refreshHttpClientAdapter: refreshAdapter,
        );

        final results = await Future.wait([
          client.get<Map<String, dynamic>>(ApiEndpoints.me),
          client.get<Map<String, dynamic>>(ApiEndpoints.sessions),
        ]);

        expect(results.every((r) => r.success), isTrue);
        expect(refreshCount, 1);
        expect(tokenManager.accessToken, 'fresh-access');
        expect(
          await tokenManager.getRefreshToken(),
          'rotated-refresh-token-789012',
        );
      },
    );

    test('does not refresh on 403 Forbidden', () async {
      final storage = InMemorySecureStorage();
      final tokenManager = TokenManager(storage: storage);
      await tokenManager.saveSessionTokens(
        accessToken: 'valid-access',
        refreshToken: 'refresh-token-123456789',
      );

      var refreshCount = 0;
      final client = ApiClient(
        config: config,
        tokenManager: tokenManager,
        refreshHttpClientAdapter: MockHttpClientAdapter((options) async {
          refreshCount++;
          return MockHttpClientAdapter.envelope(data: const {});
        }),
        httpClientAdapter: MockHttpClientAdapter((options) async {
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Forbidden',
            statusCode: 403,
          );
        }),
      );

      await expectLater(
        client.get<void>(ApiEndpoints.users),
        throwsA(isA<ApiException>().having((e) => e.isForbidden, '403', true)),
      );
      expect(refreshCount, 0);
    });

    test('does not blindly replay non-idempotent POST after refresh', () async {
      final storage = InMemorySecureStorage();
      final tokenManager = TokenManager(storage: storage);
      await tokenManager.getOrCreateDeviceId();
      await tokenManager.saveSessionTokens(
        accessToken: 'expired-access',
        refreshToken: 'refresh-token-123456789',
      );

      var postAttempts = 0;
      final client = ApiClient(
        config: config,
        tokenManager: tokenManager,
        refreshHttpClientAdapter: MockHttpClientAdapter((options) async {
          return MockHttpClientAdapter.envelope(
            data: {
              'access_token': 'fresh-access',
              'refresh_token': 'rotated-refresh-token-987654',
              'token_type': 'Bearer',
              'expires_in': 900,
            },
          );
        }),
        httpClientAdapter: MockHttpClientAdapter((options) async {
          postAttempts++;
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Unauthorized',
            statusCode: 401,
          );
        }),
      );

      await expectLater(
        client.post<void>(ApiEndpoints.users, data: {'full_name': 'A'}),
        throwsA(isA<ApiException>()),
      );
      expect(postAttempts, 1);
      expect(tokenManager.accessToken, 'fresh-access');
    });

    test('clears session on definitive refresh 401 rejection', () async {
      final storage = InMemorySecureStorage();
      final tokenManager = TokenManager(storage: storage);
      await tokenManager.getOrCreateDeviceId();
      await tokenManager.saveSessionTokens(
        accessToken: 'expired-access',
        refreshToken: 'revoked-refresh-token-123456',
      );

      var expiredCalled = false;
      final client = ApiClient(
        config: config,
        tokenManager: tokenManager,
        onSessionExpired: (_) => expiredCalled = true,
        refreshHttpClientAdapter: MockHttpClientAdapter((options) async {
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Refresh token revoked',
            statusCode: 401,
          );
        }),
        httpClientAdapter: MockHttpClientAdapter((options) async {
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Unauthorized',
            statusCode: 401,
          );
        }),
      );

      await expectLater(
        client.get<void>(ApiEndpoints.me),
        throwsA(isA<ApiException>()),
      );
      expect(expiredCalled, isTrue);
      expect(tokenManager.accessToken, isNull);
      expect(await tokenManager.getRefreshToken(), isNull);
    });

    test(
      'preserves refresh token on transient refresh network error',
      () async {
        final storage = InMemorySecureStorage();
        final tokenManager = TokenManager(storage: storage);
        await tokenManager.getOrCreateDeviceId();
        await tokenManager.saveSessionTokens(
          accessToken: 'expired-access',
          refreshToken: 'still-valid-refresh-123456',
        );

        var expiredCalled = false;
        final client = ApiClient(
          config: config,
          tokenManager: tokenManager,
          onSessionExpired: (_) => expiredCalled = true,
          refreshHttpClientAdapter: MockHttpClientAdapter((options) async {
            throw DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            );
          }),
          httpClientAdapter: MockHttpClientAdapter((options) async {
            return MockHttpClientAdapter.envelope(
              success: false,
              message: 'Unauthorized',
              statusCode: 401,
            );
          }),
        );

        await expectLater(
          client.get<void>(ApiEndpoints.me),
          throwsA(
            isA<ApiException>().having(
              (e) => e.isRecoverableNetworkFailure,
              'recoverable',
              true,
            ),
          ),
        );
        expect(expiredCalled, isFalse);
        expect(
          await tokenManager.getRefreshToken(),
          'still-valid-refresh-123456',
        );
      },
    );
  });
}
