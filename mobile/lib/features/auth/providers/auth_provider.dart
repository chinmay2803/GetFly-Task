import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/network_providers.dart';
import '../data/auth_repository.dart';
import '../models/user_model.dart';

enum AuthStatus {
  initial,
  authenticated,
  unauthenticated,
  startupError,
}

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final bool isSubmitting;
  final String? errorMessage;
  final String? infoMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.isSubmitting = false,
    this.errorMessage,
    this.infoMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? infoMessage,
    bool clearInfo = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      infoMessage: clearInfo ? null : (infoMessage ?? this.infoMessage),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dioClient = ref.watch(dioClientProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);
  return AuthRepository(dio: dioClient.dio, tokenStorage: tokenStorage);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _authRepository;

  AuthNotifier(this._authRepository) : super(const AuthState());

  Future<void> checkSession() async {
    state = state.copyWith(
      status: AuthStatus.initial,
      clearError: true,
      clearInfo: true,
    );

    final hasToken = await _authRepository.hasStoredToken();
    if (!hasToken) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        clearUser: true,
      );
      return;
    }

    try {
      final user = await _authRepository.getMe();
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        clearError: true,
        clearInfo: true,
      );
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          clearUser: true,
          infoMessage: e.message,
        );
      } else {
        state = state.copyWith(
          status: AuthStatus.startupError,
          errorMessage: e.message,
        );
      }
    } catch (_) {
      state = state.copyWith(
        status: AuthStatus.startupError,
        errorMessage: 'Unable to verify your session. Please try again.',
      );
    }
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearInfo: true,
    );
    try {
      final user = await _authRepository.login(email: email, password: password);
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isSubmitting: false,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'An unexpected error occurred during login.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(
      isSubmitting: true,
      clearError: true,
      clearInfo: true,
    );
    try {
      final user = await _authRepository.register(
        name: name,
        email: email,
        password: password,
      );
      state = state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        isSubmitting: false,
      );
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: e.message,
      );
      return false;
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: 'An unexpected error occurred during registration.',
      );
      return false;
    }
  }

  Future<void> logout({String? infoMessage}) async {
    await _authRepository.logout();
    state = AuthState(
      status: AuthStatus.unauthenticated,
      infoMessage: infoMessage,
    );
  }

  void handleUnauthorized() {
    if (state.status == AuthStatus.authenticated) {
      state = const AuthState(
        status: AuthStatus.unauthenticated,
        infoMessage: 'Your session expired. Please sign in again.',
      );
    }
  }

  void updateUser(UserModel user) {
    state = state.copyWith(user: user);
  }

  void clearMessages() {
    state = state.copyWith(clearError: true, clearInfo: true);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repo = ref.watch(authRepositoryProvider);
  final dioClient = ref.watch(dioClientProvider);
  final notifier = AuthNotifier(repo);
  dioClient.onUnauthorized = notifier.handleUnauthorized;
  return notifier;
});
