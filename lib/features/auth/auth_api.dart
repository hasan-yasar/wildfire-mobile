import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';

final authApiProvider = Provider<AuthApi>((ref) => AuthApi(ref.watch(apiClientProvider)));

/// Giriş/yenileme cevabı (backend: TokenResponse)
class TokenPair {
  const TokenPair({required this.accessToken, required this.refreshToken, required this.expiresIn});

  final String accessToken;
  final String refreshToken;
  final int expiresIn; // saniye

  factory TokenPair.fromJson(Map<String, dynamic> json) => TokenPair(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        expiresIn: json['expiresIn'] as int,
      );

  // Token'lar yanlışlıkla loga/hata mesajına düşmesin
  @override
  String toString() => 'TokenPair(expiresIn: $expiresIn, tokens: ***)';
}

/// Backend'in /api/auth uç noktaları
class AuthApi {
  AuthApi(this._client);

  final ApiClient _client;

  /// POST /api/auth/login
  Future<TokenPair> login(String username, String password) async {
    final json = await _client.postJson('/api/auth/login', {'username': username, 'password': password});
    return TokenPair.fromJson(json!);
  }

  /// POST /api/auth/logout → 204
  Future<void> logout(String refreshToken) async {
    await _client.postJson('/api/auth/logout', {'refreshToken': refreshToken});
  }

  /// POST /api/auth/register (15. adım) → üretilen kullanıcı adı + giriş token'ları.
  /// Rol gönderilmez: davet kodundan gelir. Hatalar: 400 (geçersiz kod / alanlar), 429 (çok deneme).
  Future<({String username, TokenPair tokens})> register({
    required String firstName,
    required String lastName,
    required String inviteCode,
    required String password,
  }) async {
    final json = await _client.postJson('/api/auth/register', {
      'firstName': firstName,
      'lastName': lastName,
      'inviteCode': inviteCode,
      'password': password,
    });
    return (username: json!['username'] as String, tokens: TokenPair.fromJson(json));
  }

  /// GET /api/auth/me → token kime ait (ad soyad eski kullanıcılarda null)
  Future<({String username, String role, String? firstName, String? lastName})> me() async {
    final json = await _client.getJson('/api/auth/me');
    return (
      username: json['username'] as String,
      role: json['role'] as String,
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
    );
  }
}
