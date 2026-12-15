import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'alert_list_notifier.dart';
import 'alert_models.dart';
import 'alert_providers.dart';

/// Uygulama ekrandayken özeti 5 sn'de bir sorar; yeni alarm ya da durum değişikliği varsa listeyi de tazeler.
/// Neden bildirime güvenmiyoruz: backend aynı kameradan art arda gelen alarmlarda bildirim göndermiyor
/// (yağmur koruması). O alarmlar kaydediliyordu ama rozet, özet ve liste yenilenmiyordu.
/// AppShell ile yaşar (çıkışta durur); arka planda sormaz, öne gelince hemen bir kez sorar.
final alertPollingProvider = Provider.autoDispose<void>((ref) {
  const every = Duration(seconds: 5);
  Timer? timer;

  void refresh() => ref.invalidate(alertSummaryProvider);

  void start() => timer ??= Timer.periodic(every, (_) => refresh());

  void stop() {
    timer?.cancel();
    timer = null;
  }

  // listen sürekli abone: özet, Alerts sekmesi gizliyken de yenilenir (rozet her sekmede görünüyor)
  ref.listen(alertSummaryProvider, (prev, next) {
    final before = prev?.value;
    final after = next.value;
    if (before == null || after == null || next.isLoading) return;
    if (_changed(before, after)) {
      final list = alertListProvider(ref.read(alertFilterProvider));
      // exists: liste hiç açılmadıysa boşuna oluşturma, açılınca zaten güncelini ister
      if (ref.read(list.exists)) ref.read(list.notifier).refreshTop();
    }
  });

  final lifecycle = AppLifecycleListener(
    onHide: stop,
    onShow: () {
      refresh();
      start();
    },
  );
  start();

  ref.onDispose(() {
    stop();
    lifecycle.dispose();
  });
});

bool _changed(AlertSummary a, AlertSummary b) => a.newCount != b.newCount || a.lastAlertAt != b.lastAlertAt;
