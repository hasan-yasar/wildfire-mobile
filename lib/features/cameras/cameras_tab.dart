import 'package:material_ui/material_ui.dart';

import 'mjpeg_view.dart';

/// Cameras sekmesi (açılış sekmesi). 12.6'da 2×2 canlı ızgara olacak.
/// GEÇİCİ (12.5 testi): sadece kamera 1'in canlı yayını.
class CamerasTab extends StatelessWidget {
  const CamerasTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topCenter,
        child: AspectRatio(aspectRatio: 16 / 9, child: MjpegView(cameraId: 1)),
      ),
    );
  }
}
