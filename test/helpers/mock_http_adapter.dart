import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:my_first_app/core/storage/secure_storage.dart';

typedef MockResponseHandler = Future<ResponseBody> Function(
  RequestOptions options,
);

class MockHttpClientAdapter implements HttpClientAdapter {
  final MockResponseHandler handler;
  final List<RequestOptions> requests = [];

  MockHttpClientAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}

  static ResponseBody jsonBody(
    Map<String, dynamic> body, {
    int statusCode = 200,
    Map<String, List<String>>? headers,
  }) {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        ...?headers,
      },
    );
  }

  static ResponseBody envelope({
    bool success = true,
    String message = 'OK',
    Object? data,
    List<Map<String, String>>? errors,
    int statusCode = 200,
    Map<String, List<String>>? headers,
  }) {
    return jsonBody(
      {'success': success, 'message': message, 'data': data, 'errors': errors},
      statusCode: statusCode,
      headers: headers,
    );
  }
}

class InMemorySecureStorage implements SecureStorageService {
  final Map<String, String> _values = {};

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  Map<String, String> get dump => Map.unmodifiable(_values);
}

Map<String, dynamic> sampleLoginData({
  List<String> roles = const ['STUDENT'],
  List<String> permissions = const ['dashboard.view', 'courses.view'],
  bool mustChangePassword = false,
  String? username,
  String? studentId = 'STU-TEST-001',
  String? profileImageUrl = '/api/v1/profile/images/avatar.png',
  Map<String, dynamic>? navigation,
}) {
  return {
    'access_token': 'test-access-token-placeholder',
    'refresh_token': 'test-refresh-token-placeholder-123456',
    'token_type': 'Bearer',
    'expires_in': 900,
    'session_id': '00000000-0000-4000-8000-000000000001',
    'must_change_password': mustChangePassword,
    'user': {
      'id': '00000000-0000-4000-8000-000000000010',
      'full_name': 'Test User',
      'mobile_number': '9000000001',
      'email': 'test.user@example.com',
      'username': username,
      'student_id': studentId,
      'profile_image_url': profileImageUrl,
      'roles': roles,
      'must_change_password': mustChangePassword,
    },
    'permissions': permissions,
    'navigation':
        navigation ??
        {
          'drawer': [
            {
              'id': 'nav-1',
              'code': 'NAV_DASHBOARD',
              'name': 'Dashboard',
              'item_type': 'PAGE',
              'route': '/dashboard',
              'icon': 'home',
              'permission_code': 'dashboard.view',
              'sort_order': 1,
              'children': [],
            },
          ],
          'bottom_navigation': [
            {
              'id': 'nav-b1',
              'code': 'NAV_HOME',
              'name': 'Home',
              'item_type': 'PAGE',
              'route': '/dashboard',
              'icon': 'home',
              'permission_code': 'dashboard.view',
              'sort_order': 1,
              'children': [],
            },
            {
              'id': 'nav-b2',
              'code': 'NAV_COURSES',
              'name': 'Courses',
              'item_type': 'PAGE',
              'route': '/courses',
              'icon': 'book-open',
              'permission_code': 'courses.view',
              'sort_order': 2,
              'children': [],
            },
          ],
          'more_menu': [],
          'quick_actions': [
            {
              'id': 'nav-q1',
              'code': 'QA_COURSES',
              'name': 'All Courses',
              'item_type': 'ACTION',
              'route': '/courses/all',
              'icon': 'book',
              'permission_code': 'courses.view',
              'sort_order': 1,
              'children': [],
            },
          ],
        },
  };
}
