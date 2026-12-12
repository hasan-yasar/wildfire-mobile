import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import 'camera_api.dart';
import 'camera_fullscreen_page.dart';
import 'camera_status_polling.dart';
import 'camera_tile.dart';

/// Cameras sekmesi (açılış sekmesi): ofis uygulamasındaki gibi 2 sütunlu canlı ızgara.
/// Kamera durumu (kırmızı çerçeve, rozet) görünürken 5 sn'de bir yenilenir (CameraStatusPolling); görüntü zaten canlı.
/// Bir kameraya çift dokunma → o kamera tam ekranda (yatay), yana kaydırarak diğerlerine geçilir.
class CamerasTab extends ConsumerStatefulWidget {
  const CamerasTab({super.key});

  @override
  ConsumerState<CamerasTab> createState() => _CamerasTabState();
}

class _CamerasTabState extends ConsumerState<CamerasTab> with CameraStatusPolling {
  static const _gap = 2.0; // hücreler arası ince çizgi

  void _openFullscreen(List<Camera> cameras, int index) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CameraFullscreenPage(initialCameras: cameras, initialIndex: index)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cameras = ref.watch(camerasProvider);
    final list = cameras.value; // yenilenirken (ya da yenileme hata verince) önceki liste korunur

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(camerasProvider);
        try {
          await ref.read(camerasProvider.future);
        } catch (_) {
          // Hata ekranda gösteriliyor
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: _gap),
        children: [
          if (list == null && cameras.hasError)
            _ErrorCard(error: cameras.error!, onRetry: () => ref.invalidate(camerasProvider))
          else if (list == null)
            const Padding(padding: EdgeInsets.all(AppSpacing.xxl), child: Center(child: CircularProgressIndicator()))
          else if (list.isEmpty)
            const Padding(padding: EdgeInsets.all(AppSpacing.xxl), child: Center(child: Text('No cameras')))
          else ...[
            // Liste var ama son yenileme başarısız: ızgara kalsın, durumun eski olabileceğini söyle
            if (cameras.hasError)
              Container(
                color: Theme.of(context).colorScheme.errorContainer,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 6),
                child: Text(
                  'Camera status could not be refreshed: ${friendlyErrorMessage(cameras.error!)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onErrorContainer),
                ),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = (constraints.maxWidth - _gap) / 2;
                return Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: [
                    for (final (index, camera) in list.indexed)
                      // key: liste yenilenince her hücre kendi yayınını korusun (yeniden bağlanmasın)
                      SizedBox(
                        key: ValueKey(camera.id),
                        width: tileWidth,
                        child: CameraTile(camera: camera, onDoubleTap: () => _openFullscreen(list, index)),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.cloud_off),
          title: const Text('Could not load cameras'),
          subtitle: Text(friendlyErrorMessage(error)),
          trailing: IconButton(icon: const Icon(Icons.refresh), tooltip: 'Retry', onPressed: onRetry),
        ),
      ),
    );
  }
}
