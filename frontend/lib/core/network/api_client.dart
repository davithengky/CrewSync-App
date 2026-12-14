import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../features/auth/data/auth_provider.dart';
import '../storage/secure_storage_service.dart';
import '../utils/json.dart';
import 'api_exception.dart';
import 'mock/mock_server.dart';

class ApiResult {
  final dynamic data;
  final Map<String, dynamic> meta;
  final String? message;
  const ApiResult(this.data, this.meta, this.message);
  Map<String, dynamic> get map => asMap(data);
  List<dynamic> get list => asList(data);
}

class ApiClient {
  final Dio dio;
  ApiClient(this.dio);

  Future<ApiResult> _send(String method, String path,
      {Map<String, dynamic>? query, dynamic body}) async {
    try {
      final q = <String, dynamic>{...?query}..removeWhere((k, v) => v == null || '$v'.isEmpty);
      final r = await dio.request(path,
          data: body, queryParameters: q, options: Options(method: method));
      final d = r.data;
      if (d is Map) return ApiResult(d['data'], asMap(d['meta']), d['message']?.toString());
      return const ApiResult(null, {}, null);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ApiResult> get(String path, {Map<String, dynamic>? query}) => _send('GET', path, query: query);
  Future<ApiResult> post(String path, {dynamic body}) => _send('POST', path, body: body);
  Future<ApiResult> put(String path, {dynamic body}) => _send('PUT', path, body: body);
  Future<ApiResult> delete(String path) => _send('DELETE', path);
}

class AuthInterceptor extends Interceptor {
  final SecureStorageService storage;
  final void Function() onUnauthorized;
  AuthInterceptor(this.storage, this.onUnauthorized);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await storage.readToken();
    if (token != null) options.headers['Authorization'] = 'Bearer $token';
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (err.response?.statusCode == 401 && !err.requestOptions.path.endsWith('/auth/login')) {
      onUnauthorized();
    }
    handler.next(err);
  }
}

final Provider<Dio> dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(
    baseUrl: AppConfig.baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 25),
    headers: {'Accept': 'application/json'},
    contentType: null,
  ));
  dio.interceptors.add(AuthInterceptor(
    ref.read(secureStorageProvider),
    () => ref.read(authProvider.notifier).forceLogout(),
  ));
  if (AppConfig.useMockApi) {
    dio.interceptors.add(MockApiInterceptor());
  } else if (kDebugMode) {
    dio.interceptors.add(LogInterceptor(requestBody: false, responseBody: false));
  }
  return dio;
});

final Provider<ApiClient> apiProvider = Provider<ApiClient>((ref) => ApiClient(ref.watch(dioProvider)));
