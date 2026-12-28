import 'package:flutter/foundation.dart';

class AppConfig {
  final String apiBaseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;
  final Duration sendTimeout;
  final String deviceName;
  final String platform;
  final bool allowInsecureHttp;

  const AppConfig({
    required this.apiBaseUrl,
    this.connectTimeout = const Duration(seconds: 15),
    this.receiveTimeout = const Duration(seconds: 20),
    this.sendTimeout = const Duration(seconds: 20),
    this.deviceName = 'Android Phone',
    this.platform = 'android',
    this.allowInsecureHttp = !kReleaseMode,
  });

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000/api/v1',
  );

  static const String _envDeviceName = String.fromEnvironment(
    'DEVICE_NAME',
    defaultValue: 'Android Phone',
  );

  static const String _envPlatform = String.fromEnvironment(
    'APP_PLATFORM',
    defaultValue: 'android',
  );

  factory AppConfig.fromEnvironment() {
    final normalized = _normalizeBaseUrl(_envBaseUrl);
    final config = AppConfig(
      apiBaseUrl: normalized,
      deviceName: _envDeviceName,
      platform: _envPlatform,
      allowInsecureHttp: !kReleaseMode,
    );
    return config;
  }

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Ensures production builds never communicate over cleartext HTTP.
  void validate() {
    final uri = Uri.tryParse(apiBaseUrl);
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      throw StateError('Invalid API_BASE_URL configured.');
    }
    if (!allowInsecureHttp && uri.scheme.toLowerCase() != 'https') {
      throw StateError('Production builds must use HTTPS for API_BASE_URL.');
    }
  }

  /// Origin (scheme://host[:port]) derived from [apiBaseUrl].
  String get backendOrigin {
    final uri = Uri.parse(apiBaseUrl);
    final defaultPort =
        (uri.scheme == 'http' && uri.port == 80) ||
        (uri.scheme == 'https' && uri.port == 443) ||
        !uri.hasPort;
    final portSegment = defaultPort ? '' : ':${uri.port}';
    return '${uri.scheme}://${uri.host}$portSegment';
  }

  /// Resolves a relative backend path (such as `/api/v1/profile/images/a.png`)
  /// into an absolute URL, leaving full URLs intact.
  String? resolveMediaUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return null;

    if (parsed.hasScheme && parsed.hasAuthority) {
      return trimmed;
    }
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return '$backendOrigin$normalizedPath';
  }

  /// Returns true only when [url] belongs to the same origin as [apiBaseUrl].
  bool isTrustedBackendUrl(String? url) {
    if (url == null || url.trim().isEmpty) return false;
    final target = Uri.tryParse(url.trim());
    final origin = Uri.tryParse(backendOrigin);
    if (target == null || origin == null) return false;
    if (!target.hasScheme || !target.hasAuthority) return true;
    final targetPort = target.hasPort
        ? target.port
        : (target.scheme == 'https' ? 443 : 80);
    final originPort = origin.hasPort
        ? origin.port
        : (origin.scheme == 'https' ? 443 : 80);
    return target.scheme.toLowerCase() == origin.scheme.toLowerCase() &&
        target.host.toLowerCase() == origin.host.toLowerCase() &&
        targetPort == originPort;
  }
}
