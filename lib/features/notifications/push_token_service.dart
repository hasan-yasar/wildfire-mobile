import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';

/// FirebaseMessaging'i provider'dan alıyoruz (doğrudan FirebaseMessaging.instance değil):
/// testlerde sahtesiyle değiştirebilmek için (Spring'de bir bean'i @MockBean ile değiştirmek gibi).
final firebaseMessagingProvider = Provider<FirebaseMessaging>((ref) => FirebaseMessaging.instance);

final pushTokenServiceProvider = Provider<PushTokenService>(
  (ref) => PushTokenService(ref.watch(apiClientProvider), ref.watch(firebaseMessagingProvider)),
);

/// Giriş yapılmışken (HomeScreen açıkken) çalışır: token'ı backend'e kaydeder ve FCM token'ı
/// değiştirirse yenisini de kaydeder. HomeScreen kapanınca (çıkış) autoDispose → ref.onDispose
/// aboneliği kapatır. Spring benzetmesi: ömrü ekrana bağlı bir bean'in @PostConstruct/@PreDestroy'u.
final pushRegistrationProvider = FutureProvider.autoDispose<void>((ref) async {
  final service = ref.watch(pushTokenServiceProvider);

  final subscription = service.onTokenRefresh.listen((token) {
    // Hata olursa sadece logla; bir sonraki açılışta tekrar denenir
    service.register(token).catchError((Object e) {
      debugPrint('[PUSH] Re-registering refreshed token failed: ${e.runtimeType}');
    });
  });
  ref.onDispose(subscription.cancel);

  await service.register();
});

/// Bu telefonun FCM token'ını backend'e kaydeder / siler.
///
/// Not (deprecated uyarıları): firebase_messaging 17, token yerine yeni "FID direct-send" API'sini
/// (register/onRegistered) öneriyor. Ama backend'deki Firebase Admin SDK (9.9.0) sadece klasik
/// registration token'a gönderebiliyor (Message.setToken). Klasik API hâlâ çalışıyor; backend FID'yi
/// destekleyene kadar bilerek onu kullanıyoruz.
class PushTokenService {
  PushTokenService(this._client, this._messaging);

  final ApiClient _client;
  final FirebaseMessaging _messaging;

  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  /// PUT /api/devices. Token verilmezse FCM'den alınır (ilk seferde Google'a sorar, sonra önbellekte).
  /// Backend upsert yaptığı için her açılışta tekrar göndermek zararsız (idempotent).
  Future<void> register([String? token]) async {
    // ignore: deprecated_member_use
    final value = token ?? await _messaging.getToken();
    if (value == null) {
      debugPrint('[PUSH] No FCM token available');
      return;
    }
    await _client.putJson('/api/devices', {'token': value});
    // Token'ın tamamını loglamıyoruz; hangi cihaz olduğunu ayırt etmeye ilk 8 karakter yeter
    debugPrint('[PUSH] Device token ${value.substring(0, 8)}… registered');
  }

  /// Çıkışta çağrılır, access token silinmeden ÖNCE (DELETE /api/devices giriş ister).
  /// Sunucuya ulaşılamasa bile çıkış engellenmemeli: hata yutulur, süre sınırlıdır.
  /// Ardından token telefonda da geçersiz kılınır (forgetLocally) → sunucuda kalmış olsa bile
  /// backend'in bir sonraki gönderimi "UNREGISTERED" alır ve satırı kendisi siler (11.3).
  Future<void> unregister() async {
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) {
        await _client
            .deleteJson('/api/devices', {'token': token})
            .timeout(const Duration(seconds: 3));
        debugPrint('[PUSH] Device token unregistered');
      }
    } catch (e) {
      debugPrint('[PUSH] Server unregister failed (ignored): ${e.runtimeType}');
    }
    await forgetLocally();
  }

  /// Telefondaki FCM token'ını sil: bu adrese artık bildirim teslim edilmez.
  /// Bir sonraki girişte getToken() YENİ bir token üretir ve o kaydedilir.
  Future<void> forgetLocally() async {
    try {
      // ignore: deprecated_member_use
      await _messaging.deleteToken().timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('[PUSH] Deleting local FCM token failed (ignored): ${e.runtimeType}');
    }
  }
}
