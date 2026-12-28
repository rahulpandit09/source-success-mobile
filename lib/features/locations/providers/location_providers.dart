import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/models/location_models.dart';
import '../data/services/location_service.dart';

final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService(ref.watch(apiClientProvider));
});

final statesProvider = FutureProvider<List<StateOption>>((ref) async {
  return ref.watch(locationServiceProvider).getStates();
});
