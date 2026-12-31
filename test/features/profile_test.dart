import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/api/api_exception.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/permissions/permission_checker.dart';
import 'package:my_first_app/core/providers/core_providers.dart';
import 'package:my_first_app/core/routing/route_registry.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/features/authentication/data/models/auth_models.dart';
import 'package:my_first_app/features/authentication/providers/auth_provider.dart';
import 'package:my_first_app/features/navigation/data/models/navigation_models.dart';
import 'package:my_first_app/features/profile/data/profile_image_picker.dart';
import 'package:my_first_app/features/profile/data/profile_service.dart';
import 'package:my_first_app/features/profile/presentation/profile_screen.dart';

import '../helpers/mock_http_adapter.dart';

Uint8List _samplePngBytes() => Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG header
  0x00, 0x00, 0x00, 0x0D,
]);

Uint8List _sampleJpegBytes() => Uint8List.fromList([
  0xFF, 0xD8, 0xFF, 0xE0, // JPEG header
  0x00, 0x10, 0x4A, 0x46,
]);

Uint8List _sampleWebpBytes() => Uint8List.fromList([
  0x52, 0x49, 0x46, 0x46, // RIFF
  0x1A, 0x00, 0x00, 0x00,
  0x57, 0x45, 0x42, 0x50, // WEBP
]);

Map<String, dynamic> _profilePayload({
  required List<String> roles,
  String? profileImageUrl,
}) {
  return {
    'id': '00000000-0000-4000-8000-000000000010',
    'full_name': 'Test User',
    'mobile_number': '9000000001',
    'email': 'test.user@example.com',
    'username': 'testuser',
    'student_id': roles.contains('STUDENT') ? 'STU-TEST-001' : null,
    'state': 'Bihar',
    'district': 'Patna',
    'profile_image_url': profileImageUrl,
    'account_type': roles.first,
    'roles': roles,
    'is_active': true,
    'is_deleted': false,
    'must_change_password': false,
    'created_at': '2026-12-30T16:13:53.101Z',
    'updated_at': '2026-12-30T16:13:53.101Z',
    'created_by': null,
  };
}

class _FakeAuthController extends AuthController {
  final AuthState _initial;

  _FakeAuthController(this._initial);

  @override
  AuthState build() => _initial;
}

class _FakeProfileImagePicker implements ProfileImagePicker {
  PickedProfileImage? galleryResult;
  PickedProfileImage? cameraResult;

  @override
  Future<PickedProfileImage?> pickFromGallery() async => galleryResult;

  @override
  Future<PickedProfileImage?> pickFromCamera() async => cameraResult;
}

void main() {
  group('ProfileImageHelper validation', () {
    test('accepts JPEG, PNG, and WEBP within 5 MB and normalizes filename', () {
      final jpg = ProfileImageHelper.prepareForUpload(
        bytes: _sampleJpegBytes(),
        filename: '/tmp/photo.HEIC',
      );
      expect(jpg.contentType, 'image/jpeg');
      expect(jpg.filename, 'photo.jpg');

      final png = ProfileImageHelper.prepareForUpload(
        bytes: _samplePngBytes(),
        filename: 'avatar',
      );
      expect(png.contentType, 'image/png');
      expect(png.filename, 'avatar.png');

      final webp = ProfileImageHelper.prepareForUpload(
        bytes: _sampleWebpBytes(),
        filename: 'pic.webp',
      );
      expect(webp.contentType, 'image/webp');
      expect(webp.filename, 'pic.webp');
    });

    test('rejects empty, oversized, and non-image files', () {
      expect(
        () => ProfileImageHelper.prepareForUpload(
          bytes: Uint8List(0),
          filename: 'empty.png',
        ),
        throwsA(isA<ApiException>()),
      );

      final tooBig = Uint8List(ProfileImageHelper.maxImageBytes + 1);
      tooBig.setAll(0, _samplePngBytes());
      expect(
        () => ProfileImageHelper.prepareForUpload(
          bytes: tooBig,
          filename: 'huge.png',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('5 MB'),
          ),
        ),
      );

      expect(
        () => ProfileImageHelper.prepareForUpload(
          bytes: Uint8List.fromList([0x47, 0x49, 0x46, 0x38]), // GIF8
          filename: 'anim.gif',
        ),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('ProfileService API integration', () {
    test('uploads multipart image via PUT and deletes via DELETE', () async {
      String? uploadedFieldKey;
      String? uploadedFilename;
      String? uploadedContentType;
      var deleteCalled = false;

      final adapter = MockHttpClientAdapter((options) async {
        if (options.method == 'PUT' &&
            options.path == ApiEndpoints.profileImage) {
          final form = options.data as FormData;
          final fileEntry = form.files.single;
          uploadedFieldKey = fileEntry.key;
          uploadedFilename = fileEntry.value.filename;
          uploadedContentType = fileEntry.value.contentType.toString();
          return MockHttpClientAdapter.envelope(
            message: 'Profile image uploaded',
            data: _profilePayload(
              roles: const ['TEACHER'],
              profileImageUrl: '/api/v1/profile/images/teacher.png',
            ),
          );
        }
        if (options.method == 'DELETE' &&
            options.path == ApiEndpoints.profileImage) {
          deleteCalled = true;
          return MockHttpClientAdapter.envelope(
            message: 'Profile image deleted',
            data: _profilePayload(roles: const ['TEACHER']),
          );
        }
        return MockHttpClientAdapter.envelope(data: null);
      });

      final client = ApiClient(
        config: const AppConfig(
          apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
          allowInsecureHttp: true,
        ),
        tokenManager: TokenManager(storage: InMemorySecureStorage()),
        httpClientAdapter: adapter,
      );
      final service = ProfileService(client);

      final uploadRes = await service.uploadProfileImage(
        bytes: _samplePngBytes(),
        filename: 'teacher.png',
      );
      expect(uploadedFieldKey, 'file');
      expect(uploadedFilename, 'teacher.png');
      expect(uploadedContentType, 'image/png');
      expect(
        uploadRes.data?.profileImageUrl,
        '/api/v1/profile/images/teacher.png',
      );

      final deleteRes = await service.deleteProfileImage();
      expect(deleteCalled, isTrue);
      expect(deleteRes.data?.profileImageUrl, isNull);
    });
  });

  group('Common profile access and ProfileScreen flows across all roles', () {
    test('RouteRegistry allows /profile for STUDENT, TEACHER, and TUTOR', () {
      for (final role in const ['STUDENT', 'TEACHER', 'TUTOR']) {
        final checker = PermissionChecker(roles: [role], permissions: const []);
        expect(RouteRegistry.canAccess('/profile', checker), isTrue);
      }
    });

    for (final role in const ['STUDENT', 'TEACHER', 'TUTOR']) {
      testWidgets('ProfileScreen uploads and deletes image for $role role', (
        tester,
      ) async {
        final storage = InMemorySecureStorage();
        final fakePicker = _FakeProfileImagePicker()
          ..galleryResult = PickedProfileImage(
            bytes: _sampleJpegBytes(),
            filename: 'avatar.jpg',
          );

        var uploadRequests = 0;
        var deleteRequests = 0;

        final adapter = MockHttpClientAdapter((options) async {
          if (options.path == ApiEndpoints.sessions) {
            return MockHttpClientAdapter.envelope(data: const []);
          }
          if (options.method == 'PUT' &&
              options.path == ApiEndpoints.profileImage) {
            uploadRequests++;
            return MockHttpClientAdapter.envelope(
              message: 'Profile image uploaded',
              data: _profilePayload(
                roles: [role],
                profileImageUrl: '/api/v1/profile/images/new.jpg',
              ),
            );
          }
          if (options.method == 'DELETE' &&
              options.path == ApiEndpoints.profileImage) {
            deleteRequests++;
            return MockHttpClientAdapter.envelope(
              message: 'Profile image removed',
              data: _profilePayload(roles: [role], profileImageUrl: null),
            );
          }
          return MockHttpClientAdapter.envelope(data: null);
        });

        const config = AppConfig(
          apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
          allowInsecureHttp: true,
        );
        final tokenManager = TokenManager(storage: storage);
        final client = ApiClient(
          config: config,
          tokenManager: tokenManager,
          httpClientAdapter: adapter,
        );

        final initialAuthState = AuthState(
          status: AuthStatus.authenticated,
          user: AuthUserSummary(
            id: '00000000-0000-4000-8000-000000000010',
            fullName: 'Test User',
            mobileNumber: '9000000001',
            email: 'test.user@example.com',
            username: 'testuser',
            studentId: role == 'STUDENT' ? 'STU-TEST-001' : null,
            roles: [role],
          ),
          accessToken: 'test-access-token',
          roles: [role],
          permissions: const ['dashboard.view'],
          navigation: const ResolvedNavigation.empty(),
        );

        late WidgetRef testRef;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appConfigProvider.overrideWithValue(config),
              secureStorageProvider.overrideWithValue(storage),
              tokenManagerProvider.overrideWithValue(tokenManager),
              apiClientProvider.overrideWithValue(client),
              profileImagePickerProvider.overrideWithValue(fakePicker),
              authProvider.overrideWith(
                () => _FakeAuthController(initialAuthState),
              ),
            ],
            child: MaterialApp(
              home: Consumer(
                builder: (context, ref, _) {
                  testRef = ref;
                  return const Scaffold(body: ProfileScreen());
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Initially no image -> shows Upload photo, hides Remove photo
        expect(find.text('Upload photo'), findsOneWidget);
        expect(find.text('Remove photo'), findsNothing);

        // Tap Upload photo -> opens bottom sheet -> choose image
        await tester.tap(find.text('Upload photo'));
        await tester.pumpAndSettle();
        expect(find.text('Upload Profile Photo'), findsOneWidget);

        final galleryOption =
            find.text('Choose image file').evaluate().isNotEmpty
            ? find.text('Choose image file')
            : find.text('Choose from gallery');
        await tester.tap(galleryOption);
        await tester.pumpAndSettle();

        expect(uploadRequests, 1);
        expect(
          testRef.read(authProvider).user?.profileImageUrl,
          '/api/v1/profile/images/new.jpg',
        );
        expect(find.text('Change photo'), findsOneWidget);
        expect(find.text('Remove photo'), findsOneWidget);

        // Reject invalid file client-side without calling API
        fakePicker.galleryResult = PickedProfileImage(
          bytes: Uint8List.fromList([0x01, 0x02, 0x03]),
          filename: 'bad.txt',
        );
        await tester.tap(find.text('Change photo'));
        await tester.pumpAndSettle();
        final galleryOption2 =
            find.text('Choose image file').evaluate().isNotEmpty
            ? find.text('Choose image file')
            : find.text('Choose from gallery');
        await tester.tap(galleryOption2);
        await tester.pumpAndSettle();

        expect(uploadRequests, 1);
        expect(
          find.text('Only JPEG, PNG, or WEBP images are supported.'),
          findsOneWidget,
        );

        // Tap Remove photo -> confirm dialog -> deletes via DELETE endpoint
        await tester.tap(find.text('Remove photo'));
        await tester.pumpAndSettle();
        expect(find.text('Remove Profile Image'), findsOneWidget);
        await tester.tap(find.text('Remove'));
        await tester.pumpAndSettle();

        expect(deleteRequests, 1);
        expect(testRef.read(authProvider).user?.profileImageUrl, isNull);
        expect(find.text('Upload photo'), findsOneWidget);
        expect(find.text('Remove photo'), findsNothing);
      });
    }
  });
}
