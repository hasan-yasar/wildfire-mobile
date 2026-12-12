import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';

/// Izgaradaki bir kamera (GET /api/cameras)
class Camera {
  const Camera({required this.id, required this.name, required this.liveAlarm, required this.openAlerts});

  final int id;
  final String name;
  final bool? liveAlarm; // Flask şu an alarm veriyor mu? null = bilinmiyor (Flask'a ulaşılamıyor)
  final int openAlerts;  // bakılmamış (NEW) alarm sayısı

  factory Camera.fromJson(Map<String, dynamic> json) => Camera(
        id: json['id'] as int,
        name: json['name'] as String,
        liveAlarm: json['liveAlarm'] as bool?,
        openAlerts: json['openAlerts'] as int,
      );
}

final cameraApiProvider = Provider<CameraApi>((ref) => CameraApi(ref.watch(apiClientProvider)));

/// Backend'in /api/cameras uç noktaları (yayın adresi MjpegView'de)
class CameraApi {
  CameraApi(this._client);

  final ApiClient _client;

  /// GET /api/cameras → etkin kameralar, id sırasıyla
  Future<List<Camera>> list() async {
    final json = await _client.getJsonList('/api/cameras');
    return [for (final item in json) Camera.fromJson(item as Map<String, dynamic>)];
  }
}

/// Kamera listesi + durumları. Cameras sekmesi görünürken 5 sn'de bir invalidate edilir (12.6 kararı).
final camerasProvider = FutureProvider.autoDispose<List<Camera>>((ref) => ref.watch(cameraApiProvider).list());
