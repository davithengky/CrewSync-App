import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../core/utils/json.dart';
import '../../../shared/models/models.dart';

class AuthRepository {
  final ApiClient api;
  AuthRepository(this.api);

  Future<(String, UserProfile)> login(String email, String password) async {
    final r = await api.post('/auth/login', body: {'email': email, 'password': password});
    final m = r.map;
    return (asStr(m['token']), UserProfile.fromJson(asMap(m['user'])));
  }

  Future<UserProfile> me() async => UserProfile.fromJson((await api.get('/auth/me')).map);
  Future<void> logout() => api.post('/auth/logout');
  Future<String?> forgot(String email) async => (await api.post('/auth/forgot-password', body: {'email': email})).message;

  Future<void> updateProfile(String name, String phone) => api.put('/profile', body: {'name': name, 'phone': phone});
  Future<void> changePassword(String current, String next, String confirm) => api.put('/profile/password',
      body: {'current_password': current, 'password': next, 'password_confirmation': confirm});
}

enum AuthStatus { unknown, unauthenticated, authenticated, failed }

class AuthState {
  final AuthStatus status;
  final UserProfile? user;
  final String? error;
  const AuthState(this.status, {this.user, this.error});
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repo;
  final SecureStorageService _storage;

  AuthNotifier(this._repo, this._storage) : super(const AuthState(AuthStatus.unknown)) {
    bootstrap();
  }

  Future<void> bootstrap() async {
    state = const AuthState(AuthStatus.unknown);
    // Durasi minimum splash agar branding sempat terlihat.
    await Future<void>.delayed(const Duration(milliseconds: 1800));
    final token = await _storage.readToken();
    if (token == null) {
      state = const AuthState(AuthStatus.unauthenticated);
      return;
    }
    try {
      state = AuthState(AuthStatus.authenticated, user: await _repo.me());
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _storage.clear();
        state = const AuthState(AuthStatus.unauthenticated);
      } else {
        state = AuthState(AuthStatus.failed, error: e.message);
      }
    }
  }

  /// Melempar ApiException agar halaman login dapat menampilkan pesan.
  Future<void> login(String email, String password) async {
    final (token, user) = await _repo.login(email, password);
    await _storage.saveToken(token);
    state = AuthState(AuthStatus.authenticated, user: user);
  }

  Future<void> refreshUser() async {
    try {
      state = AuthState(AuthStatus.authenticated, user: await _repo.me());
    } catch (_) {}
  }

  Future<void> logout() async {
    try {
      await _repo.logout();
    } catch (_) {}
    await _storage.clear();
    state = const AuthState(AuthStatus.unauthenticated);
  }

  Future<void> forceLogout() async {
    if (state.status != AuthStatus.authenticated) return;
    await _storage.clear();
    state = const AuthState(AuthStatus.unauthenticated);
  }
}

final Provider<AuthRepository> authRepositoryProvider =
    Provider<AuthRepository>((ref) => AuthRepository(ref.watch(apiProvider)));

final StateNotifierProvider<AuthNotifier, AuthState> authProvider =
    StateNotifierProvider<AuthNotifier, AuthState>(
        (ref) => AuthNotifier(ref.watch(authRepositoryProvider), ref.read(secureStorageProvider)));
