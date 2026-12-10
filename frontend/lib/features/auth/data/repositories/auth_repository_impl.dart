import '../datasources/auth_remote_data_source.dart';
import '../models/app_user.dart';
import '../models/auth_session.dart';
import 'auth_repository.dart';

/// Production repository. Delegates HTTP work to [AuthRemoteDataSource].
class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<AuthSession> login({required String email, required String password}) {
    return _remote.login(email: email, password: password);
  }

  @override
  Future<AppUser> me() => _remote.me();

  @override
  Future<void> logout() => _remote.logout();

  @override
  Future<void> forgotPassword({required String email}) {
    return _remote.forgotPassword(email: email);
  }

  @override
  Future<AppUser> updateProfile({required String name, String? phone}) {
    return _remote.updateProfile(name: name, phone: phone);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) {
    return _remote.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
      confirmation: confirmation,
    );
  }
}
