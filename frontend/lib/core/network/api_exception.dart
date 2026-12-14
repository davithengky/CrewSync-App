import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final Map<String, List<String>> errors;
  final String? code;
  final bool isOffline;

  const ApiException(this.message,
      {this.statusCode, this.errors = const {}, this.code, this.isOffline = false});

  String? firstError(String key) => errors[key]?.isNotEmpty == true ? errors[key]!.first : null;
  bool get isValidation => statusCode == 422;

  factory ApiException.fromDio(DioException e) {
    final res = e.response;
    if (res == null) {
      final offline = e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout;
      return ApiException(
        offline
            ? 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda lalu coba lagi.'
            : 'Terjadi gangguan jaringan. Silakan coba lagi.',
        isOffline: offline,
      );
    }
    final data = res.data;
    String? msg;
    String? code;
    final errs = <String, List<String>>{};
    if (data is Map) {
      msg = data['message']?.toString();
      code = data['code']?.toString();
      final er = data['errors'];
      if (er is Map) {
        er.forEach((k, v) {
          errs[k.toString()] = v is List ? v.map((x) => x.toString()).toList() : [v.toString()];
        });
      }
    }
    final sc = res.statusCode ?? 0;
    msg ??= sc == 401
        ? 'Sesi Anda berakhir. Silakan login kembali.'
        : sc == 403
            ? 'Anda tidak memiliki akses ke data ini.'
            : sc == 404
                ? 'Data tidak ditemukan.'
                : sc == 429
                    ? 'Terlalu banyak percobaan. Coba lagi beberapa saat.'
                    : sc >= 500
                        ? 'Server sedang bermasalah. Coba lagi nanti.'
                        : 'Permintaan gagal diproses.';
    return ApiException(msg, statusCode: sc, errors: errs, code: code);
  }

  @override
  String toString() => message;
}

String errorMessage(Object e) =>
    e is ApiException ? e.message : 'Terjadi kesalahan tak terduga. Silakan coba lagi.';
