import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../config/app_config.dart';
import '../storage/secure_storage.dart';
import '../storage/token_manager.dart';

final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return FlutterSecureStorageService();
});

final tokenManagerProvider = Provider<TokenManager>((ref) {
  return TokenManager(storage: ref.watch(secureStorageProvider));
});

/// Optional callback invoked when the interceptor detects a definitively
/// expired session during an authenticated API request.
class SessionExpiryNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void notifyExpired(String message) {
    state = message;
  }

  void clear() {
    state = null;
  }
}

final sessionExpiryEventProvider =
    NotifierProvider<SessionExpiryNotifier, String?>(SessionExpiryNotifier.new);

final apiClientProvider = Provider<ApiClient>((ref) {
  final config = ref.watch(appConfigProvider);
  final tokenManager = ref.watch(tokenManagerProvider);
  return ApiClient(
    config: config,
    tokenManager: tokenManager,
    onSessionExpired: (reason) {
      ref.read(sessionExpiryEventProvider.notifier).notifyExpired(reason);
    },
  );
});
