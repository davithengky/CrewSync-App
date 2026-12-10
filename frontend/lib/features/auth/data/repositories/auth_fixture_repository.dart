import '../../../../core/network/api_exception.dart';
import '../../../../core/storage/token_storage.dart';
import '../datasources/demo_accounts.dart';
import '../models/app_user.dart';
import '../models/auth_session.dart';
import 'auth_repository.dart';

/// Development-only repository.
///
/// Only enabled through `--dart-define=USE_DEV_FIXTURES=true` in a
/// non-release development build. It never ships in production.
class AuthFixtureRepository implements AuthRepository {
  AuthFixtureRepository(
    this._storage, {
    this.delay = const Duration(milliseconds: 450),
  });

  static const String _tokenPrefix = 'dev-token-';

  final TokenStorage _storage;
  final Duration delay;

  AppUser? _currentUser;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    await _wait();

    DemoAccount? account;
    for (final item in demoAccounts) {
      if (item.user.email.toLowerCase() == email.trim().toLowerCase()) {
        account = item;
        break;
      }
    }

    if (account == null || password != account.password) {
      throw const ApiException(
        statusCode: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'Email atau password salah.',
      );
    }

    _currentUser = account.user;
    return AuthSession(
      token: '$_tokenPrefix${account.user.role.name}',
      user: account.user,
    );
  }

  @override
  Future<AppUser> me() async {
    await _wait();
    final token = await _storage.readToken();
    final user = _userFromToken(token);
    if (user == null) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Sesi tidak valid. Silakan masuk kembali.',
      );
    }
    _currentUser = user;
    return user;
  }

  @override
  Future<void> logout() async {
    await _wait();
    _currentUser = null;
  }

  @override
  Future<void> forgotPassword({required String email}) async {
    await _wait();
    throw const ApiException(
      statusCode: 501,
      code: 'ENDPOINT_UNAVAILABLE',
      message:
          'Endpoint lupa password belum tersedia pada mode data dummy. '
          'Jalankan backend Laravel untuk mencoba fitur ini.',
    );
  }

  @override
  Future<AppUser> updateProfile({required String name, String? phone}) async {
    await _wait();
    final current = _currentUser ?? await _meFromToken();
    final normalizedPhone = phone?.trim();
    final updated = current.copyWith(
      name: name.trim(),
      phone: (normalizedPhone == null || normalizedPhone.isEmpty)
          ? null
          : normalizedPhone,
    );
    _currentUser = updated;
    return updated;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    await _wait();
    if (currentPassword != 'password') {
      throw const ApiException(
        statusCode: 422,
        code: 'INVALID_CURRENT_PASSWORD',
        message: 'Password saat ini tidak sesuai.',
        fieldErrors: {
          'current_password': ['Password saat ini tidak sesuai.'],
        },
      );
    }
    if (newPassword.length < 8) {
      throw const ApiException(
        statusCode: 422,
        code: 'WEAK_PASSWORD',
        message: 'Password baru minimal 8 karakter.',
        fieldErrors: {
          'password': ['Password baru minimal 8 karakter.'],
        },
      );
    }
    if (newPassword != confirmation) {
      throw const ApiException(
        statusCode: 422,
        code: 'PASSWORD_MISMATCH',
        message: 'Konfirmasi password tidak sama.',
        fieldErrors: {
          'password_confirmation': ['Konfirmasi password tidak sama.'],
        },
      );
    }
  }

  Future<AppUser> _meFromToken() async {
    final user = _userFromToken(await _storage.readToken());
    if (user == null) {
      throw const ApiException(
        statusCode: 401,
        message: 'Sesi tidak valid. Silakan masuk kembali.',
      );
    }
    return user;
  }

  static AppUser? _userFromToken(String? token) {
    if (token == null || !token.startsWith(_tokenPrefix)) return null;
    final roleName = token.substring(_tokenPrefix.length);
    for (final account in demoAccounts) {
      if (account.user.role.name == roleName) return account.user;
    }
    return null;
  }

  Future<void> _wait() async {
    if (delay == Duration.zero) return;
    await Future<void>.delayed(delay);
  }
}
