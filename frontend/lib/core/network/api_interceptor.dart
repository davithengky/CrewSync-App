import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../storage/token_storage.dart';
import 'api_endpoints.dart';

/// Attaches the stored Sanctum token and broadcasts unauthorized responses.
class ApiInterceptor extends Interceptor {
  ApiInterceptor({required this.tokenStorage, this.onUnauthorized});

  final TokenStorage tokenStorage;
  final VoidCallback? onUnauthorized;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (_) {
      // A storage failure must not block the request; the backend will
      // answer with 401 when authentication is actually required.
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final isLoginRequest = err.requestOptions.path.endsWith(ApiEndpoints.login);
    if (err.response?.statusCode == 401 && !isLoginRequest) {
      onUnauthorized?.call();
    }
    handler.next(err);
  }
}
