import '../models/app_user.dart';
import '../models/auth_session.dart';

abstract interface class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<AppUser> me();

  Future<void> logout();

  Future<void> forgotPassword({required String email});

  Future<AppUser> updateProfile({required String name, String? phone});

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  });
}
