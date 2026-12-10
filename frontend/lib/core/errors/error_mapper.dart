import '../network/api_exception.dart';

/// Converts any thrown object into a user-facing message.
abstract final class ErrorMapper {
  static String message(Object error) {
    if (error is ApiException) return error.message;
    return 'Terjadi kesalahan. Silakan coba lagi.';
  }

  static String? field(Object error, String field) {
    if (error is ApiException) return error.firstErrorFor(field);
    return null;
  }
}
