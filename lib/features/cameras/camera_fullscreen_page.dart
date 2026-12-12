import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'camera_api.dart';
import 'camera_status_polling.dart';
import 'camera_tile.dart';
import 'mjpeg_view.dart';

/// Tam ekran canlı yayın: ekran yataya döner, sistem çubukları gizlenir, yana kaydırınca diğer kameraya geçilir.
/// Çıkış: Android geri hareketi, şeritteki ← ya da tekrar çift dokunma.
///
/// Aynı anda tek yayın: sadece ekrandaki sayfa TickerMode(enabled: true); kaydırırken beliren komşu sayfa susturulur.
/// Alttaki ızgara da Navigator tarafından susturulduğu için onun 4 yayını kendiliğinden kapanır.
class CameraFullscreenPage extends ConsumerStatefulWidget {
  const CameraFullscreenPage({super.key, required this.initialCameras, required this.initialIndex});

  final List<Camera> initialCameras; // açılış anındaki liste (sağlayıcı yenilenirken de sayfa boş kalmasın)
  final int initialIndex;            // çift dokunulan kamera

  @override
  ConsumerState<CameraFullscreenPage> createState() => _CameraFullscreenPageState();
}

class _CameraFullscreenPageState extends ConsumerState<CameraFullscreenPage> with CameraStatusPolling {
  late final PageController _controller = PageController(initialPage: widget.initialIndex);
  late int _current = widget.initialIndex;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky); // kenardan kaydırınca çubuklar geçici görünür
  }

  @override
  void dispose() {
    // Uygulamanın normal hali: yön serbest (boş liste = sistem varsayılanı), sistem çubukları görünür
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Durum (alarm, rozet) canlı güncellensin; ama kamera SIRASI açılıştaki gibi kalsın ki sayfalar kaymasın
    final fresh = {for (final c in ref.watch(camerasProvider).value ?? const <Camera>[]) c.id: c};
    final cameras = [for (final c in widget.initialCameras) fresh[c.id] ?? c];

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _controller,
        itemCount: cameras.length,
        onPageChanged: (index) => setState(() => _current = index),
        itemBuilder: (context, index) {
          final camera = cameras[index];
          return TickerMode(
            enabled: index == _current,
            child: GestureDetector(
              onDoubleTap: () => Navigator.of(context).pop(),
              child: Container(
                foregroundDecoration: camera.liveAlarm == true ? alarmBorder : null,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // contain: görüntünün tamamı görünsün (16:9 değilse yanlarda siyah kalır, kırpılmaz)
                    MjpegView(key: ValueKey(camera.id), cameraId: camera.id, fit: BoxFit.contain),
                    Align(
                      alignment: Alignment.topCenter,
                      child: CameraHeader(
                        camera: camera,
                        height: 44,
                        opacity: 0.75,
                        leading: IconButton(
                          icon: const Icon(Icons.arrow_back, color: Colors.white),
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        trailing: Text(
                          '${index + 1} / ${cameras.length}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
