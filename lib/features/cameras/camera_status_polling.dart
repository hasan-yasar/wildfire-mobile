import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'camera_api.dart';

/// Ekran görünürken kamera durumunu (alarm, rozet) 5 sn'de bir yeniler; gizliyken/arka planda durur.
/// Izgara (CamerasTab) ve tam ekran (CameraFullscreenPage) ikisi de kullanıyor: tam ekran açıkken
/// ızgara Navigator tarafından susturuluyor (TickerMode false), yenilemeyi o sırada tam ekran yapıyor.
mixin CameraStatusPolling<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  static const _refreshEvery = Duration(seconds: 5);

  Timer? _pollTimer;
  AppLifecycleListener? _lifecycle;
  bool _pollVisible = false;
  bool _pollAppVisible = true;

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
    // MjpegView'deki sinyalin aynısı: TickerMode false = bu ekran şu an görünmüyor
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible != _pollVisible) {
      _pollVisible = visible;
      _updatePolling();
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  void _setAppVisible(bool value) {
    _pollAppVisible = value;
    _updatePolling();
  }

  void _updatePolling() {
    final shouldPoll = _pollVisible && _pollAppVisible;
    if (shouldPoll && _pollTimer == null) {
      _pollTimer = Timer.periodic(_refreshEvery, (_) => _refresh());
      // Görünür olur olmaz bir kez de hemen sor. Ama çizim bittikten sonra: bu metot didChangeDependencies'ten
      // (widget ağacı kurulurken) çağrılıyor ve Riverpod o sırada sağlayıcının değiştirilmesine izin vermiyor.
      WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    } else if (!shouldPoll) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  void _refresh() {
    if (mounted && _pollTimer != null) {
      ref.invalidate(camerasProvider);
    }
  }
}
