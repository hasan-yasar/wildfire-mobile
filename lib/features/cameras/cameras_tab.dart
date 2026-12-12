import 'package:material_ui/material_ui.dart';

/// Cameras sekmesi (açılış sekmesi). 12.6'da 2×2 canlı ızgara olacak; şimdilik yer tutucu.
class CamerasTab extends StatelessWidget {
  const CamerasTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.videocam_outlined, size: 48, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          const Text('Live cameras will appear here'),
        ],
      ),
    );
  }
}
