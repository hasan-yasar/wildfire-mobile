import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import 'admin_models.dart';

final adminApiProvider = Provider<AdminApi>((ref) => AdminApi(ref.watch(apiClientProvider)));

/// Kullanıcı listesi (Users ekranı açıkken yaşar; değişiklikten sonra invalidate edilir)
final usersProvider = FutureProvider.autoDispose<List<AppUser>>((ref) => ref.watch(adminApiProvider).users());

/// Son 30 günün davet kodları
final invitesProvider = FutureProvider.autoDispose<List<Invite>>((ref) => ref.watch(adminApiProvider).invites());

/// Sadece ADMIN'in kullandığı uç noktalar (/api/users, /api/invites). Yetkiyi backend kontrol ediyor;
/// ekranı gizlemek sadece kolaylık (OPERATOR çağırsa 403 alır).
class AdminApi {
  AdminApi(this._client);

  final ApiClient _client;

  Future<List<AppUser>> users() async =>
      [for (final u in await _client.getJsonList('/api/users')) AppUser.fromJson(u as Map<String, dynamic>)];

  /// PATCH /api/users/{id} {"enabled": false} → kapatılan kullanıcı hemen düşer (backend 15.2)
  Future<AppUser> setEnabled(int id, bool enabled) async =>
      AppUser.fromJson(await _client.patchJson('/api/users/$id', {'enabled': enabled}));

  /// DELETE /api/users/{id} → 204 (kalıcı)
  Future<void> deleteUser(int id) => _client.deleteJson('/api/users/$id', const {});

  Future<List<Invite>> invites() async =>
      [for (final i in await _client.getJsonList('/api/invites')) Invite.fromJson(i as Map<String, dynamic>)];

  /// POST /api/invites {"role": "OPERATOR"} → 201, tam kod
  Future<CreatedInvite> createInvite(String role) async =>
      CreatedInvite.fromJson((await _client.postJson('/api/invites', {'role': role}))!);

  /// DELETE /api/invites/{id} → 204 (iptal)
  Future<void> revokeInvite(int id) => _client.deleteJson('/api/invites/$id', const {});
}
