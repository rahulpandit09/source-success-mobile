import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/api/api_exception.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/storage/secure_storage.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/features/authentication/data/models/auth_models.dart';
import 'package:my_first_app/features/authentication/providers/auth_provider.dart';

import '../helpers/mock_http_adapter.dart';

ProviderContainer createAuthContainer({
  required MockHttpClientAdapter adapter,
  MockHttpClientAdapter? refreshAdapter,
  InMemorySecureStorage? storage,
}) {
  final store = storage ?? InMemorySecureStorage();
  final tokenManager = TokenManager(storage: store);
  const config = AppConfig(
    apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
    allowInsecureHttp: true,
    deviceName: 'Test Android Device',
  );
  final client = ApiClient(
    config: config,
    tokenManager: tokenManager,
    httpClientAdapter: adapter,
    refreshHttpClientAdapter: refreshAdapter ?? adapter,
  );

  return ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      secureStorageProvider.overrideWithValue(store),
      tokenManagerProvider.overrideWithValue(tokenManager),
      apiClientProvider.overrideWithValue(client),
    ],
  );
}

void main() {
  group('Authentication flows', () {
    test('login sends exact payload and parses nullable user fields', () async {
      final storage = InMemorySecureStorage();
      final adapter = MockHttpClientAdapter((options) async {
        expect(options.path, ApiEndpoints.login);
        final body = options.data is String
            ? jsonDecode(options.data as String) as Map<String, dynamic>
            : Map<String, dynamic>.from(options.data as Map);
        expect(body['username_or_email'], 'STU-TEST-001');
        expect(body['platform'], 'android');
        expect(body['device_name'], 'Test Android Device');
        expect(body['device_id'], isNotEmpty);
        expect(body.containsKey('role'), isFalse);

        return MockHttpClientAdapter.envelope(
          message: 'Login successful',
          data: sampleLoginData(
            username: null,
            studentId: null,
            profileImageUrl: null,
            mustChangePassword: true,
          ),
        );
      });

      final container = createAuthContainer(adapter: adapter, storage: storage);
      addTearDown(container.dispose);

      await container
          .read(authProvider.notifier)
          .login(identifier: 'STU-TEST-001', password: 'test-password');

      final state = container.read(authProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.mustChangePassword, isTrue);
      expect(state.user?.username, isNull);
      expect(state.user?.studentId, isNull);
      expect(state.user?.profileImageUrl, isNull);
      expect(state.roles, ['STUDENT']);
      expect(state.permissions, contains('dashboard.view'));
    });

    test(
      'login failure sets failure status and rethrows ApiException',
      () async {
        final adapter = MockHttpClientAdapter((options) async {
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Invalid credentials',
            statusCode: 401,
          );
        });

        final container = createAuthContainer(adapter: adapter);
        addTearDown(container.dispose);

        await expectLater(
          container
              .read(authProvider.notifier)
              .login(identifier: 'bad@example.com', password: 'wrong'),
          throwsA(isA<ApiException>()),
        );

        final state = container.read(authProvider);
        expect(state.status, AuthStatus.failure);
        expect(state.message, 'Invalid credentials');
      },
    );

    test('restoreSession refreshes token and loads /auth/me', () async {
      final storage = InMemorySecureStorage();
      await storage.write(
        StorageKeys.deviceId,
        '00000000-0000-4000-8000-000000000099',
      );
      await storage.write(
        StorageKeys.refreshToken,
        'persisted-refresh-token-123456',
      );

      final adapter = MockHttpClientAdapter((options) async {
        if (options.path == ApiEndpoints.refresh) {
          return MockHttpClientAdapter.envelope(
            data: {
              'access_token': 'restored-access',
              'refresh_token': 'rotated-refresh-token-654321',
              'token_type': 'Bearer',
              'expires_in': 900,
            },
          );
        }
        if (options.path == ApiEndpoints.me) {
          expect(options.headers['Authorization'], 'Bearer restored-access');
          return MockHttpClientAdapter.envelope(
            data: {
              'user': sampleLoginData()['user'],
              'permissions': ['dashboard.view', 'courses.view'],
              'navigation': sampleLoginData()['navigation'],
            },
          );
        }
        return MockHttpClientAdapter.envelope(data: null);
      });

      final container = createAuthContainer(adapter: adapter, storage: storage);
      addTearDown(container.dispose);

      await container.read(authProvider.notifier).restoreSession();

      final state = container.read(authProvider);
      expect(state.status, AuthStatus.authenticated);
      expect(state.accessToken, 'restored-access');
      expect(
        await storage.read(StorageKeys.refreshToken),
        'rotated-refresh-token-654321',
      );
    });

    test('logout clears session state and preserves device UUID', () async {
      final storage = InMemorySecureStorage();
      final adapter = MockHttpClientAdapter((options) async {
        if (options.path == ApiEndpoints.login) {
          return MockHttpClientAdapter.envelope(data: sampleLoginData());
        }
        if (options.path == ApiEndpoints.logout) {
          return MockHttpClientAdapter.envelope(
            message: 'Logged out',
            data: null,
          );
        }
        return MockHttpClientAdapter.envelope(data: null);
      });

      final container = createAuthContainer(adapter: adapter, storage: storage);
      addTearDown(container.dispose);

      await container
          .read(authProvider.notifier)
          .login(identifier: '9000000001', password: 'test-password');
      final deviceIdBefore = await storage.read(StorageKeys.deviceId);

      final outcome = await container.read(authProvider.notifier).logout();
      expect(outcome.serverRevoked, isTrue);

      final state = container.read(authProvider);
      expect(state.status, AuthStatus.unauthenticated);
      expect(state.user, isNull);
      expect(state.permissions, isEmpty);
      expect(state.navigation.drawer, isEmpty);
      expect(await storage.read(StorageKeys.refreshToken), isNull);
      expect(await storage.read(StorageKeys.deviceId), deviceIdBefore);
    });

    test('logout reports warning when backend revocation fails', () async {
      final storage = InMemorySecureStorage();
      final adapter = MockHttpClientAdapter((options) async {
        if (options.path == ApiEndpoints.login) {
          return MockHttpClientAdapter.envelope(data: sampleLoginData());
        }
        return MockHttpClientAdapter.envelope(
          success: false,
          message: 'Server unavailable',
          statusCode: 500,
        );
      });

      final container = createAuthContainer(adapter: adapter, storage: storage);
      addTearDown(container.dispose);

      await container
          .read(authProvider.notifier)
          .login(identifier: '9000000001', password: 'test-password');
      final outcome = await container.read(authProvider.notifier).logout();

      expect(outcome.serverRevoked, isFalse);
      expect(outcome.warningMessage, contains('could not be confirmed'));
      expect(container.read(authProvider).status, AuthStatus.unauthenticated);
    });

    test('student register payload excludes account_type and roles', () {
      const req = StudentRegisterRequest(
        fullName: 'Asha Student',
        mobileNumber: '9876543210',
        email: '',
        state: 'Bihar',
        district: 'Patna',
        password: 'StrongPassword123',
      );
      final json = req.toJson();
      expect(json.containsKey('account_type'), isFalse);
      expect(json.containsKey('roles'), isFalse);
      expect(json.containsKey('email'), isFalse);
      expect(json['state'], 'Bihar');
      expect(json['district'], 'Patna');
    });
  });
}
