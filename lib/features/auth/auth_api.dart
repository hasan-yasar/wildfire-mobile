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

  /// POST /api/auth/refresh → yeni access + YENİ refresh token (eskisi artık geçersiz)
  Future<TokenPair> refresh(String refreshToken) async {
    final json = await _client.postJson('/api/auth/refresh', {'refreshToken': refreshToken});
    return TokenPair.fromJson(json!);
  }

  /// POST /api/auth/logout → 204
  Future<void> logout(String refreshToken) async {
    await _client.postJson('/api/auth/logout', {'refreshToken': refreshToken});
  }

  /// GET /api/auth/me → token kime ait
  Future<({String username, String role})> me() async {
    final json = await _client.getJson('/api/auth/me');
    return (username: json['username'] as String, role: json['role'] as String);
  }
}
