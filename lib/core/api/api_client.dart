import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/token_storage.dart';
import '../config/server_config.dart';

/// Uygulamadaki tek API istemcisi. Sunucu adresi değişince yeniden oluşturulur.
final apiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(serverUrlProvider); // adres değişirse bu provider yeniden çalışır
  final client = ApiClient(baseUrl, ref.read(accessTokenHolderProvider));
  ref.onDispose(client.close); // eski istemcinin bağlantılarını kapat
  return client;
});

class ApiClient {
  ApiClient(String baseUrl, this._accessToken)
      : _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 5),  // sunucuya bağlanma süresi
    receiveTimeout: const Duration(seconds: 10), // yanıtın gelme süresi (fotoğraflar için biraz uzun)
  )) {
    // Her isteğe "Authorization: Bearer <access token>" ekle (token varsa).
    // 10.8'de buraya 401 gelince refresh yapan mantık eklenecek.
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = _accessToken.value;
        if (token != null && !_isTokenEndpoint(options.path)) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));

    if (kDebugMode) {
      // İstekleri Run penceresinde (⌘4) göster.
      // requestHeader: false → Authorization (token) başlığı loga düşmesin.
      _dio.interceptors.add(LogInterceptor(
        requestHeader: false,
        responseHeader: false,
        responseBody: false,
        logPrint: (line) => debugPrint('[API] $line'),
      ));
    }
  }

  final Dio _dio;
  final AccessTokenHolder _accessToken;

  /// login/refresh/logout'a token GÖNDERMİYORUZ. Spring, Authorization başlığı olan her isteği doğrulamaya
  /// çalışır; süresi dolmuş bir access token'la "refresh" isteği atarsak, herkese açık adres olsa bile 401 alırdık.
  static bool _isTokenEndpoint(String path) =>
      path == '/api/auth/login' || path == '/api/auth/refresh' || path == '/api/auth/logout';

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

  /// POST isteği atar (gövde JSON). Cevap gövdesi yoksa (204) null döner.
  Future<Map<String, dynamic>?> postJson(String path, Map<String, dynamic> body) async {
    final response = await _dio.post<Map<String, dynamic>>(path, data: body);
    return response.data;
  }

  /// GET isteği atar ve ham byte'ları döndürür (örn. JPEG fotoğraf).
  Future<Uint8List> getBytes(String path) async {
    final response = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes), // JSON değil, ham veri bekle
    );
    return Uint8List.fromList(response.data!);
  }

  void close() => _dio.close(force: true);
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
