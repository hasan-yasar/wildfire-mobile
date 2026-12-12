import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/token_refresher.dart';
import '../../core/auth/token_storage.dart';
import '../notifications/push_token_service.dart';
import 'auth_api.dart';

/// Oturum durumu. "sealed": alt sınıfları sadece bu dosyada tanımlanabilir →
/// switch ifadesinde ikisini de ele almazsak derleyici hata verir (unutma imkânı yok).
sealed class AuthState {
  const AuthState();
}

class SignedOut extends AuthState {
  const SignedOut({this.message});

  /// Giriş ekranında gösterilecek bilgi (örn. oturum süresi doldu). Normal çıkışta null.
  final String? message;
}

class SignedIn extends AuthState {
  const SignedIn({required this.username, required this.role, this.firstName, this.lastName});

  final String username;
  final String role; // "ADMIN" / "OPERATOR"
  final String? firstName; // 15. adımdan önce eklenen kullanıcılarda (admin, ali) null
  final String? lastName;

  bool get isAdmin => role == 'ADMIN';

  /// "Çağla Güneş"; adı yoksa kullanıcı adı
  String get displayName {
    final full = [firstName, lastName].whereType<String>().join(' ').trim();
    return full.isEmpty ? username : full;
  }
}

/// Uygulamanın oturum durumu. `AsyncValue<AuthState>`:
///   loading → açılışta kayıtlı token ile yenileme yapılıyor
///   data    → SignedIn / SignedOut
///   error   → sunucuya ulaşılamadı (açılışta)
final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

class AuthNotifier extends AsyncNotifier<AuthState> {
  /// Açılışta bir kez çalışır: telefonda refresh token varsa onunla yeni access token al.
  /// Böylece kullanıcı her açılışta şifre girmek zorunda kalmaz.
  @override
  Future<AuthState> build() async {
    // ApiClient "refresh token da reddedildi" sinyali verirse oturumu kapat (10.8)
    ref.listen(sessionExpiredProvider, (_, _) => _onSessionExpired());

    // Ağ hatasında DioException fırlar → AsyncError → hata ekranı + Retry (token SİLİNMEZ)
    final result = await ref.read(tokenRefresherProvider).refresh();
    return switch (result) {
      RefreshResult.refreshed => await _currentUser(),
      RefreshResult.rejected => const SignedOut(), // kayıtlı token yok ya da geçersiz → giriş ekranı
    };
  }

  /// Giriş ekranı çağırır. Hata fırlatırsa (yanlış şifre, 429, ağ) ekran kendisi gösterir;
  /// state değişmez, yani kullanıcı giriş ekranında kalır.
  Future<void> login(String username, String password) async {
    final tokens = await ref.read(authApiProvider).login(username, password);
    ref.read(accessTokenHolderProvider).value = tokens.accessToken;              // bellekte
    await ref.read(tokenStorageProvider).saveRefreshToken(tokens.refreshToken); // şifreli depoda
    state = AsyncData(await _currentUser());
  }

  /// Kayıt (15. adım), iki aşamalı: önce token'lar kaydedilir ve üretilen kullanıcı adı döner (ekran onu
  /// gösterir), sonra [finishSignIn] ile ana ekrana geçilir. Tek aşama olsaydı state değişince ana ekran
  /// hemen açılır, kayıt ekranı kullanıcı adını gösteremeden kaybolurdu.
  Future<String> register({
    required String firstName,
    required String lastName,
    required String inviteCode,
    required String password,
  }) async {
    final result = await ref.read(authApiProvider).register(
          firstName: firstName,
          lastName: lastName,
          inviteCode: inviteCode,
          password: password,
        );
    ref.read(accessTokenHolderProvider).value = result.tokens.accessToken;
    await ref.read(tokenStorageProvider).saveRefreshToken(result.tokens.refreshToken);
    return result.username;
  }

  /// Kayıttan sonra: oturum zaten açık (token'lar kayıtlı), ana ekrana geç
  Future<void> finishSignIn() async {
    state = AsyncData(await _currentUser());
  }

  /// Çıkış: önce telefondaki token'ları sil (internet olmasa bile çıkış gerçekleşsin),
  /// sonra sunucuya haber ver (oturum zinciri iptal edilsin). Sunucu hatası önemsiz.
  Future<void> logout() async {
    // Bu telefonun bildirim kaydını sil. Access token'ı silmeden ÖNCE: DELETE /api/devices giriş ister.
    // Sunucuya ulaşılamazsa en fazla birkaç saniye bekler ve devam eder (çıkış engellenmez).
    await ref.read(pushTokenServiceProvider).unregister();

    final storage = ref.read(tokenStorageProvider);
    final refreshToken = await storage.readRefreshToken();
    ref.read(accessTokenHolderProvider).value = null;
    await storage.clear();
    state = const AsyncData(SignedOut());

    if (refreshToken != null) {
      try {
        await ref.read(authApiProvider).logout(refreshToken);
      } catch (e) {
        debugPrint('[AUTH] Server logout failed (ignored): ${e.runtimeType}');
      }
    }
  }

  /// Uygulama kullanılırken refresh token da reddedildi (30 gün doldu, admin iptal etti, tekrar kullanım...).
  /// Token'ları TokenRefresher zaten sildi; biz sadece giriş ekranına geçip sebebini söylüyoruz.
  void _onSessionExpired() {
    if (state.value is SignedIn) {
      // Access token yok, sunucudan DELETE yapamayız. Token'ı telefonda geçersiz kılıyoruz:
      // backend bir sonraki gönderimde "UNREGISTERED" alıp satırı kendisi siler.
      unawaited(ref.read(pushTokenServiceProvider).forgetLocally());
      state = const AsyncData(SignedOut(message: 'Your session has expired. Please sign in again.'));
    }
  }

  /// Token'ın kime ait olduğunu sunucuya sorar (aynı zamanda token'ın çalıştığını doğrular).
  Future<SignedIn> _currentUser() async {
    final me = await ref.read(authApiProvider).me();
    return SignedIn(username: me.username, role: me.role, firstName: me.firstName, lastName: me.lastName);
  }
}
