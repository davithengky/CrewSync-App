import 'dart:typed_data';

import 'package:crewsync/core/network/api_endpoints.dart';
import 'package:crewsync/core/network/api_interceptor.dart';
import 'package:crewsync/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Adapter that always answers with a fixed status code.
class _StatusAdapter implements HttpClientAdapter {
  _StatusAdapter(this.statusCode);

  final int statusCode;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return ResponseBody.fromString(
      '{"message":"Unauthorized"}',
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('onRequest', () {
    test('attaches the bearer token when one is stored', () async {
      final interceptor = ApiInterceptor(
        tokenStorage: InMemoryTokenStorage('token-123'),
      );
      final options = RequestOptions(path: ApiEndpoints.me);

      await interceptor.onRequest(options, RequestInterceptorHandler());

      expect(options.headers['Authorization'], 'Bearer token-123');
    });

    test('does not attach a header when the token is absent', () async {
      final interceptor = ApiInterceptor(tokenStorage: InMemoryTokenStorage());
      final options = RequestOptions(path: ApiEndpoints.me);

      await interceptor.onRequest(options, RequestInterceptorHandler());

      expect(options.headers.containsKey('Authorization'), isFalse);
    });
  });

  group('onError', () {
    Future<int> send(String path, {int status = 401}) async {
      var expired = 0;
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:8000/api/v1'))
        ..httpClientAdapter = _StatusAdapter(status)
        ..interceptors.add(
          ApiInterceptor(
            tokenStorage: InMemoryTokenStorage('token-123'),
            onUnauthorized: () => expired++,
          ),
        );

      await expectLater(dio.get<dynamic>(path), throwsA(isA<DioException>()));
      return expired;
    }

    test('broadcasts an expired session on a protected 401', () async {
      expect(await send(ApiEndpoints.me), 1);
    });

    test('ignores 401 responses from the login endpoint', () async {
      expect(await send(ApiEndpoints.login), 0);
    });

    test('ignores non-401 errors', () async {
      expect(await send(ApiEndpoints.me, status: 500), 0);
    });
  });
}
