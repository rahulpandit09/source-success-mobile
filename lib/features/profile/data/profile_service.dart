import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/api/api_response.dart';
import '../../authentication/data/models/auth_models.dart';

class ProfileService {
  final ApiClient _client;

  ProfileService(this._client);

  /// Uploads a JPEG, PNG, or WEBP profile image (max 5 MB) via
  /// `PUT /api/v1/profile/image`.
  Future<ApiResponse<UserProfile>> uploadProfileImage({
    required Uint8List bytes,
    required String filename,
    String? contentType,
  }) {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: contentType != null
            ? DioMediaType.parse(contentType)
            : null,
      ),
    });

    return _client.put<UserProfile>(
      ApiEndpoints.profileImage,
      data: formData,
      contentType: 'multipart/form-data',
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }

  /// Removes the authenticated user's profile image via
  /// `DELETE /api/v1/profile/image`.
  Future<ApiResponse<UserProfile>> deleteProfileImage() {
    return _client.delete<UserProfile>(
      ApiEndpoints.profileImage,
      fromData: (raw) =>
          UserProfile.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
  }
}
