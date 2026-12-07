import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/server_config.dart';

/// Uygulamadaki tek API istemcisi. Sunucu adresi değişince yeniden oluşturulur.
final apiClientProvider = Provider<ApiClient>((ref) {
  final baseUrl = ref.watch(serverUrlProvider); // adres değişirse bu provider yeniden çalışır
  final client = ApiClient(baseUrl);
  ref.onDispose(client.close); // eski istemcinin bağlantılarını kapat
  return client;
});

class ApiClient {
  ApiClient(String baseUrl)
      : _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 5),  // sunucuya bağlanma süresi
    receiveTimeout: const Duration(seconds: 10), // yanıtın gelme süresi (fotoğraflar için biraz uzun)
  )) {
    if (kDebugMode) {
      // İstekleri Run penceresinde (⌘4) göster.
      // requestHeader: false → 10. adımda eklenecek Authorization (token) başlığı loga düşmesin.
      _dio.interceptors.add(LogInterceptor(
        requestHeader: false,
        responseHeader: false,
        responseBody: false,
        logPrint: (line) => debugPrint('[API] $line'),
      ));
    }
  }

  final Dio _dio;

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

  void close() => _dio.close(force: true);


  /// GET isteği atar ve ham byte'ları döndürür (örn. JPEG fotoğraf).
  Future<Uint8List> getBytes(String path) async {
    final response = await _dio.get<List<int>>(
      path,
      options: Options(responseType: ResponseType.bytes), // JSON değil, ham veri bekle
    );
    return Uint8List.fromList(response.data!);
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
        return 'Server error (${error.response?.statusCode}).';
      default:
        break;
    }
  }
  // Beklenmeyen hata: ayrıntı sadece debug'da görünsün
  return kDebugMode ? 'Unexpected error: $error' : 'Something went wrong.';
}
