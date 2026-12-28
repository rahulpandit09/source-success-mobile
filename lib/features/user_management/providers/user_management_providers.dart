import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/services/user_management_service.dart';

final userManagementServiceProvider = Provider<UserManagementService>((ref) {
  return UserManagementService(ref.watch(apiClientProvider));
});
