import 'package:uuid/uuid.dart';

import 'secure_storage.dart';

/// Manages the in-memory access token, securely persisted refresh token,
/// and installation-scoped device UUID.
///
/// Tracks [sessionGeneration] so stale refresh responses arriving after
/// logout or account switching are safely ignored.
class TokenManager {
  final SecureStorageService _storage;
  final Uuid _uuid;

  String? _accessToken;
  String? _cachedRefreshToken;
  String? _cachedDeviceId;
  int _sessionGeneration = 0;

  TokenManager({required this._storage, this._uuid = const Uuid()});

  String? get accessToken => _accessToken;
  int get sessionGeneration => _sessionGeneration;
  bool get hasAccessToken => _accessToken != null && _accessToken!.isNotEmpty;

  Future<String> getOrCreateDeviceId() async {
    final cached = _cachedDeviceId;
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final stored = await _storage.read(StorageKeys.deviceId);
    if (stored != null && stored.trim().isNotEmpty) {
      _cachedDeviceId = stored.trim();
      return _cachedDeviceId!;
    }

    final generated = _uuid.v4();
    await _storage.write(StorageKeys.deviceId, generated);
    _cachedDeviceId = generated;
    return generated;
  }

  Future<String?> getRefreshToken() async {
    final cached = _cachedRefreshToken;
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }
    final stored = await _storage.read(StorageKeys.refreshToken);
    if (stored != null && stored.trim().isNotEmpty) {
      _cachedRefreshToken = stored.trim();
      return _cachedRefreshToken;
    }
    return null;
  }

  Future<bool> hasRefreshToken() async {
    final token = await getRefreshToken();
    return token != null && token.isNotEmpty;
  }

  /// Stores a brand-new session (e.g., on login) and bumps generation so
  /// any in-flight refresh from a previous session cannot overwrite it.
  Future<void> saveSessionTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _sessionGeneration++;
    _accessToken = accessToken;
    _cachedRefreshToken = refreshToken;
    await _storage.write(StorageKeys.refreshToken, refreshToken);
  }

  /// Applies rotated tokens only if [expectedGeneration] still matches
  /// the active session generation. Returns `true` if applied.
  Future<bool> applyRefreshedTokens({
    required int expectedGeneration,
    required String accessToken,
    required String refreshToken,
  }) async {
    if (expectedGeneration != _sessionGeneration) {
      return false;
    }
    _accessToken = accessToken;
    _cachedRefreshToken = refreshToken;
    await _storage.write(StorageKeys.refreshToken, refreshToken);
    return true;
  }

  /// Clears auth credentials while preserving the installation device UUID.
  Future<void> clearSession() async {
    _sessionGeneration++;
    _accessToken = null;
    _cachedRefreshToken = null;
    await _storage.delete(StorageKeys.refreshToken);
  }
}
