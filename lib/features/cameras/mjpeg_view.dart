import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/api/mjpeg_parser.dart';

/// Bir kameranın canlı yayını (GET /api/cameras/{id}/stream, MJPEG).
///
/// Sadece GÖRÜNÜRKEN akar: üstü başka ekranla örtülünce, gizli bir sekmedeyken ya da uygulama arka
/// plandayken bağlantı kapanır (backend'de izleyici hakkı boşalır, Flask bağlantısı gerekmiyorsa kapanır).
/// "Görünür müyüm?" sorusunun cevabı Flutter'ın TickerMode'u: Navigator örtülen sayfaları, AppShell de
/// gizli sekmeleri TickerMode(enabled: false) ile sarıyor (animasyonlar da aynı sinyalle durur).
///
/// Durum (son kare, hata) bu widget'a ait ve saniyede 10 kez değişiyor → Riverpod değil setState.
class MjpegView extends ConsumerStatefulWidget {
  const MjpegView({super.key, required this.cameraId, this.fit = BoxFit.cover});

  final int cameraId;
  final BoxFit fit;

  @override
  ConsumerState<MjpegView> createState() => _MjpegViewState();
}

class _MjpegViewState extends ConsumerState<MjpegView> {
  static const _staleAfter = Duration(seconds: 3);

  late final AppLifecycleListener _lifecycle;
  bool _visible = false;     // TickerMode
  bool _appVisible = true;   // uygulama ön planda mı

  // Bağlantı
  bool _running = false;
  int _generation = 0;       // her başlat/durdur'da artar: eski bağlantının geç gelen olaylarını yok saymak için
  CancelToken? _cancelToken;
  StreamSubscription<Uint8List>? _subscription;
  Timer? _retryTimer;
  Timer? _staleTimer;

  // Görüntü: kareleri kendimiz çözüyoruz (Image.memory her kareyi resim önbelleğine koyardı)
  ui.Image? _image;
  bool _decoding = false;
  Uint8List? _pendingFrame;  // çözüm sürerken gelen en yeni kare (aradakiler atlanır)
  DateTime? _lastFrameAt;
  String? _error;            // ekranda gösterilecek kısa mesaj
  bool _stale = false;       // bir süredir kare gelmiyor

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
    // valuesOf bağımlılık kaydeder: görünürlük değişince bu metot yeniden çağrılır
    _visible = TickerMode.valuesOf(context).enabled;
    _update();
  }

  @override
  void didUpdateWidget(MjpegView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cameraId != widget.cameraId) {
      _stop();
      _clearImage();
      _update();
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stop();
    _image?.dispose();
    super.dispose();
  }

  void _setAppVisible(bool value) {
    _appVisible = value;
    _update();
  }

  /// Akması gerekiyorsa başlat, gerekmiyorsa durdur
  void _update() {
    final shouldRun = _visible && _appVisible;
    if (shouldRun && !_running) {
      _start();
    } else if (!shouldRun && _running) {
      _stop();
    }
  }

  Future<void> _start() async {
    _running = true;
    final generation = ++_generation;
    final cancelToken = _cancelToken = CancelToken();
    _staleTimer ??= Timer.periodic(const Duration(seconds: 1), (_) => _checkStale());
    try {
      final bytes = await ref
          .read(apiClientProvider)
          .getStream('/api/cameras/${widget.cameraId}/stream', cancelToken: cancelToken);
      if (generation != _generation) {
        return; // bu arada durduruldu
      }
      _subscription = mjpegFrames(bytes).listen(
        (frame) {
          if (generation == _generation) {
            _onFrame(frame); // durdurulduktan sonra gelen kareler yok sayılır
          }
        },
        onError: (Object e) => _onFailure(generation, e),
        // Backend yayını düzgünce bitirdi (5 dk sınırı): hemen yeniden bağlan, token o sırada kontrol edilir
        onDone: () => _scheduleRetry(generation, Duration.zero),
        cancelOnError: true,
      );
    } catch (e) {
      _onFailure(generation, e);
    }
  }

  void _stop() {
    _running = false;
    _generation++;
    _retryTimer?.cancel();
    _staleTimer?.cancel();
    _staleTimer = null;
    // HTTP bağlantısını gerçekten kapatan şey isteğin İPTALİ (aboneliği bırakmak dio'da bağlantıyı açık tutuyor,
    // backend'de izleyici sayısı birikiyordu → 429). İptal, akışa bir "cancelled" hatası olarak gelir:
    // abonelik o sırada hâlâ dinlediği için hata _onFailure'a düşer ve orada yok sayılır.
    _cancelToken?.cancel();
    _cancelToken = null;
    final subscription = _subscription;
    _subscription = null;
    // Güvenlik ağı: iptal hatası bir sebeple gelmezse abonelik 1 sn sonra yine de bırakılır
    Timer(const Duration(seconds: 1), () => subscription?.cancel());
  }

  void _onFailure(int generation, Object error) {
    if (generation != _generation || (error is DioException && CancelToken.isCancel(error))) {
      return;
    }
    final status = error is DioException ? error.response?.statusCode : null;
    final message = switch (status) {
      503 => 'Camera unavailable',
      429 => 'Too many streams open',
      _ => friendlyErrorMessage(error),
    };
    debugPrint('[STREAM] Camera ${widget.cameraId}: $message');
    if (mounted) {
      setState(() => _error = message);
    }
    // Sunucu "şimdi olmaz" dediyse biraz daha bekle
    _scheduleRetry(generation, (status == 503 || status == 429) ? const Duration(seconds: 5) : const Duration(seconds: 2));
  }

  void _scheduleRetry(int generation, Duration delay) {
    if (generation != _generation || !_running) {
      return;
    }
    _subscription = null;
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (generation == _generation && _running) {
        _running = false;
        _update(); // hâlâ görünürse yeniden başlar
      }
    });
  }

  void _onFrame(Uint8List frame) {
    _lastFrameAt = DateTime.now();
    if (_decoding) {
      _pendingFrame = frame; // önceki kare hâlâ çözülüyor: sadece en yenisini sakla
      return;
    }
    _decode(frame);
  }

  Future<void> _decode(Uint8List frame) async {
    _decoding = true;
    try {
      final codec = await ui.instantiateImageCodec(frame);
      final decoded = (await codec.getNextFrame()).image;
      codec.dispose();
      if (!mounted) {
        decoded.dispose();
        return;
      }
      final old = _image;
      setState(() {
        _image = decoded;
        _error = null;
        _stale = false;
      });
      old?.dispose(); // eski karenin belleğini hemen bırak
    } catch (e) {
      debugPrint('[STREAM] Camera ${widget.cameraId}: could not decode a frame ($e)');
    } finally {
      _decoding = false;
    }
    final next = _pendingFrame;
    _pendingFrame = null;
    if (next != null && mounted) {
      _decode(next);
    }
  }

  void _checkStale() {
    final last = _lastFrameAt;
    final stale = last != null && DateTime.now().difference(last) > _staleAfter;
    if (stale != _stale && mounted) {
      setState(() => _stale = stale);
    }
  }

  void _clearImage() {
    _image?.dispose();
    _image = null;
    _lastFrameAt = null;
    _error = null;
    _stale = false;
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final notice = _error ?? (_stale ? 'Reconnecting…' : null);

    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (image != null)
            RawImage(image: image, fit: widget.fit)
          else if (_error == null)
            const Center(child: CircularProgressIndicator(color: Colors.white70)),
          if (notice != null) ...[
            // Görüntü kesildiyse son kare karartılır: izleyen kişi bunun CANLI olmadığını hemen anlasın
            if (image != null) const ColoredBox(color: Colors.black54),
            Center(
              // Izgaradaki küçük hücrede taşmasın diye gerekirse küçülür (büyümez)
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_error != null ? Icons.videocam_off : Icons.sync, color: Colors.white, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        notice,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
