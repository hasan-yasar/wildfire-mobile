import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/server_config.dart';
import 'token_storage.dart';

enum RefreshResult {
  refreshed, // yeni access + refresh token alındı
  rejected,  // sunucu reddetti (süresi dolmuş/iptal/tekrar kullanım) ya da kayıtlı token yok → tekrar giriş gerekli
}

final tokenRefresherProvider = Provider<TokenRefresher>((ref) {
  final refresher = TokenRefresher(
    ref.watch(serverUrlProvider),
    ref.read(tokenStorageProvider),
    ref.read(accessTokenHolderProvider),
  );
  ref.onDispose(refresher.close);
  return refresher;
});

/// Refresh token ile yeni access token alır. Hem açılışta (AuthNotifier) hem 401 gelince (ApiClient) kullanılır.
///
/// "Single-flight": aynı anda birden çok yerden refresh istenirse SADECE BİR istek gider, diğerleri onun
/// sonucunu bekler. Bu kritik: backend rotasyon yapıyor. Aynı refresh token'la iki istek gitseydi ikincisi
/// "tekrar kullanım" sayılır ve backend bütün oturumu iptal ederdi (10.3) → kullanıcı sebepsiz yere çıkış yapmış olurdu.
class TokenRefresher {
  TokenRefresher(String baseUrl, this._storage, this._accessToken)
      // Kendi Dio'su: ApiClient'ın interceptor'larından geçmesin (refresh'in 401'i tekrar refresh tetiklemesin)
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 10),
        ));

  final Dio _dio;
  final TokenStorage _storage;
  final AccessTokenHolder _accessToken;
  Future<RefreshResult>? _inFlight; // şu an süren refresh (varsa)

  /// Ağ hatasında DioException fırlatır (token'lar SİLİNMEZ; sunucu gelince tekrar denenebilir).
  Future<RefreshResult> refresh() {
    return _inFlight ??= _refresh().whenComplete(() => _inFlight = null);
  }

  Future<RefreshResult> _refresh() async {
    final stored = await _storage.readRefreshToken();
    if (stored == null) {
      _accessToken.value = null;
      return RefreshResult.rejected;
    }
    try {
      final response = await _dio.post<Map<String, dynamic>>('/api/auth/refresh', data: {'refreshToken': stored});
      final json = response.data!;
      _accessToken.value = json['accessToken'] as String;
      await _storage.saveRefreshToken(json['refreshToken'] as String); // rotasyon: eskisi artık geçersiz
      debugPrint('[AUTH] Access token refreshed');
      return RefreshResult.refreshed;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        _accessToken.value = null;
        await _storage.clear();
        debugPrint('[AUTH] Refresh token rejected, signing out');
        return RefreshResult.rejected;
      }
      rethrow;
    }
  }

  void close() => _dio.close(force: true);
}

/// "Oturum bitti" sinyali. ApiClient (core) AuthNotifier'ı (features) doğrudan tanımıyor — bağımlılık hep
/// features → core yönünde. Bu yüzden core bir sinyal verir, AuthNotifier onu dinler (ref.listen).
final sessionExpiredProvider = NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void signal() => state++; // değer önemli değil; değişmesi dinleyenleri tetikler
}
