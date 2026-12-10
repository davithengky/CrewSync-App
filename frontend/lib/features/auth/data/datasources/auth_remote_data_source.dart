import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../models/app_user.dart';
import '../models/auth_session.dart';

/// Raw authentication calls to the Laravel API.
abstract interface class AuthRemoteDataSource {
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

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._api);

  final DioClient _api;

  @override
  Future<AuthSession> login({required String email, required String password}) {
    return _api.post<AuthSession>(
      ApiEndpoints.login,
      body: {'email': email, 'password': password},
      parser: (data) {
        final map = _asMap(data);
        final token = (map['token'] ?? map['access_token'])?.toString();
        if (token == null || token.isEmpty) {
          throw const ApiException(
            message: 'Respons login dari server tidak valid.',
          );
        }

        final rawUser = map['user'];
        return AuthSession(
          token: token,
          user: rawUser == null ? null : AppUser.fromJson(_asMap(rawUser)),
        );
      },
    );
  }

  @override
  Future<AppUser> me() {
    return _api.get<AppUser>(ApiEndpoints.me, parser: _parseUser);
  }

  @override
  Future<void> logout() {
    return _api.postVoid(ApiEndpoints.logout);
  }

  @override
  Future<void> forgotPassword({required String email}) {
    return _api.postVoid(ApiEndpoints.forgotPassword, body: {'email': email});
  }

  @override
  Future<AppUser> updateProfile({required String name, String? phone}) {
    return _api.put<AppUser>(
      ApiEndpoints.profile,
      body: {'name': name, 'phone': phone},
      parser: _parseUser,
    );
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) {
    return _api.putVoid(
      ApiEndpoints.changePassword,
      body: {
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': confirmation,
      },
    );
  }

  static AppUser _parseUser(Object? data) {
    final map = _asMap(data);
    final user = map['user'] ?? map;
    return AppUser.fromJson(_asMap(user));
  }

  static Map<String, dynamic> _asMap(Object? data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    throw const ApiException(message: 'Respons server tidak valid.');
  }
}
