import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/env.dart';
import '../../shared/providers/session_events.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'api_interceptor.dart';

/// Centralized HTTP client around Dio.
///
/// Every request unwraps the standard API envelope and converts network
/// failures into [ApiException].
class DioClient {
  DioClient(this._dio);

  final Dio _dio;

  Dio get raw => _dio;

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? query,
    required T Function(Object? data) parser,
  }) {
    return _send(() => _dio.get<dynamic>(path, queryParameters: query), parser);
  }

  Future<T> post<T>(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
    required T Function(Object? data) parser,
  }) {
    return _send(
      () => _dio.post<dynamic>(path, data: body, queryParameters: query),
      parser,
    );
  }

  Future<T> put<T>(
    String path, {
    Object? body,
    required T Function(Object? data) parser,
  }) {
    return _send(() => _dio.put<dynamic>(path, data: body), parser);
  }

  Future<T> delete<T>(
    String path, {
    Object? body,
    required T Function(Object? data) parser,
  }) {
    return _send(() => _dio.delete<dynamic>(path, data: body), parser);
  }

  Future<void> postVoid(String path, {Object? body}) {
    return post<void>(path, body: body, parser: (_) {});
  }

  Future<void> putVoid(String path, {Object? body}) {
    return put<void>(path, body: body, parser: (_) {});
  }

  Future<T> _send<T>(
    Future<Response<dynamic>> Function() request,
    T Function(Object? data) parser,
  ) async {
    try {
      final response = await request();
      final body = response.data;

      if (body is Map && body['success'] == false) {
        throw ApiException(
          message: body['message']?.toString() ?? 'Terjadi kesalahan.',
          statusCode: response.statusCode,
          code: body['code']?.toString(),
        );
      }

      final data = body is Map && body.containsKey('data')
          ? body['data']
          : body;
      return parser(data);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final dioClientProvider = Provider<DioClient>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: Env.apiBaseUrl,
      connectTimeout: Env.connectTimeout,
      receiveTimeout: Env.receiveTimeout,
      headers: const {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ),
  );

  dio.interceptors.add(
    ApiInterceptor(
      tokenStorage: ref.watch(tokenStorageProvider),
      onUnauthorized: ref.watch(sessionEventsProvider).notifyExpired,
    ),
  );

  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: false,
        requestBody: false,
        responseHeader: false,
        responseBody: false,
        error: true,
      ),
    );
  }

  return DioClient(dio);
});
