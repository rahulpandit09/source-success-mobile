import '../../../authentication/data/models/auth_models.dart';

class UserListResult {
  final List<UserProfile> items;
  final int total;
  final int page;
  final int pageSize;
  final int totalPages;

  const UserListResult({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  factory UserListResult.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (entry) =>
                    UserProfile.fromJson(Map<String, dynamic>.from(entry)),
              )
              .toList()
        : const <UserProfile>[];

    return UserListResult(
      items: List.unmodifiable(items),
      total: (json['total'] is num) ? (json['total'] as num).toInt() : 0,
      page: (json['page'] is num) ? (json['page'] as num).toInt() : 1,
      pageSize: (json['page_size'] is num)
          ? (json['page_size'] as num).toInt()
          : 20,
      totalPages: (json['total_pages'] is num)
          ? (json['total_pages'] as num).toInt()
          : 1,
    );
  }
}

class UserCreatePayload {
  final String accountType;
  final String fullName;
  final String mobileNumber;
  final String? email;
  final String? username;
  final String? password;
  final String? temporaryPassword;
  final String? state;
  final String? district;

  const UserCreatePayload({
    required this.accountType,
    required this.fullName,
    required this.mobileNumber,
    this.email,
    this.username,
    this.password,
    this.temporaryPassword,
    this.state,
    this.district,
  });

  Map<String, dynamic> toJson() {
    return {
      'account_type': accountType.trim().toUpperCase(),
      'full_name': fullName.trim(),
      'mobile_number': mobileNumber.trim(),
      if (_nonEmpty(email) != null) 'email': _nonEmpty(email),
      if (_nonEmpty(username) != null) 'username': _nonEmpty(username),
      if (_nonEmpty(password) != null) 'password': password,
      if (_nonEmpty(temporaryPassword) != null)
        'temporary_password': temporaryPassword,
      if (_nonEmpty(state) != null) 'state': _nonEmpty(state),
      if (_nonEmpty(district) != null) 'district': _nonEmpty(district),
    };
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

class UserUpdatePayload {
  final String? fullName;
  final String? mobileNumber;
  final String? email;
  final String? username;
  final String? state;
  final String? district;

  const UserUpdatePayload({
    this.fullName,
    this.mobileNumber,
    this.email,
    this.username,
    this.state,
    this.district,
  });

  Map<String, dynamic> toJson() {
    return {
      if (_nonEmpty(fullName) != null) 'full_name': _nonEmpty(fullName),
      if (_nonEmpty(mobileNumber) != null)
        'mobile_number': _nonEmpty(mobileNumber),
      'email': _nonEmpty(email),
      'username': _nonEmpty(username),
      'state': _nonEmpty(state),
      'district': _nonEmpty(district),
    };
  }

  static String? _nonEmpty(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}
