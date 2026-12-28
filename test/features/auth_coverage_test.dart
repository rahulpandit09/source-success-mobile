import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/api/api_exception.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/storage/secure_storage.dart';
import 'package:my_first_app/features/authentication/data/models/auth_models.dart';
import 'package:my_first_app/features/authentication/providers/auth_provider.dart';

import '../helpers/mock_http_adapter.dart';
import 'auth_flow_test.dart';

void main() {
  test(
    'AuthRepository and AuthService cover password, register, and session APIs',
    () async {
      final adapter = MockHttpClientAdapter((options) async {
        if (options.path == ApiEndpoints.register) {
          return MockHttpClientAdapter.envelope(
            statusCode: 201,
            message: 'Registered',
            data: {
              'id': 'u-1',
              'full_name': 'Student',
              'mobile_number': '9000000001',
              'email': 's@example.com',
              'username': null,
              'student_id': 'SSC-1',
              'state': 'Bihar',
              'district': 'Patna',
              'profile_image_url': null,
              'account_type': 'STUDENT',
              'roles': ['STUDENT'],
              'is_active': true,
              'is_deleted': false,
              'must_change_password': false,
              'created_at': '2026-01-01T00:00:00Z',
              'updated_at': '2026-01-01T00:00:00Z',
              'created_by': null,
            },
          );
        }
        if (options.path == ApiEndpoints.logoutAll) {
          return MockHttpClientAdapter.envelope(
            message: 'Revoked all',
            data: {'revoked_sessions': 3},
          );
        }
        if (options.path == ApiEndpoints.sessions) {
          return MockHttpClientAdapter.envelope(
            data: [
              {
                'id': 'sess-1',
                'device_id': 'dev-1',
                'device_name': 'Pixel',
                'platform': 'android',
                'ip_address': '127.0.0.1',
                'is_current': true,
                'expires_at': '2026-01-02T00:00:00Z',
                'last_activity_at': '2026-01-01T00:00:00Z',
                'created_at': '2026-01-01T00:00:00Z',
              },
            ],
          );
        }
        return MockHttpClientAdapter.envelope(message: 'Done', data: null);
      });

      final container = createAuthContainer(adapter: adapter);
      addTearDown(container.dispose);
      final repo = container.read(authRepositoryProvider);

      final created = await repo.registerStudent(
        const StudentRegisterRequest(
          fullName: 'Student',
          mobileNumber: '9000000001',
          email: 's@example.com',
          state: 'Bihar',
          district: 'Patna',
          password: 'Password123',
        ),
      );
      expect(created.studentId, 'SSC-1');

      expect(
        await repo.changePassword(
          currentPassword: 'old',
          newPassword: 'newpassword',
        ),
        'Done',
      );
      expect(await repo.forgotPassword('s@example.com'), 'Done');
      expect(
        await repo.resetPassword(
          token: 'recovery-token-1234567890',
          newPassword: 'newpassword',
        ),
        'Done',
      );

      final sessions = await repo.getSessions();
      expect(sessions.single.deviceName, 'Pixel');
      expect(sessions.single.isCurrent, isTrue);
      await repo.revokeSession('sess-1');
      expect(await repo.logoutAll(), 3);
    },
  );

  test('AuthController handles restore edge cases, refreshCurrentUser, and logoutAll', () async {
    final storage = InMemorySecureStorage();
    var mode = 'no_token';

    final adapter = MockHttpClientAdapter((options) async {
      if (options.path == ApiEndpoints.login) {
        return MockHttpClientAdapter.envelope(
          data: sampleLoginData(mustChangePassword: true),
        );
      }
      if (options.path == ApiEndpoints.refresh) {
        if (mode == 'network') {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          );
        }
        if (mode == 'expired') {
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Expired',
            statusCode: 401,
          );
        }
        return MockHttpClientAdapter.envelope(
          data: {
            'access_token': 'refreshed-access',
            'refresh_token': 'refreshed-token-1234567890',
            'token_type': 'Bearer',
            'expires_in': 900,
          },
        );
      }
      if (options.path == ApiEndpoints.me) {
        if (mode == 'me_401') {
          return MockHttpClientAdapter.envelope(
            success: false,
            message: 'Invalid',
            statusCode: 401,
          );
        }
        if (mode == 'me_network') {
          throw DioException(
            requestOptions: options,
            type: DioExceptionType.receiveTimeout,
          );
        }
        return MockHttpClientAdapter.envelope(
          data: {
            'user': sampleLoginData()['user'],
            'permissions': ['dashboard.view', 'results.view'],
            'navigation': sampleLoginData()['navigation'],
          },
        );
      }
      if (options.path == ApiEndpoints.logoutAll) {
        return MockHttpClientAdapter.envelope(data: {'revoked_sessions': 2});
      }
      return MockHttpClientAdapter.envelope(data: null);
    });

    final container = createAuthContainer(adapter: adapter, storage: storage);
    addTearDown(container.dispose);
    final notifier = container.read(authProvider.notifier);

    // 1. No token stored -> unauthenticated
    await notifier.restoreSession();
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);

    // 2. Network error during refresh -> preserves refresh token
    await storage.write(
      StorageKeys.refreshToken,
      'persisted-refresh-token-123456',
    );
    mode = 'network';
    await notifier.restoreSession();
    expect(container.read(authProvider).hasRecoverableRestoreError, isTrue);
    expect(await storage.read(StorageKeys.refreshToken), isNotNull);

    // Return to login button path
    await notifier.returnToLogin();
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);

    // 3. Refresh rejected -> sessionExpired
    mode = 'expired';
    await notifier.restoreSession();
    expect(container.read(authProvider).status, AuthStatus.sessionExpired);

    // 4. Refresh succeeds, /me fails with network -> recoverable
    await storage.write(
      StorageKeys.refreshToken,
      'persisted-refresh-token-123456',
    );
    mode = 'me_network';
    await notifier.restoreSession();
    expect(container.read(authProvider).hasRecoverableRestoreError, isTrue);

    // 5. Refresh succeeds, /me fails with 401 -> sessionExpired
    mode = 'me_401';
    await notifier.restoreSession();
    expect(container.read(authProvider).status, AuthStatus.sessionExpired);

    // 6. Login -> update image -> mark password changed -> refreshCurrentUser -> logoutAll
    mode = 'ok';
    await notifier.login(identifier: '9000000001', password: 'password');
    notifier.updateProfileImageUrl('/api/v1/profile/images/new.png');
    expect(
      container.read(authProvider).user?.profileImageUrl,
      '/api/v1/profile/images/new.png',
    );
    notifier.markPasswordChanged();
    expect(container.read(authProvider).mustChangePassword, isFalse);

    await notifier.refreshCurrentUser();
    expect(container.read(authProvider).permissions, contains('results.view'));

    // Session expiry event listener
    container
        .read(sessionExpiryEventProvider.notifier)
        .notifyExpired('Forced expiry');
    expect(container.read(authProvider).status, AuthStatus.sessionExpired);

    await notifier.logoutAll();
    expect(container.read(authProvider).status, AuthStatus.unauthenticated);
  });

  test(
    'ApiException handles non-envelope success=false and envelope errors list',
    () {
      final ex = ApiException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/test'),
          type: DioExceptionType.badResponse,
          response: Response(
            requestOptions: RequestOptions(path: '/test'),
            statusCode: 409,
            data: {
              'success': false,
              'message': 'Duplicate mobile number',
              'errors': [
                {'field': 'mobile_number', 'message': 'Already registered'},
              ],
            },
          ),
        ),
      );
      expect(ex.isConflict, isTrue);
      expect(ex.fieldError('mobile_number'), 'Already registered');
      expect(ex.toString(), 'Duplicate mobile number');
    },
  );
}
