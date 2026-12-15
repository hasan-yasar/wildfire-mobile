import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/page_response.dart';
import 'alert_models.dart';

import 'dart:typed_data';

/// ApiClient'ı watch ediyor: sunucu adresi değişince AlertApi de yeniden oluşur.
final alertApiProvider = Provider<AlertApi>((ref) => AlertApi(ref.watch(apiClientProvider)));

/// Backend'in /api/alerts uç noktaları
class AlertApi {
  AlertApi(this._client);

  final ApiClient _client;

  /// GET /api/alerts?status=NEW&page=0&size=20 (en yeni üstte)
  Future<PageResponse<Alert>> list({AlertStatus? status, int page = 0, int size = 20}) async {
    final json = await _client.getJson('/api/alerts', query: {
      'page': page,
      'size': size,
      if (status != null) 'status': status.wire, // filtre yoksa parametre hiç gönderilmez
    });
    return PageResponse.fromJson(json, Alert.fromJson);
  }

  /// GET /api/alerts/{id}
  Future<Alert> get(int id) async {
    return Alert.fromJson(await _client.getJson('/api/alerts/$id'));
  }

  /// GET /api/alerts/summary
  Future<AlertSummary> summary() async {
    return AlertSummary.fromJson(await _client.getJson('/api/alerts/summary'));
  }

  /// PATCH /api/alerts/{id}/status {"status": "ACKNOWLEDGED"} → güncellenmiş alarm.
  /// "Kim işaretledi" bilgisini göndermiyoruz: backend onu token'dan alıyor (başkası adına işaretleme yok).
  /// Hatalar: 409 (başkası önce işaretledi), 403 (reopen sadece ADMIN), 404 (alarm yok).
  Future<Alert> changeStatus(int id, AlertStatus status) async {
    return Alert.fromJson(await _client.patchJson('/api/alerts/$id/status', {'status': status.wire}));
  }

  /// DELETE /api/alerts {"ids": [...]} → alarmlar ve fotoğrafları kalıcı silinir. Sadece ADMIN (değilse 403).
  Future<void> delete(List<int> ids) => _client.deleteJson('/api/alerts', {'ids': ids});

  /// GET /api/alerts/{id}/image (JPEG). Sadece alert.hasImage == true ise çağrılmalı.
  Future<Uint8List> image(int id) {
    return _client.getBytes('/api/alerts/$id/image');
  }
}