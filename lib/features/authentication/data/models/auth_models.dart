import '../../../navigation/data/models/navigation_models.dart';

class AuthUserSummary {
  final String id;
  final String fullName;
  final String mobileNumber;
  final String? email;
  final String? username;
  final String? studentId;
  final String? profileImageUrl;
  final List<String> roles;
  final bool mustChangePassword;

  const AuthUserSummary({
    required this.id,
    required this.fullName,
    required this.mobileNumber,
    this.email,
    this.username,
    this.studentId,
    this.profileImageUrl,
    this.roles = const [],
    this.mustChangePassword = false,
  });

  factory AuthUserSummary.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((r) => r.toString()).toList()
        : const <String>[];

    return AuthUserSummary(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      mobileNumber: (json['mobile_number'] ?? '').toString(),
      email: _nullableString(json['email']),
      username: _nullableString(json['username']),
      studentId: _nullableString(json['student_id']),
      profileImageUrl: _nullableString(json['profile_image_url']),
      roles: List.unmodifiable(roles),
      mustChangePassword: json['must_change_password'] == true,
    );
  }

  AuthUserSummary copyWith({
    String? profileImageUrl,
    bool clearProfileImage = false,
    bool? mustChangePassword,
  }) {
    return AuthUserSummary(
      id: id,
      fullName: fullName,
      mobileNumber: mobileNumber,
      email: email,
      username: username,
      studentId: studentId,
      profileImageUrl: clearProfileImage
          ? null
          : (profileImageUrl ?? this.profileImageUrl),
      roles: roles,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }

  static String? _nullableString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

class LoginRequest {
  final String usernameOrEmail;
  final String password;
  final String deviceId;
  final String deviceName;
  final String platform;

  const LoginRequest({
    required this.usernameOrEmail,
    required this.password,
    required this.deviceId,
    required this.deviceName,
    required this.platform,
  });

  Map<String, dynamic> toJson() => {
    'username_or_email': usernameOrEmail.trim(),
    'password': password,
    'device_id': deviceId,
    'device_name': deviceName,
    'platform': platform,
  };
}

class LoginResponse {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
  final String sessionId;
  final bool mustChangePassword;
  final AuthUserSummary user;
  final List<String> permissions;
  final ResolvedNavigation navigation;

  const LoginResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
    required this.sessionId,
    required this.mustChangePassword,
    required this.user,
    required this.permissions,
    required this.navigation,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    final permissions = rawPerms is List
        ? rawPerms.map((p) => p.toString()).toList()
        : const <String>[];

    return LoginResponse(
      accessToken: (json['access_token'] ?? '').toString(),
      refreshToken: (json['refresh_token'] ?? '').toString(),
      tokenType: (json['token_type'] ?? 'Bearer').toString(),
      expiresIn: (json['expires_in'] is num)
          ? (json['expires_in'] as num).toInt()
          : 0,
      sessionId: (json['session_id'] ?? '').toString(),
      mustChangePassword: json['must_change_password'] == true,
      user: AuthUserSummary.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      ),
      permissions: List.unmodifiable(permissions),
      navigation: ResolvedNavigation.fromJson(
        json['navigation'] is Map
            ? Map<String, dynamic>.from(json['navigation'] as Map)
            : null,
      ),
    );
  }
}

class AuthMeResponse {
  final AuthUserSummary user;
  final List<String> permissions;
  final ResolvedNavigation navigation;

  const AuthMeResponse({
    required this.user,
    required this.permissions,
    required this.navigation,
  });

  factory AuthMeResponse.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    final permissions = rawPerms is List
        ? rawPerms.map((p) => p.toString()).toList()
        : const <String>[];

    return AuthMeResponse(
      user: AuthUserSummary.fromJson(
        Map<String, dynamic>.from(json['user'] as Map),
      ),
      permissions: List.unmodifiable(permissions),
      navigation: ResolvedNavigation.fromJson(
        json['navigation'] is Map
            ? Map<String, dynamic>.from(json['navigation'] as Map)
            : null,
      ),
    );
  }
}

/// Request payload matching OpenAPI `StudentRegisterRequest`.
/// Notice `additionalProperties: false`: never include `account_type` or `roles`.
class StudentRegisterRequest {
  final String fullName;
  final String mobileNumber;
  final String? email;
  final String state;
  final String district;
  final String password;

  const StudentRegisterRequest({
    required this.fullName,
    required this.mobileNumber,
    this.email,
    required this.state,
    required this.district,
    required this.password,
  });

  Map<String, dynamic> toJson() {
    final trimmedEmail = email?.trim();
    return {
      'full_name': fullName.trim(),
      'mobile_number': mobileNumber.trim(),
      if (trimmedEmail != null && trimmedEmail.isNotEmpty)
        'email': trimmedEmail,
      'state': state.trim(),
      'district': district.trim(),
      'password': password,
    };
  }
}

/// Mirrors OpenAPI `UserResponse`.
class UserProfile {
  final String id;
  final String fullName;
  final String mobileNumber;
  final String? email;
  final String? username;
  final String? studentId;
  final String? state;
  final String? district;
  final String? profileImageUrl;
  final String accountType;
  final List<String> roles;
  final bool isActive;
  final bool isDeleted;
  final bool mustChangePassword;
  final String createdAt;
  final String updatedAt;
  final String? createdBy;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.mobileNumber,
    this.email,
    this.username,
    this.studentId,
    this.state,
    this.district,
    this.profileImageUrl,
    required this.accountType,
    this.roles = const [],
    required this.isActive,
    required this.isDeleted,
    required this.mustChangePassword,
    required this.createdAt,
    required this.updatedAt,
    this.createdBy,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawRoles = json['roles'];
    final roles = rawRoles is List
        ? rawRoles.map((r) => r.toString()).toList()
        : const <String>[];

    return UserProfile(
      id: (json['id'] ?? '').toString(),
      fullName: (json['full_name'] ?? '').toString(),
      mobileNumber: (json['mobile_number'] ?? '').toString(),
      email: _nullableString(json['email']),
      username: _nullableString(json['username']),
      studentId: _nullableString(json['student_id']),
      state: _nullableString(json['state']),
      district: _nullableString(json['district']),
      profileImageUrl: _nullableString(json['profile_image_url']),
      accountType: (json['account_type'] ?? '').toString(),
      roles: List.unmodifiable(roles),
      isActive: json['is_active'] == true,
      isDeleted: json['is_deleted'] == true,
      mustChangePassword: json['must_change_password'] == true,
      createdAt: (json['created_at'] ?? '').toString(),
      updatedAt: (json['updated_at'] ?? '').toString(),
      createdBy: _nullableString(json['created_by']),
    );
  }

  static String? _nullableString(Object? value) {
    if (value == null) return null;
    final text = value.toString().trim();
    return text.isEmpty ? null : text;
  }
}

class SessionInfo {
  final String id;
  final String deviceId;
  final String deviceName;
  final String platform;
  final String? ipAddress;
  final bool isCurrent;
  final String expiresAt;
  final String lastActivityAt;
  final String createdAt;

  const SessionInfo({
    required this.id,
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    this.ipAddress,
    required this.isCurrent,
    required this.expiresAt,
    required this.lastActivityAt,
    required this.createdAt,
  });

  factory SessionInfo.fromJson(Map<String, dynamic> json) {
    return SessionInfo(
      id: (json['id'] ?? '').toString(),
      deviceId: (json['device_id'] ?? '').toString(),
      deviceName: (json['device_name'] ?? '').toString(),
      platform: (json['platform'] ?? '').toString(),
      ipAddress: json['ip_address']?.toString(),
      isCurrent: json['is_current'] == true,
      expiresAt: (json['expires_at'] ?? '').toString(),
      lastActivityAt: (json['last_activity_at'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
