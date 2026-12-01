import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// main() içinde bir kez yüklenip ProviderScope'a verilir (override).
/// Override edilmezse uygulama açılışta net bir hatayla durur.
final sharedPreferencesProvider = Provider<SharedPreferences>(
      (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden in main()'),
);

/// Backend adresi. Değişince onu watch eden her şey (API istemcisi, ekranlar) güncellenir.
final serverUrlProvider =
NotifierProvider<ServerUrlNotifier, String>(ServerUrlNotifier.new);

class ServerUrlNotifier extends Notifier<String> {
  static const _prefsKey = 'server_url';

  // Derleme sırasında verilebilir: --dart-define=API_BASE_URL=http://192.168.1.111:8080
  // Verilmezse localhost (adb reverse ile USB üzerinden çalışır).
  static const _defaultUrl =
  String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:8080');

  // İlk değer: önce telefonda kayıtlı adres, yoksa varsayılan
  @override
  String build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return prefs.getString(_prefsKey) ?? _defaultUrl;
  }

  /// Adresi doğrular, telefona kaydeder ve state'i günceller.
  /// Geçersizse FormatException fırlatır (mesajı ekranda gösterilecek).
  Future<void> save(String input) async {
    final url = normalizeServerUrl(input);
    await ref.read(sharedPreferencesProvider).setString(_prefsKey, url);
    state = url; // ← bu satır, watch eden herkesi tetikler
  }
}

/// Kullanıcının yazdığı adresi kontrol eder ve sade bir biçime getirir.
String normalizeServerUrl(String input) {
  var text = input.trim();
  while (text.endsWith('/')) {
    text = text.substring(0, text.length - 1); // "…:8080/" → "…:8080"
  }

  final uri = Uri.tryParse(text);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw const FormatException('Enter a full address, e.g. http://192.168.1.111:8080');
  }

  // Güvenlik: release derlemede sadece HTTPS (şifreler şifresiz bağlantıdan gitmesin).
  // Debug'da HTTP de serbest (geliştirme backend'i).
  final allowed = kReleaseMode ? const {'https'} : const {'http', 'https'};
  if (!allowed.contains(uri.scheme)) {
    throw FormatException(kReleaseMode
        ? 'Only https:// addresses are allowed'
        : 'Address must start with http:// or https://');
  }

  // Adreste kullanıcı adı/şifre (http://user:pass@host), sorgu (?…) ya da # olmasın
  if (uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment) {
    throw const FormatException('Address must not contain credentials, ? or #');
  }
  return text;
}