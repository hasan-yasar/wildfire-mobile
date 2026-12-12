import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_refresher.dart';
import '../auth/token_storage.dart';
import '../config/server_config.dart';
import 'auth_interceptors.dart';

/// Uygulamadaki tek API istemcisi. Sunucu adresi değişince yeniden oluşturulur.
final apiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(serverUrlProvider); // adres değişirse bu provider yeniden çalışır
  final refresher = ref.watch(tokenRefresherProvider);
  final client = ApiClient(
    baseUrl,
    ref.read(accessTokenHolderProvider),
    refresh: refresher.refresh,
    onSessionExpired: () => ref.read(sessionExpiredProvider.notifier).signal(),
  );
  ref.onDispose(client.close); // eski istemcinin bağlantılarını kapat
  return client;
});

class ApiClient {
  ApiClient(
    String baseUrl,
    AccessTokenHolder accessToken, {
    required Future<RefreshResult> Function() refresh,
    required void Function() onSessionExpired,
  })  : _dio = Dio(_options(baseUrl)),
        _retryDio = Dio(_options(baseUrl)) {
    _dio.interceptors.addAll([
      AuthHeaderInterceptor(accessToken),         // her isteğe Bearer token
      AuthRetryInterceptor(                        // 401 → bir kez refresh → tekrar dene
        accessToken: accessToken,
        refresh: refresh,
        onSessionExpired: onSessionExpired,
        retryDio: _retryDio,
      ),
    ]);

    if (kDebugMode) {
      // İstekleri Run penceresinde (⌘4) göster.
      // Token'lar loga düşmesin:
      //   requestHeader: false → Authorization başlığı yazılmaz
      //   request: false       → options.extra yazılmaz (içinde gönderilen token var: auth_sent_token).
      //                          Adres (uri) yine de yazılır.
      for (final dio in [_dio, _retryDio]) {
        dio.interceptors.add(LogInterceptor(
          request: false,
          requestHeader: false,
          responseHeader: false,
          responseBody: false,
          logPrint: (line) => debugPrint('[API] $line'),
        ));
      }
    }
  }

  static BaseOptions _options(String baseUrl) => BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 5),  // sunucuya bağlanma süresi
        receiveTimeout: const Duration(seconds: 10), // yanıtın gelme süresi (fotoğraflar için biraz uzun)
      );

  final Dio _dio;
  final Dio _retryDio; // 401 sonrası tekrar denemeler (AuthRetryInterceptor)

  /// GET /api/ping → backend ayakta mı?
  Future<({String status, DateTime serverTime})> ping() async {
    final response = await _dio.get<Map<String, dynamic>>('/api/ping');
    final json = response.data!;
    return (
    status: json['status'] as String,
    serverTime: DateTime.parse(json['time'] as String).toLocal(), // UTC → telefonun saati
    );
  }

  /// GET isteği atar ve JSON nesnesini döndürür. Özellik sınıfları (örn. AlertApi) bunu kullanır.
  Future<Map<String, dynamic>> getJson(String path, {Map<String, dynamic>? query}) async {
    final response = await _dio.get<Map<String, dynamic>>(path, queryParameters: query);
    return response.data!;
  }

  /// GET isteği atar ve JSON dizisini döndürür (örn. GET /api/cameras → [ {...}, {...} ]).
  Future<List<dynamic>> getJsonList(String path) async {
    final response = await _dio.get<List<dynamic>>(path);
    return response.data!;
  }

  /// POST isteği atar (gövde JSON). Cevap gövdesi yoksa (204) null döner.
  Future<Map<String, dynamic>?> postJson(String path, Map<String, dynamic> body) async {
    final response = await _dio.post<Map<String, dynamic>>(path, data: body);
    return response.data;
  }

  /// PATCH isteği atar (gövde JSON) ve güncellenmiş nesneyi döndürür (örn. alarm durumu değişikliği).
  Future<Map<String, dynamic>> patchJson(String path, Map<String, dynamic> body) async {
    final response = await _dio.patch<Map<String, dynamic>>(path, data: body);
    return response.data!;
  }

  /// PUT isteği atar (gövde JSON). Cevap gövdesi beklenmez (204), örn. cihaz token'ı kaydı.
  Future<void> putJson(String path, Map<String, dynamic> body) async {
    await _dio.put<void>(path, data: body);
  }

  /// DELETE isteği atar (gövde JSON). Cevap gövdesi beklenmez (204), örn. çıkışta cihaz token'ını silme.
  Future<void> deleteJson(String path, Map<String, dynamic> body) async {
    await _dio.delete<void>(path, data: body);
  }

  /// GET isteği atar ve ham byte'ları döndürür (örn. JPEG fotoğraf).
  Future<Uint8List> getBytes(String path) async {
    final response = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes), // JSON değil, ham veri bekle
    );
    return Uint8List.fromList(response.data!);
  }

  /// GET isteği atar ve cevabı bitmesini beklemeden parça parça verir (örn. canlı MJPEG yayını).
  /// Bearer token ve 401 → refresh → tekrar dene diğer istekler gibi çalışır (bağlantı kurulurken).
  /// [cancelToken] iptal edilince ya da dönen akışa abonelik bırakılınca HTTP bağlantısı kapanır.
  Future<Stream<Uint8List>> getStream(String path, {CancelToken? cancelToken}) async {
    final response = await _dio.get<ResponseBody>(
      path,
      options: Options(responseType: ResponseType.stream), // gövdeyi biriktirme, geldikçe ver
      cancelToken: cancelToken,
    );
    return response.data!.stream;
  }

  void close() {
    _dio.close(force: true);
    _retryDio.close(force: true);
  }
}

/// Hataları kullanıcıya gösterilecek kısa İngilizce mesajlara çevirir.
String friendlyErrorMessage(Object error) {
  if (error is DioException) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'The server did not respond in time.';
      case DioExceptionType.connectionError:
        return 'Cannot reach the server. Check the address and your network.';
      case DioExceptionType.badResponse:
        // Backend her hatayı Problem Details olarak gönderiyor; "detail" kullanıcıya gösterilmek üzere yazıldı
        // (örn. "Invalid username or password", "Too many failed attempts, try again in 2 minutes").
        return problemDetail(error.response?.data) ?? 'Server error (${error.response?.statusCode}).';
      default:
        break;
    }
  }
  // Beklenmeyen hata: ayrıntı sadece debug'da görünsün
  return kDebugMode ? 'Unexpected error: $error' : 'Something went wrong.';
}

/// Problem Details gövdesinden "detail" alanını çıkarır. Gövde metin olarak gelmişse JSON'a çevirmeyi dener.
@visibleForTesting
String? problemDetail(Object? data) {
  var body = data;
  if (body is String) {
    try {
      body = jsonDecode(body);
    } on FormatException {
      return null;
    }
  }
  if (body is Map && body['detail'] is String) {
    return body['detail'] as String;
  }
  return null;
}
