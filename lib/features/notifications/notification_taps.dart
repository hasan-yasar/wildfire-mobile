import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../alerts/alert_detail_screen.dart';
import 'local_notifications.dart';

/// "Açılmayı bekleyen alarm": bildirime dokunulunca buraya alarm id'si yazılır, detay ekranı
/// açılınca tekrar null olur. Bir posta kutusu gibi: oturum henüz hazır değilse id burada bekler.
final pendingAlertIdProvider = NotifierProvider<PendingAlertIdNotifier, int?>(PendingAlertIdNotifier.new);

class PendingAlertIdNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void open(int alertId) {
    debugPrint('[PUSH] Notification tapped: alert $alertId');
    state = alertId;
  }

  /// Okuyan taraf (NotificationTapHandler) alarmı açarken kutuyu boşaltır: aynı alarm iki kez açılmasın.
  int? take() {
    final id = state;
    state = null;
    return id;
  }
}

/// Bildirime dokunuşun geldiği ÜÇ yolu dinler ve hepsini pendingAlertIdProvider'a yazar.
/// Uygulama boyunca yaşar (WildfireApp izliyor); giriş durumundan bağımsız.
final notificationTapsProvider = Provider<void>((ref) {
  final pending = ref.read(pendingAlertIdProvider.notifier);
  final local = ref.read(localNotificationsProvider);

  void openFrom(RemoteMessage message) {
    final id = int.tryParse(message.data['alertId'] ?? '');
    if (id != null) {
      pending.open(id);
    }
  }

  // ① Ön planda kendi gösterdiğimiz bildirime dokunuş (uygulama açık ya da arka planda)
  final localTaps = local.taps.listen(pending.open);
  // ② Uygulama arka plandaydı; Android'in gösterdiği bildirime dokunulunca öne geldi
  final openedApp = FirebaseMessaging.onMessageOpenedApp.listen(openFrom);
  ref.onDispose(() {
    localTaps.cancel();
    openedApp.cancel();
  });

  // ③ Uygulama KAPALIYDI ve bildirime dokunularak başladı. Bu bilgi uygulama başına bir kez verilir.
  unawaited(() async {
    final message = await FirebaseMessaging.instance.getInitialMessage();
    debugPrint('[PUSH] Initial message: ${message == null ? 'none' : 'alert ${message.data['alertId']}'}');
    if (message != null) {
      openFrom(message);
      return;
    }
    // Kendi gösterdiğimiz bir bildirimle başladıysa (ön planda gösterildi, sonra uygulama kapatıldı)
    final localId = await local.launchAlertId();
    if (localId != null) {
      pending.open(localId);
    }
  }());
});

/// Sadece GİRİŞ YAPILMIŞKEN ekranda olan sarmalayıcı (AuthGate: SignedIn → bu → HomeScreen).
/// Bekleyen alarm varsa detay ekranını açar. Böylece detay isteği her zaman oturum hazırken gider:
/// uygulama kapalıyken bildirime dokunulursa önce "Signing in…", sonra ana ekran, sonra detay açılır.
class NotificationTapHandler extends ConsumerStatefulWidget {
  const NotificationTapHandler({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NotificationTapHandler> createState() => _NotificationTapHandlerState();
}

class _NotificationTapHandlerState extends ConsumerState<NotificationTapHandler> {
  @override
  void initState() {
    super.initState();
    // fireImmediately: abone olduğumuz anda kutuda zaten bir id varsa (uygulama kapalıyken dokunuldu,
    // id giriş tamamlanmadan önce yazıldı) onu da hemen bildir. Sonraki dokunuşlar da buraya gelir.
    ref.listenManual(pendingAlertIdProvider, (_, id) {
      if (id != null) {
        _openPending();
      }
    }, fireImmediately: true);
  }

  void _openPending() {
    // Navigasyonu çizim bittikten sonra yap (build/initState sırasında push yapılmaz)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final id = ref.read(pendingAlertIdProvider.notifier).take();
      if (id == null) {
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => AlertDetailScreen(alertId: id)),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
