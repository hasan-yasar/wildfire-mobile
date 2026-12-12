import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../alerts/alert_list_notifier.dart';
import '../alerts/alert_providers.dart';
import '../cameras/camera_api.dart';
import 'local_notifications.dart';

/// Uygulama ön plandayken (AppShell açıkken) gelen FCM mesajlarını dinler:
///   1) fire_alerts kanalıyla bildirim gösterir (Android ön planda kendisi göstermiyor),
///   2) özet kartını, listeyi ve kamera ızgarasını yeniler: yeni alarm aşağı çekmeden görünür.
/// AppShell kapanınca (çıkış) autoDispose → abonelik kapanır; giriş yokken bildirim gösterilmez.
final foregroundMessagesProvider = Provider.autoDispose<void>((ref) {
  final local = ref.watch(localNotificationsProvider);

  final subscription = FirebaseMessaging.onMessage.listen((message) {
    debugPrint('[PUSH] Foreground message for alert ${message.data['alertId']}');
    local.showAlert(message);
    ref.invalidate(alertSummaryProvider);
    ref.invalidate(alertListProvider); // parametresiz: bütün filtrelerin listeleri
    ref.invalidate(camerasProvider);   // kırmızı çerçeve ve rozet 5 sn'yi beklemeden
  });
  ref.onDispose(subscription.cancel);
});
