import 'dart:async';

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
/// Başlık şeridi 3 sn sonra gizlenir, görüntü tamamen açık kalır (13.8). Tek dokunuş gösterir/gizler; kamera
/// değişince yeniden görünür. Kamera alarmdaysa kırmızı şerit HİÇ gizlenmez: alarm bilgisi kaybolmamalı.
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

  static const _autoHideAfter = Duration(seconds: 3);
  bool _headerVisible = true;
  Timer? _hideTimer;

  /// Şeridi göster ve 3 sn'lik gizleme sayacını baştan başlat
  void _showHeader() {
    _hideTimer?.cancel();
    _hideTimer = Timer(_autoHideAfter, () {
      if (mounted) setState(() => _headerVisible = false);
    });
    if (!_headerVisible) setState(() => _headerVisible = true);
  }

  void _toggleHeader() {
    if (_headerVisible) {
      _hideTimer?.cancel();
      setState(() => _headerVisible = false);
    } else {
      _showHeader();
    }
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky); // kenardan kaydırınca çubuklar geçici görünür
    _showHeader(); // açılışta görünür, 3 sn sonra gizlenir
  }

  @override
  void dispose() {
    // Uygulamanın normal hali: yön serbest (boş liste = sistem varsayılanı), sistem çubukları görünür
    SystemChrome.setPreferredOrientations([]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _hideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Durum (alarm, rozet) canlı güncellensin; ama kamera SIRASI açılıştaki gibi kalsın ki sayfalar kaymasın
    final fresh = {for (final c in ref.watch(camerasProvider).value ?? const <Camera>[]) c.id: c};
    final cameras = [for (final c in widget.initialCameras) fresh[c.id] ?? c];

    // Ekrandaki kameranın alarmı bitince şerit hemen kaybolmasın: 3 sn daha görünsün
    final currentId = widget.initialCameras[_current].id;
    ref.listen(camerasProvider.select((c) => c.value?.where((cam) => cam.id == currentId).firstOrNull?.liveAlarm), (
      prev,
      next,
    ) {
      if (prev == true && next != true) _showHeader();
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _controller,
        itemCount: cameras.length,
        onPageChanged: (index) {
          setState(() => _current = index);
          _showHeader(); // yeni kameranın adı görünsün
        },
        itemBuilder: (context, index) {
          final camera = cameras[index];
          final headerVisible = _headerVisible || camera.liveAlarm == true; // alarmda hep görünür
          return TickerMode(
            enabled: index == _current,
            child: GestureDetector(
              // Tek dokunuş: şeridi göster/gizle. (Çift dokunuş da tanımlı olduğu için Flutter tek dokunuşu
              // ~300 ms bekletir: "ikinci dokunuş gelecek mi?")
              onTap: _toggleHeader,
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
                      // Gizlenirken yukarı kayarak solar; gizliyken dokunmaları engellemesin (← butonu yanlışlıkla basılmasın)
                      child: IgnorePointer(
                        ignoring: !headerVisible,
                        child: AnimatedSlide(
                          offset: headerVisible ? Offset.zero : const Offset(0, -1),
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                          child: AnimatedOpacity(
                            opacity: headerVisible ? 1 : 0,
                            duration: const Duration(milliseconds: 250),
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
