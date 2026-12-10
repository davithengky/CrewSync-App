import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/config/env.dart';
import '../../../../core/errors/error_mapper.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../shared/providers/session_events.dart';
import '../../data/datasources/auth_remote_data_source.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_fixture_repository.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/auth_state.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(ref.watch(dioClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (Env.useDevFixtures) {
    return AuthFixtureRepository(ref.watch(tokenStorageProvider));
  }
  return AuthRepositoryImpl(ref.watch(authRemoteDataSourceProvider));
});

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

/// Convenience provider for widgets that only need the signed-in user.
final currentUserProvider = Provider<AppUser?>((ref) {
  return ref.watch(authControllerProvider).user;
});

class AuthController extends Notifier<AuthState> {
  TokenStorage get _storage => ref.read(tokenStorageProvider);
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AuthState build() {
    final sessionEvents = ref.watch(sessionEventsProvider);
    final subscription = sessionEvents.onExpired.listen((_) {
      _handleSessionExpired();
    });
    ref.onDispose(subscription.cancel);
    return const AuthState();
  }

  /// Restores the session from secure storage. Called by the splash screen.
  ///
  /// A stored token is never trusted on its own: it is validated against
  /// `/auth/me` before the user is considered signed in.
  Future<void> bootstrap() async {
    if (state.status != AuthStatus.booting) return;

    final token = await _storage.readToken();
    if (token == null || token.isEmpty) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final user = await _repository.me();
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } on ApiException catch (error) {
      if (!error.isNetworkError) {
        await _storage.clearToken();
      }
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: error.isNetworkError ? error.message : null,
      );
    } catch (error) {
      await _storage.clearToken();
      state = AuthState(
        status: AuthStatus.unauthenticated,
        errorMessage: ErrorMapper.message(error),
      );
    }
  }

  Future<bool> login({required String email, required String password}) async {
    if (state.isSubmitting) return false;

    state = state.copyWith(isSubmitting: true, clearError: true);
    var tokenSaved = false;
    try {
      final session = await _repository.login(
        email: email.trim(),
        password: password,
      );
      await _storage.saveToken(session.token);
      tokenSaved = true;

      // Some backends only return a token on login. In that case the profile
      // (and therefore the role) is fetched from `/auth/me`.
      final user = session.user ?? await _repository.me();
      state = AuthState(status: AuthStatus.authenticated, user: user);
      return true;
    } on ApiException catch (error) {
      if (tokenSaved) await _storage.clearToken();
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
        fieldErrors: error.fieldErrors,
      );
      return false;
    } catch (error) {
      if (tokenSaved) await _storage.clearToken();
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: ErrorMapper.message(error),
      );
      return false;
    }
  }

  Future<bool> updateProfile({required String name, String? phone}) async {
    if (state.isSubmitting) return false;

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repository.updateProfile(name: name, phone: phone);
      state = state.copyWith(user: user, isSubmitting: false);
      return true;
    } on ApiException catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
        fieldErrors: error.fieldErrors,
      );
      return false;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: ErrorMapper.message(error),
      );
      return false;
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    if (state.isSubmitting) return false;

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
        confirmation: confirmation,
      );
      state = state.copyWith(isSubmitting: false);
      return true;
    } on ApiException catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.message,
        fieldErrors: error.fieldErrors,
      );
      return false;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: ErrorMapper.message(error),
      );
      return false;
    }
  }

  Future<void> logout() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repository.logout();
    } on ApiException {
      // The local session must still be cleared; the outcome is reported by
      // the UI based on the state after logout.
    } finally {
      await _storage.clearToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  void clearError() {
    if (state.errorMessage == null && state.fieldErrors.isEmpty) return;
    state = state.copyWith(clearError: true);
  }

  Future<void> _handleSessionExpired() async {
    if (state.status == AuthStatus.unauthenticated) return;
    await _storage.clearToken();
    state = const AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: 'Sesi Anda telah berakhir. Silakan masuk kembali.',
    );
  }

  AppUser? get user => state.user;
}
