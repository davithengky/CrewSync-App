import 'package:dio/dio.dart';

/// Normalized API/network error used across the application.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.code,
    this.fieldErrors = const {},
  });

  final String message;
  final int? statusCode;
  final String? code;
  final Map<String, List<String>> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;
  bool get isNotFound => statusCode == 404;
  bool get isConflict => statusCode == 409;
  bool get isValidation => statusCode == 422;
  bool get isRateLimited => statusCode == 429;
  bool get isServerError => statusCode != null && statusCode! >= 500;
  bool get isNetworkError => statusCode == null;

  String? firstErrorFor(String field) {
    final messages = fieldErrors[field];
    if (messages == null || messages.isEmpty) return null;
    return messages.first;
  }

  @override
  String toString() => 'ApiException($statusCode, $code): $message';

  static ApiException fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      return ApiException(message: _networkMessage(error.type));
    }

    final status = response.statusCode;
    final body = response.data;
    var message = _defaultMessage(status);
    String? code;
    var fields = const <String, List<String>>{};

    if (body is Map) {
      final rawMessage = body['message']?.toString().trim();
      if (rawMessage != null && rawMessage.isNotEmpty) {
        message = rawMessage;
      }
      code = body['code']?.toString();
      fields = _parseErrors(body['errors']);
    }

    return ApiException(
      message: message,
      statusCode: status,
      code: code,
      fieldErrors: fields,
    );
  }

  static String _networkMessage(DioExceptionType type) {
    return switch (type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout =>
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      DioExceptionType.connectionError =>
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      DioExceptionType.cancel => 'Permintaan dibatalkan.',
      _ => 'Terjadi kesalahan jaringan. Silakan coba lagi.',
    };
  }

  static String _defaultMessage(int? status) {
    return switch (status) {
      400 => 'Permintaan tidak valid.',
      401 => 'Sesi Anda telah berakhir. Silakan masuk kembali.',
      403 => 'Anda tidak memiliki akses ke data ini.',
      404 => 'Data tidak ditemukan.',
      409 => 'Terjadi konflik data.',
      422 => 'Data yang dikirim tidak valid.',
      429 => 'Terlalu banyak permintaan. Silakan coba lagi nanti.',
      _ when status != null && status >= 500 =>
        'Terjadi kesalahan pada server. Silakan coba lagi.',
      _ => 'Terjadi kesalahan. Silakan coba lagi.',
    };
  }

  static Map<String, List<String>> _parseErrors(Object? raw) {
    if (raw is! Map) return const {};
    final result = <String, List<String>>{};
    for (final entry in raw.entries) {
      final key = entry.key.toString();
      final value = entry.value;
      if (value is List) {
        result[key] = value.map((item) => item.toString()).toList();
      } else if (value != null) {
        result[key] = [value.toString()];
      }
    }
    return result;
  }
}
