import 'package:dio/dio.dart';

import '../auth/token_refresher.dart';
import '../auth/token_storage.dart';

/// login/refresh/logout'a token GÖNDERMİYORUZ. Spring, Authorization başlığı olan her isteği doğrulamaya
/// çalışır; süresi dolmuş bir access token'la "refresh" isteği atarsak, herkese açık adres olsa bile 401 alırdık.
bool isTokenEndpoint(String path) =>
    path == '/api/auth/login' || path == '/api/auth/refresh' || path == '/api/auth/logout';

/// İsteği gönderirken hangi token'ı kullandığımızı not ediyoruz (aşağıda, 401 gelince karşılaştırmak için)
const _sentTokenKey = 'auth_sent_token';

/// 1) Her isteğe `Authorization: Bearer <access token>` başlığını ekler. Normal (kuyruksuz) interceptor:
///    istekler birbirini beklemeden paralel gider.
class AuthHeaderInterceptor extends Interceptor {
  AuthHeaderInterceptor(this._accessToken);

  final AccessTokenHolder _accessToken;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _accessToken.value;
    if (token != null && !isTokenEndpoint(options.path)) {
      options.headers['Authorization'] = 'Bearer $token';
      options.extra[_sentTokenKey] = token;
    }
    handler.next(options);
  }
}

/// 2) 401 gelince BİR KEZ refresh yapıp isteği tekrarlar; kullanıcı hiçbir şey fark etmez.
///
/// QueuedInterceptor: hatalar SIRAYLA işlenir. Ana ekran açılırken özet + liste aynı anda 401 alırsa:
///   - 1. hata: refresh yapar (token A → B), isteğini B ile tekrarlar
///   - 2. hata: kuyrukta 1.'yi bekler; sonra "ben A ile göndermiştim, şimdiki token B" görür → refresh YAPMADAN B ile tekrarlar
/// (TokenRefresher'ın single-flight'ı ikinci bir güvence.)
class AuthRetryInterceptor extends QueuedInterceptor {
  // Dart 3.14: özel (_) alanlar da "this._x" ile doldurulabiliyor; dışarıdan ad "x" olarak görünür
  AuthRetryInterceptor({
    required this._accessToken,
    required this._refresh,
    required this._onSessionExpired,
    required this._retryDio,
  });

  final AccessTokenHolder _accessToken;
  final Future<RefreshResult> Function() _refresh;
  final void Function() _onSessionExpired;

  /// Tekrar denemeler AYRI bir Dio ile (bu interceptor olmadan) gönderilir. Aynı Dio ile gönderseydik,
  /// tekrar deneme de 401 alırsa onun hatası bu kuyruğun arkasına girer ve kendini bekleyen kuyruk kilitlenirdi.
  final Dio _retryDio;

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final sentToken = options.extra[_sentTokenKey] as String?;

    // Sadece: 401 + token'lı bir istek + token uç noktası değil. Diğer her hata olduğu gibi geçer.
    if (err.response?.statusCode != 401 || sentToken == null || isTokenEndpoint(options.path)) {
      return handler.next(err);
    }

    // Biz kuyrukta beklerken başka bir istek token'ı zaten yenilediyse tekrar refresh yapmaya gerek yok
    if (_accessToken.value == null || _accessToken.value == sentToken) {
      final RefreshResult result;
      try {
        result = await _refresh();
      } catch (_) {
        return handler.next(err); // ağ hatası: orijinal 401'i ilet (oturum KAPANMAZ)
      }
      if (result == RefreshResult.rejected) {
        _onSessionExpired(); // refresh token da geçersiz → giriş ekranı
        return handler.next(err);
      }
    }

    final newToken = _accessToken.value;
    if (newToken == null) {
      return handler.next(err);
    }

    try {
      final retry = options.copyWith(headers: {...options.headers, 'Authorization': 'Bearer $newToken'});
      final response = await _retryDio.fetch<dynamic>(retry);
      handler.resolve(response); // ekran sanki ilk istek başarılı olmuş gibi cevabı alır
    } on DioException catch (e) {
      handler.next(e); // tekrar deneme de başarısızsa (örn. 403, 404) o hatayı ilet
    }
  }
}
