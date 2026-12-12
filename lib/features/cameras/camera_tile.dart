import 'package:material_ui/material_ui.dart';

import 'camera_api.dart';
import 'mjpeg_view.dart';

/// Izgaradaki bir hücre: koyu başlık (ad + durum + rozet) ve altında 16:9 canlı yayın.
/// Canlı alarmda başlık kırmızı ve hücrenin etrafında kalın kırmızı çerçeve.
class CameraTile extends StatelessWidget {
  const CameraTile({super.key, required this.camera});

  final Camera camera;

  static const _headerColor = Color(0xFF263238); // ofis uygulamasındaki gibi koyu şerit
  static const _alarmColor = Color(0xFFD32F2F);  // bildirimdeki kırmızının aynısı

  @override
  Widget build(BuildContext context) {
    final alarm = camera.liveAlarm == true;

    return Container(
      // foregroundDecoration: çerçeve görüntünün ÜSTÜNE çizilir, yer kaplamaz → alarm gelince hücre kaymaz
      foregroundDecoration: alarm ? BoxDecoration(border: Border.all(color: _alarmColor, width: 3)) : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 36,
            color: alarm ? _alarmColor : _headerColor,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                _StatusDot(liveAlarm: camera.liveAlarm),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    camera.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                ),
                if (camera.openAlerts > 0) ...[
                  const SizedBox(width: 6),
                  _OpenAlertsBadge(count: camera.openAlerts, onAlarm: alarm),
                ],
              ],
            ),
          ),
          AspectRatio(aspectRatio: 16 / 9, child: MjpegView(cameraId: camera.id)),
        ],
      ),
    );
  }
}

/// Yeşil = normal, beyaz yanıp sönmeyen = alarm (başlık zaten kırmızı), gri = Flask'a ulaşılamıyor
class _StatusDot extends StatelessWidget {
  const _StatusDot({required this.liveAlarm});

  final bool? liveAlarm;

  @override
  Widget build(BuildContext context) {
    final (color, tooltip) = switch (liveAlarm) {
      true => (Colors.white, 'Alarm'),
      false => (Colors.greenAccent, 'Normal'),
      null => (Colors.grey, 'Offline'),
    };
    return Tooltip(
      message: tooltip,
      child: Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    );
  }
}

/// Bakılmamış (NEW) alarm sayısı
class _OpenAlertsBadge extends StatelessWidget {
  const _OpenAlertsBadge({required this.count, required this.onAlarm});

  final int count;
  final bool onAlarm; // başlık kırmızıyken rozet beyaz olsun ki görünsün

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: onAlarm ? Colors.white : const Color(0xFFD32F2F),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TextStyle(
          color: onAlarm ? const Color(0xFFD32F2F) : Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
