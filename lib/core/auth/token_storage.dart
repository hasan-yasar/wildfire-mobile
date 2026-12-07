import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => TokenStorage(const FlutterSecureStorage()),
);

/// Refresh token'ı telefonda kalıcı ve şifreli saklar.
/// Android'de anahtar Keystore'da durur (donanım destekli); dosyayı kopyalayan biri içeriği okuyamaz.
/// shared_preferences ise düz metin bir XML dosyasıdır → token için uygun değil.
class TokenStorage {
  TokenStorage(this._storage);

  final FlutterSecureStorage _storage;
  static const _refreshTokenKey = 'refresh_token';

  Future<String?> readRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<void> saveRefreshToken(String token) => _storage.write(key: _refreshTokenKey, value: token);

  Future<void> clear() => _storage.delete(key: _refreshTokenKey);
}

/// Access token SADECE bellekte (Hasan'ın kararı): uygulama kapanınca kaybolur, açılışta refresh ile yenisi alınır.
/// Basit bir kutu: AuthNotifier yazar, ApiClient her istekte okur.
final accessTokenHolderProvider = Provider<AccessTokenHolder>((ref) => AccessTokenHolder());

class AccessTokenHolder {
  String? value;
}
