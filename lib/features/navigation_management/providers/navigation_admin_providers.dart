import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/services/navigation_admin_service.dart';

final navigationAdminServiceProvider = Provider<NavigationAdminService>((ref) {
  return NavigationAdminService(ref.watch(apiClientProvider));
});
