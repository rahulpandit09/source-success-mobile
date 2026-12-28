import 'package:dio/dio.dart';

import '../../../../core/api/api_client.dart';
import '../../../../core/api/api_endpoints.dart';
import '../models/location_models.dart';

class LocationService {
  final ApiClient _client;

  LocationService(this._client);

  Future<List<StateOption>> getStates({
    String? search,
    CancelToken? cancelToken,
  }) async {
    final response = await _client.get<List<StateOption>>(
      ApiEndpoints.locationStates,
      queryParameters: {'search': search},
      skipAuth: true,
      skipRefresh: true,
      cancelToken: cancelToken,
      fromData: (raw) {
        if (raw is! List) return const [];
        return raw
            .whereType<Map>()
            .map(
              (item) => StateOption.fromJson(Map<String, dynamic>.from(item)),
            )
            .toList();
      },
    );
    return response.data ?? const [];
  }

  Future<DistrictListData> getDistricts(
    String stateNameOrCode, {
    String? search,
    CancelToken? cancelToken,
  }) async {
    final response = await _client.get<DistrictListData>(
      ApiEndpoints.locationDistricts,
      queryParameters: {'state': stateNameOrCode, 'search': search},
      skipAuth: true,
      skipRefresh: true,
      cancelToken: cancelToken,
      fromData: (raw) =>
          DistrictListData.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return response.requireData();
  }
}
