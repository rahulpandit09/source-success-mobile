import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/services/role_permission_service.dart';

final rolePermissionServiceProvider = Provider<RolePermissionService>((ref) {
  return RolePermissionService(ref.watch(apiClientProvider));
});
