import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import 'camera_api.dart';
import 'camera_tile.dart';

/// Cameras sekmesi (açılış sekmesi): ofis uygulamasındaki gibi 2 sütunlu canlı ızgara.
/// Kamera durumu (kırmızı çerçeve, rozet) görünürken 5 sn'de bir yenilenir; görüntünün kendisi zaten canlı.
class CamerasTab extends ConsumerStatefulWidget {
  const CamerasTab({super.key});

  @override
  ConsumerState<CamerasTab> createState() => _CamerasTabState();
}

class _CamerasTabState extends ConsumerState<CamerasTab> {
  static const _refreshEvery = Duration(seconds: 5);
  static const _gap = 2.0; // hücreler arası ince çizgi

  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  bool _visible = false;
  bool _appVisible = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _setAppVisible(false),
      onShow: () => _setAppVisible(true),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // MjpegView'deki sinyalin aynısı: sekme gizliyken (TickerMode false) durumu sormaya gerek yok
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible != _visible) {
      _visible = visible;
      _updateTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _setAppVisible(bool value) {
    _appVisible = value;
    _updateTimer();
  }

  void _updateTimer() {
    final shouldPoll = _visible && _appVisible;
    if (shouldPoll && _timer == null) {
      _timer = Timer.periodic(_refreshEvery, (_) => _refresh());
      // Görünür olur olmaz bir kez de hemen sor. Ama çizim bittikten sonra: bu metot didChangeDependencies'ten
      // (widget ağacı kurulurken) çağrılıyor ve Riverpod o sırada sağlayıcının değiştirilmesine izin vermiyor.
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    } else if (!shouldPoll) {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _refresh() {
    if (mounted && _timer != null) {
      ref.invalidate(camerasProvider);
    }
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
            const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
          else if (list.isEmpty)
            const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No cameras')))
          else ...[
            // Liste var ama son yenileme başarısız: ızgara kalsın, durumun eski olabileceğini söyle
            if (cameras.hasError)
              Container(
                color: Theme.of(context).colorScheme.errorContainer,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Text(
                  'Camera status could not be refreshed: ${friendlyErrorMessage(cameras.error!)}',
                  style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer, fontSize: 12),
                ),
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final tileWidth = (constraints.maxWidth - _gap) / 2;
                return Wrap(
                  spacing: _gap,
                  runSpacing: _gap,
                  children: [
                    for (final camera in list)
                      // key: liste yenilenince her hücre kendi yayınını korusun (yeniden bağlanmasın)
                      SizedBox(key: ValueKey(camera.id), width: tileWidth, child: CameraTile(camera: camera)),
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
      padding: const EdgeInsets.all(16),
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
