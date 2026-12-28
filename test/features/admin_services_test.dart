import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_app/core/api/api_client.dart';
import 'package:my_first_app/core/api/api_endpoints.dart';
import 'package:my_first_app/core/config/app_config.dart';
import 'package:my_first_app/core/storage/token_manager.dart';
import 'package:my_first_app/features/navigation_management/data/models/navigation_admin_models.dart';
import 'package:my_first_app/features/navigation_management/data/services/navigation_admin_service.dart';
import 'package:my_first_app/features/role_management/data/services/role_permission_service.dart';
import 'package:my_first_app/features/user_management/data/models/user_management_models.dart';
import 'package:my_first_app/features/user_management/data/services/user_management_service.dart';

import '../helpers/mock_http_adapter.dart';

ApiClient _makeClient(MockHttpClientAdapter adapter) {
  return ApiClient(
    config: const AppConfig(
      apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
      allowInsecureHttp: true,
    ),
    tokenManager: TokenManager(storage: InMemorySecureStorage()),
    httpClientAdapter: adapter,
  );
}

Map<String, dynamic> _userJson() => {
  'id': '00000000-0000-4000-8000-000000000100',
  'full_name': 'Teacher One',
  'mobile_number': '9000000002',
  'email': 'teacher1@example.com',
  'username': 'teacher1',
  'student_id': null,
  'state': 'Bihar',
  'district': 'Patna',
  'profile_image_url': null,
  'account_type': 'TEACHER',
  'roles': ['TEACHER'],
  'is_active': true,
  'is_deleted': false,
  'must_change_password': false,
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-01-01T00:00:00Z',
  'created_by': null,
};

void main() {
  test(
    'UserManagementService handles list, create, update, status, delete',
    () async {
      final adapter = MockHttpClientAdapter((options) async {
        if (options.method == 'GET' && options.path == ApiEndpoints.users) {
          return MockHttpClientAdapter.envelope(
            data: {
              'items': [_userJson()],
              'total': 1,
              'page': 1,
              'page_size': 20,
              'total_pages': 1,
            },
          );
        }
        if (options.method == 'DELETE') {
          return MockHttpClientAdapter.envelope(message: 'Deleted', data: null);
        }
        return MockHttpClientAdapter.envelope(data: _userJson());
      });

      final service = UserManagementService(_makeClient(adapter));

      final list = await service.listUsers(role: 'TEACHER', isActive: true);
      expect(list.total, 1);
      expect(list.items.first.fullName, 'Teacher One');

      final created = await service.createUser(
        const UserCreatePayload(
          accountType: 'TEACHER',
          fullName: 'Teacher One',
          mobileNumber: '9000000002',
        ),
      );
      expect(created.data?.accountType, 'TEACHER');

      final updated = await service.updateUser(
        '00000000-0000-4000-8000-000000000100',
        const UserUpdatePayload(fullName: 'Teacher Updated'),
      );
      expect(updated.success, isTrue);

      final status = await service.updateUserStatus(
        userId: '00000000-0000-4000-8000-000000000100',
        isActive: false,
      );
      expect(status.success, isTrue);

      final deleted = await service.deleteUser(
        '00000000-0000-4000-8000-000000000100',
      );
      expect(deleted.success, isTrue);
    },
  );

  test('RolePermissionService fetches and replaces full permissions', () async {
    final roleJson = {
      'id': 'role-1',
      'role_code': 'TEACHER',
      'role_name': 'Teacher',
      'description': 'Faculty',
      'is_active': true,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    };
    final permJson = {
      'id': 'perm-1',
      'permission_code': 'courses.view',
      'permission_name': 'View Courses',
      'resource': 'courses',
      'action': 'view',
      'description': null,
      'is_active': true,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    };

    List<dynamic>? sentIds;
    final adapter = MockHttpClientAdapter((options) async {
      if (options.path == ApiEndpoints.adminRoles) {
        return MockHttpClientAdapter.envelope(data: [roleJson]);
      }
      if (options.path == ApiEndpoints.adminPermissions) {
        return MockHttpClientAdapter.envelope(data: [permJson]);
      }
      if (options.method == 'PUT') {
        sentIds = (options.data as Map)['permission_ids'] as List<dynamic>;
      }
      return MockHttpClientAdapter.envelope(
        data: {
          'role': roleJson,
          'permissions': [permJson],
        },
      );
    });

    final service = RolePermissionService(_makeClient(adapter));
    final roles = await service.listRoles();
    expect(roles.single.roleCode, 'TEACHER');

    final perms = await service.listPermissions();
    expect(perms.single.permissionCode, 'courses.view');

    await service.replaceRolePermissions(
      roleId: 'role-1',
      permissionIds: ['perm-1', 'perm-hidden'],
    );
    expect(sentIds, ['perm-1', 'perm-hidden']);
  });

  test('NavigationAdminService handles item CRUD and role mapping', () async {
    final itemJson = {
      'id': 'nav-1',
      'parent_id': null,
      'code': 'NAV_COURSES',
      'name': 'Courses',
      'item_type': 'PAGE',
      'route': '/courses',
      'icon': 'book-open',
      'permission_id': null,
      'permission_code': null,
      'sort_order': 1,
      'is_active': true,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    };

    final adapter = MockHttpClientAdapter((options) async {
      if (options.method == 'GET' &&
          options.path == ApiEndpoints.adminNavigation) {
        return MockHttpClientAdapter.envelope(data: [itemJson]);
      }
      if (options.path == ApiEndpoints.roleNavigation('role-1')) {
        return MockHttpClientAdapter.envelope(
          data: {
            'role': {'id': 'role-1', 'role_code': 'STUDENT'},
            'items': [
              {
                'id': 'map-1',
                'role_id': 'role-1',
                'navigation_item_id': 'nav-1',
                'code': 'NAV_COURSES',
                'name': 'Courses',
                'item_type': 'PAGE',
                'route': '/courses',
                'icon': 'book-open',
                'permission_code': null,
                'show_in_drawer': true,
                'show_in_bottom_nav': true,
                'show_in_more': false,
                'show_in_quick_actions': false,
                'drawer_order': 1,
                'bottom_nav_order': 1,
                'more_order': 0,
                'quick_action_order': 0,
                'is_active': true,
              },
            ],
          },
        );
      }
      return MockHttpClientAdapter.envelope(data: itemJson);
    });

    final service = NavigationAdminService(_makeClient(adapter));
    expect((await service.listItems()).single.code, 'NAV_COURSES');

    await service.createItem(
      const NavigationItemCreatePayload(
        code: 'NAV_NEW',
        name: 'New',
        itemType: 'PAGE',
        route: '/courses',
        icon: 'book',
      ),
    );
    await service.updateItem(
      'nav-1',
      const NavigationItemUpdatePayload(name: 'Courses Updated', sortOrder: 2),
    );
    await service.updateItemStatus(navigationId: 'nav-1', isActive: false);

    final mapping = await service.getRoleNavigation('role-1');
    expect(mapping.items.single.showInBottomNav, isTrue);

    await service.updateRoleNavigation(
      roleId: 'role-1',
      items: [RoleNavigationEntryInput.fromMapping(mapping.items.single)],
    );
  });
}
