import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/token_storage.dart';
import 'auth_api.dart';

/// Oturum durumu. "sealed": alt sınıfları sadece bu dosyada tanımlanabilir →
/// switch ifadesinde ikisini de ele almazsak derleyici hata verir (unutma imkânı yok).
sealed class AuthState {
  const AuthState();
}

class SignedOut extends AuthState {
  const SignedOut();
}

class SignedIn extends AuthState {
  const SignedIn({required this.username, required this.role});

  final String username;
  final String role; // "ADMIN" / "OPERATOR"

  bool get isAdmin => role == 'ADMIN';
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
    final storage = ref.read(tokenStorageProvider);
    final stored = await storage.readRefreshToken();
    if (stored == null) {
      return const SignedOut();
    }
    try {
      final tokens = await ref.read(authApiProvider).refresh(stored);
      return await _startSession(tokens);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Token süresi dolmuş, iptal edilmiş ya da tekrar kullanılmış → giriş ekranı
        await storage.clear();
        return const SignedOut();
      }
      // Ağ hatası: token'ı SİLME (sunucu geri gelince hâlâ geçerli). Hata ekranı + "Retry" gösterilecek.
      rethrow;
    }
  }

  /// Giriş ekranı çağırır. Hata fırlatırsa (yanlış şifre, 429, ağ) ekran kendisi gösterir;
  /// state değişmez, yani kullanıcı giriş ekranında kalır.
  Future<void> login(String username, String password) async {
    final tokens = await ref.read(authApiProvider).login(username, password);
    final session = await _startSession(tokens);
    state = AsyncData(session);
  }

  /// Çıkış: önce telefondaki token'ları sil (internet olmasa bile çıkış gerçekleşsin),
  /// sonra sunucuya haber ver (oturum zinciri iptal edilsin). Sunucu hatası önemsiz.
  Future<void> logout() async {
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

  /// Token'ları yerleştirir ve kim olduğumuzu sunucuya sorar.
  Future<SignedIn> _startSession(TokenPair tokens) async {
    ref.read(accessTokenHolderProvider).value = tokens.accessToken;   // bellekte
    await ref.read(tokenStorageProvider).saveRefreshToken(tokens.refreshToken); // şifreli depoda
    final me = await ref.read(authApiProvider).me();
    return SignedIn(username: me.username, role: me.role);
  }
}
