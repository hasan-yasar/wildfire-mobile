import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/core/api/auth_interceptors.dart';
import 'package:wildfire/core/auth/token_refresher.dart';
import 'package:wildfire/core/auth/token_storage.dart';

/// Sahte sunucu: sadece "Bearer new" token'ını kabul eder, diğerlerine 401 döner. Gelen istekleri sayar.
class FakeServer implements HttpClientAdapter {
  final requests = <String>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final auth = options.headers['Authorization'] as String?;
    requests.add('${options.path} $auth');
    await Future<void>.delayed(const Duration(milliseconds: 10)); // istekler gerçekten üst üste binsin
    final ok = auth == 'Bearer new';
    return ResponseBody.fromString(
      jsonEncode(ok ? {'ok': true} : {'status': 401, 'detail': 'Invalid or expired access token'}),
      ok ? 200 : 401,
      headers: {Headers.contentTypeHeader: [Headers.jsonContentType]},
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late FakeServer server;
  late AccessTokenHolder token;
  late int refreshCalls;
  late int expiredSignals;

  Dio buildDio({required RefreshResult refreshResult}) {
    final retryDio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = server;
    return Dio(BaseOptions(baseUrl: 'http://test'))
      ..httpClientAdapter = server
      ..interceptors.addAll([
        AuthHeaderInterceptor(token),
        AuthRetryInterceptor(
          accessToken: token,
          refresh: () async {
            refreshCalls++;
            await Future<void>.delayed(const Duration(milliseconds: 20));
            if (refreshResult == RefreshResult.refreshed) token.value = 'new';
            return refreshResult;
          },
          onSessionExpired: () => expiredSignals++,
          retryDio: retryDio,
        ),
      ]);
  }

  setUp(() {
    server = FakeServer();
    token = AccessTokenHolder()..value = 'old'; // süresi dolmuş token
    refreshCalls = 0;
    expiredSignals = 0;
  });

  test('three parallel 401s cause exactly ONE refresh, then all requests succeed', () async {
    final dio = buildDio(refreshResult: RefreshResult.refreshed);

    final responses = await Future.wait([
      dio.get<dynamic>('/api/alerts/summary'),
      dio.get<dynamic>('/api/alerts'),
      dio.get<dynamic>('/api/alerts/6'),
    ]);

    expect(responses.map((r) => r.statusCode), [200, 200, 200]);
    expect(refreshCalls, 1);
    expect(expiredSignals, 0);
  });

  test('rejected refresh signals session expiry and passes the 401 on', () async {
    final dio = buildDio(refreshResult: RefreshResult.rejected);

    await expectLater(
      dio.get<dynamic>('/api/alerts'),
      throwsA(isA<DioException>().having((e) => e.response?.statusCode, 'status', 401)),
    );
    expect(refreshCalls, 1);
    expect(expiredSignals, 1);
  });

  test('token endpoints never get a Bearer header and never trigger a refresh', () async {
    final dio = buildDio(refreshResult: RefreshResult.refreshed);

    await expectLater(dio.post<dynamic>('/api/auth/login'), throwsA(isA<DioException>()));
    expect(server.requests, ['/api/auth/login null']);
    expect(refreshCalls, 0);
  });
}
