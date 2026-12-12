import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_view.dart';
import '../stats/stats_providers.dart';
import '../stats/stats_section.dart';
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
    // Yeni alarm gelince (açık alarm toplamı değişince) istatistikleri de yenile: grafik bayat kalmasın.
    // Kamera durumu zaten 5 sn'de bir soruluyor; istatistik sadece bir şey değiştiğinde istenir.
    ref.listen(camerasProvider.select((c) => c.value?.fold<int>(0, (sum, cam) => sum + cam.openAlerts)), (prev, next) {
      if (prev != null && next != null && prev != next) ref.invalidate(alertStatsProvider);
    });

    final cameras = ref.watch(camerasProvider);
    final list = cameras.value; // yenilenirken (ya da yenileme hata verince) önceki liste korunur

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(camerasProvider);
        ref.invalidate(alertStatsProvider);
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
            StatusView.error(
              title: 'Could not load cameras',
              error: cameras.error!,
              onRetry: () => ref.invalidate(camerasProvider),
            )
          else if (list == null)
            const _SkeletonGrid() // ilk yükleme: 4 boş hücre taslağı (13.3)
          else if (list.isEmpty)
            const StatusView(
              icon: Icons.videocam_off_outlined,
              title: 'No cameras yet',
              message: 'Cameras added on the server will appear here.',
            )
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
            // Izgaranın altındaki boş alan: istatistikler (13.8)
            const StatsSection(),
          ],
        ],
      ),
    );
  }
}

/// İlk yüklemede ızgaranın taslağı: gerçek hücreyle aynı ölçüler (koyu başlık + 16:9 siyah alan)
class _SkeletonGrid extends StatelessWidget {
  const _SkeletonGrid();

  static const _gap = 2.0;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    // Koyu başlığın üstünde gri kutu görünmez → yarı saydam beyaz
    const onDark = Color(0x33FFFFFF);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth = (constraints.maxWidth - _gap) / 2;
        return SkeletonPulse(
          child: Wrap(
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (var i = 0; i < 4; i++)
                SizedBox(
                  width: tileWidth,
                  child: Column(
                    children: [
                      Container(
                        height: 36,
                        color: status.cameraHeader,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: const Row(
                          children: [
                            SkeletonBox.circle(size: 10, color: onDark),
                            Gap(AppSpacing.sm),
                            SkeletonBox(width: 90, height: 12, color: onDark),
                          ],
                        ),
                      ),
                      const AspectRatio(aspectRatio: 16 / 9, child: ColoredBox(color: Colors.black)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
