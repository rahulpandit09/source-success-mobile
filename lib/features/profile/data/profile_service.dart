import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_endpoints.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/api_response.dart';
import '../../authentication/data/models/auth_models.dart';

class PreparedProfileImage {
  final Uint8List bytes;
  final String filename;
  final String contentType;

  const PreparedProfileImage({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });
}

class ProfileImageHelper {
  ProfileImageHelper._();

  /// Maximum allowed profile image size per API spec (5 MB).
  static const int maxImageBytes = 5 * 1024 * 1024;

  /// Validates and normalizes [bytes] and [filename] for `PUT /api/v1/profile/image`.
  /// Enforces non-empty file, 5 MB limit, and JPEG/PNG/WEBP format.
  static PreparedProfileImage prepareForUpload({
    required Uint8List bytes,
    required String filename,
  }) {
    if (bytes.isEmpty) {
      throw const ApiException(
        message: 'Selected image file is empty.',
        statusCode: 400,
      );
    }
    if (bytes.length > maxImageBytes) {
      throw const ApiException(
        message: 'Image must be 5 MB or smaller.',
        statusCode: 400,
      );
    }

    final detected = detectFormatFromBytes(bytes);
    if (detected == null) {
      throw const ApiException(
        message: 'Only JPEG, PNG, or WEBP images are supported.',
        statusCode: 400,
      );
    }

    final normalizedName = normalizeFilename(filename, detected.extension);
    return PreparedProfileImage(
      bytes: bytes,
      filename: normalizedName,
      contentType: detected.mimeType,
    );
  }

  /// Detects JPEG, PNG, or WEBP from file header magic bytes.
  static ({String mimeType, String extension})? detectFormatFromBytes(
    Uint8List bytes,
  ) {
    // JPEG: FF D8 FF
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return (mimeType: 'image/jpeg', extension: 'jpg');
    }

    // PNG: 89 50 4E 47 0D 0A 1A 0A
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0D &&
        bytes[5] == 0x0A &&
        bytes[6] == 0x1A &&
        bytes[7] == 0x0A) {
      return (mimeType: 'image/png', extension: 'png');
    }

    // WEBP: "RIFF" .... "WEBP"
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return (mimeType: 'image/webp', extension: 'webp');
    }

    return null;
  }

  static String? inferContentType({
    Uint8List? bytes,
    required String filename,
  }) {
    if (bytes != null) {
      final fromBytes = detectFormatFromBytes(bytes);
      if (fromBytes != null) return fromBytes.mimeType;
    }
    final lower = filename.trim().toLowerCase();
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
      return 'image/jpeg';
    }
    if (lower.endsWith('.png')) {
      return 'image/png';
    }
    if (lower.endsWith('.webp')) {
      return 'image/webp';
    }
    return null;
  }

  static String normalizeFilename(
    String rawFilename,
    String expectedExtension,
  ) {
    final trimmed = rawFilename.trim();
    final basename = trimmed.split(RegExp(r'[/\\]')).last;
    if (basename.isEmpty) {
      return 'profile.$expectedExtension';
    }
    final dotIndex = basename.lastIndexOf('.');
    final stem = dotIndex > 0 ? basename.substring(0, dotIndex) : basename;
    final cleanStem = stem.trim().isEmpty ? 'profile' : stem.trim();
    return '$cleanStem.$expectedExtension';
  }
}

class ProfileService {
  final ApiClient _client;

  ProfileService(this._client);

  /// Uploads or replaces a JPEG, PNG, or WEBP profile image (max 5 MB) via
  /// `PUT /api/v1/profile/image`.
  Future<ApiResponse<UserProfile>> uploadProfileImage({
    required Uint8List bytes,
    required String filename,
    String? contentType,
  }) {
    final resolvedContentType =
        contentType ??
        ProfileImageHelper.inferContentType(bytes: bytes, filename: filename);

    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: resolvedContentType != null
            ? DioMediaType.parse(resolvedContentType)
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
