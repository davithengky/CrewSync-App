import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Token Sanctum disimpan hanya di secure storage (bukan SharedPreferences).
class SecureStorageService {
  static const _tokenKey = 'auth_token';
  final FlutterSecureStorage _s =
      const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  Future<void> saveToken(String token) => _s.write(key: _tokenKey, value: token);
  Future<String?> readToken() => _s.read(key: _tokenKey);
  Future<void> clear() => _s.delete(key: _tokenKey);
}

final secureStorageProvider = Provider<SecureStorageService>((ref) => SecureStorageService());
