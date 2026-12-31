import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/permissions/permission_checker.dart';
import '../../../core/providers/core_providers.dart';
import '../../navigation/data/models/navigation_models.dart';
import '../data/models/auth_models.dart';
import '../data/repositories/auth_repository.dart';
import '../data/services/auth_service.dart';

enum AuthStatus {
  initializing,
  unauthenticated,
  authenticating,
  authenticated,
  sessionExpired,
  failure,
}

class AuthState {
  final AuthStatus status;
  final AuthUserSummary? user;
  final String? accessToken;
  final String? currentSessionId;
  final List<String> roles;
  final List<String> permissions;
  final ResolvedNavigation navigation;
  final bool mustChangePassword;
  final String? message;
  final bool hasRecoverableRestoreError;
  final int profileImageRevision;

  const AuthState({
    required this.status,
    this.user,
    this.accessToken,
    this.currentSessionId,
    this.roles = const [],
    this.permissions = const [],
    this.navigation = const ResolvedNavigation.empty(),
    this.mustChangePassword = false,
    this.message,
    this.hasRecoverableRestoreError = false,
    this.profileImageRevision = 0,
  });

  const AuthState.initializing() : this(status: AuthStatus.initializing);

  const AuthState.unauthenticated({String? message})
    : this(status: AuthStatus.unauthenticated, message: message);

  PermissionChecker get permissionChecker =>
      PermissionChecker(roles: roles, permissions: permissions);

  bool get isAuthenticated =>
      status == AuthStatus.authenticated && user != null;

  AuthState copyWith({
    AuthStatus? status,
    AuthUserSummary? user,
    String? accessToken,
    String? currentSessionId,
    List<String>? roles,
    List<String>? permissions,
    ResolvedNavigation? navigation,
    bool? mustChangePassword,
    String? message,
    bool clearMessage = false,
    bool? hasRecoverableRestoreError,
    int? profileImageRevision,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      accessToken: accessToken ?? this.accessToken,
      currentSessionId: currentSessionId ?? this.currentSessionId,
      roles: roles ?? this.roles,
      permissions: permissions ?? this.permissions,
      navigation: navigation ?? this.navigation,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      message: clearMessage ? null : (message ?? this.message),
      hasRecoverableRestoreError:
          hasRecoverableRestoreError ?? this.hasRecoverableRestoreError,
      profileImageRevision: profileImageRevision ?? this.profileImageRevision,
    );
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    service: ref.watch(authServiceProvider),
    apiClient: ref.watch(apiClientProvider),
    tokenManager: ref.watch(tokenManagerProvider),
    config: ref.watch(appConfigProvider),
  );
});

class AuthController extends Notifier<AuthState> {
  int _stateEpoch = 0;

  @override
  AuthState build() {
    ref.listen<String?>(sessionExpiryEventProvider, (previous, next) {
      if (next != null && next.isNotEmpty) {
        _stateEpoch++;
        state = AuthState(status: AuthStatus.sessionExpired, message: next);
        ref.read(sessionExpiryEventProvider.notifier).clear();
      }
    });
    return const AuthState.initializing();
  }

  /// Restores the session on app launch:
  /// Refresh token -> Fetch /auth/me -> Populate RBAC + navigation.
  Future<void> restoreSession() async {
    final epoch = ++_stateEpoch;
    state = const AuthState.initializing();

    final repo = ref.read(authRepositoryProvider);
    final hasToken = await repo.hasStoredSession();
    if (epoch != _stateEpoch) return;

    if (!hasToken) {
      state = const AuthState.unauthenticated();
      return;
    }

    final refreshResult = await repo.refreshSession();
    if (epoch != _stateEpoch) return;

    if (refreshResult.networkError != null) {
      // Preserve persisted refresh token on transient connectivity errors.
      state = AuthState(
        status: AuthStatus.failure,
        message: refreshResult.networkError!.message,
        hasRecoverableRestoreError: true,
      );
      return;
    }

    if (!refreshResult.succeeded) {
      state = const AuthState(
        status: AuthStatus.sessionExpired,
        message: 'Your session has expired. Please sign in again.',
      );
      return;
    }

    try {
      final me = await repo.fetchMe();
      if (epoch != _stateEpoch) return;
      final token = ref.read(tokenManagerProvider).accessToken;

      state = AuthState(
        status: AuthStatus.authenticated,
        user: me.user,
        accessToken: token,
        roles: me.user.roles,
        permissions: me.permissions,
        navigation: me.navigation,
        mustChangePassword: me.user.mustChangePassword,
      );
    } on ApiException catch (e) {
      if (epoch != _stateEpoch) return;
      if (e.isRecoverableNetworkFailure) {
        state = AuthState(
          status: AuthStatus.failure,
          message: e.message,
          hasRecoverableRestoreError: true,
        );
      } else {
        await ref.read(tokenManagerProvider).clearSession();
        state = AuthState(
          status: AuthStatus.sessionExpired,
          message: e.message,
        );
      }
    } catch (_) {
      if (epoch != _stateEpoch) return;
      state = const AuthState(
        status: AuthStatus.failure,
        message: 'Unable to restore your session. Please try again.',
        hasRecoverableRestoreError: true,
      );
    }
  }

  Future<LoginResponse?> login({
    required String identifier,
    required String password,
  }) async {
    final epoch = ++_stateEpoch;
    state = const AuthState(status: AuthStatus.authenticating);

    try {
      final repo = ref.read(authRepositoryProvider);
      final response = await repo.login(
        identifier: identifier,
        password: password,
      );
      if (epoch != _stateEpoch) return null;

      state = AuthState(
        status: AuthStatus.authenticated,
        user: response.user,
        accessToken: response.accessToken,
        currentSessionId: response.sessionId,
        roles: response.user.roles,
        permissions: response.permissions,
        navigation: response.navigation,
        mustChangePassword:
            response.mustChangePassword || response.user.mustChangePassword,
      );
      return response;
    } on ApiException catch (e) {
      if (epoch != _stateEpoch) return null;
      state = AuthState(status: AuthStatus.failure, message: e.message);
      rethrow;
    } catch (_) {
      if (epoch != _stateEpoch) return null;
      const error = ApiException(
        message: 'Unable to sign in right now. Please try again.',
      );
      state = AuthState(status: AuthStatus.failure, message: error.message);
      throw error;
    }
  }

  /// Refreshes current user, effective permissions, and dynamic navigation.
  Future<void> refreshCurrentUser() async {
    if (!state.isAuthenticated) return;
    final epoch = _stateEpoch;

    final me = await ref.read(authRepositoryProvider).fetchMe();
    if (epoch != _stateEpoch) return;
    final token = ref.read(tokenManagerProvider).accessToken;

    state = AuthState(
      status: AuthStatus.authenticated,
      user: me.user,
      accessToken: token,
      currentSessionId: state.currentSessionId,
      roles: me.user.roles,
      permissions: me.permissions,
      navigation: me.navigation,
      mustChangePassword: me.user.mustChangePassword,
      profileImageRevision: state.profileImageRevision + 1,
    );
  }

  void updateProfileImageUrl(String? url) {
    final currentUser = state.user;
    if (currentUser == null) return;
    state = state.copyWith(
      user: currentUser.copyWith(
        profileImageUrl: url,
        clearProfileImage: url == null || url.isEmpty,
      ),
      profileImageRevision: state.profileImageRevision + 1,
    );
  }

  void markPasswordChanged() {
    final currentUser = state.user;
    state = state.copyWith(
      mustChangePassword: false,
      user: currentUser?.copyWith(mustChangePassword: false),
    );
  }

  Future<LogoutOutcome> logout() async {
    _stateEpoch++;
    final outcome = await ref.read(authRepositoryProvider).logout();
    state = AuthState(
      status: AuthStatus.unauthenticated,
      message: outcome.warningMessage,
    );
    return outcome;
  }

  Future<void> logoutAll() async {
    _stateEpoch++;
    try {
      await ref.read(authRepositoryProvider).logoutAll();
    } finally {
      await ref.read(tokenManagerProvider).clearSession();
      state = const AuthState.unauthenticated();
    }
  }

  /// Clears user state immediately (e.g. if user chooses to go to login from
  /// a recoverable offline restore screen).
  Future<void> returnToLogin() async {
    _stateEpoch++;
    state = const AuthState.unauthenticated();
  }
}

final authProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final permissionCheckerProvider = Provider<PermissionChecker>((ref) {
  return ref.watch(authProvider).permissionChecker;
});

final resolvedNavigationProvider = Provider<ResolvedNavigation>((ref) {
  return ref.watch(authProvider).navigation;
});
