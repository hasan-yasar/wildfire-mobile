import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// main()'de oluşturulup override edilir (sharedPreferencesProvider gibi): kanal runApp'ten ÖNCE hazır olsun.
final localNotificationsProvider = Provider<LocalNotifications>(
  (ref) => throw UnimplementedError('localNotificationsProvider must be overridden in main()'),
);

/// Telefonda kendi gösterdiğimiz bildirimler ve "fire_alerts" kanalı.
class LocalNotifications {
  /// Backend'deki ANDROID_CHANNEL_ID ile AYNI olmalı (PushNotificationService).
  /// ⚠️ Android, oluşturulmuş bir kanalın ses/önem/titreşim ayarını koddan değiştirmeye izin vermez.
  /// Bunları değiştirmek gerekirse yeni bir id kullan (örn. fire_alerts_v2) ya da uygulamayı silip yeniden kur.
  static final channel = AndroidNotificationChannel(
    'fire_alerts',
    'Fire alerts', // telefonun Ayarlar → Bildirimler ekranında görünen ad
    description: 'New smoke and fire detections from the cameras',
    importance: Importance.high, // heads-up: ekranın üstünde açılır
    vibrationPattern: Int64List.fromList([0, 500, 250, 500, 250, 800]), // bekle, titreş, bekle, ... (ms)
    enableLights: true,
    ledColor: const Color(0xFFD32F2F),
  );

  final _plugin = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<int>.broadcast();

  /// Kendi gösterdiğimiz (ön plan) bildirimlerden birine dokunulunca alarm id'si (payload) gelir (11.6).
  Stream<int> get taps => _taps.stream;

  /// Uygulama başlarken bir kez (main): eklentiyi hazırla ve kanalı oluştur.
  /// Kanal zaten varsa Android bu çağrıyı sessizce yok sayar (ayarlarını değiştirmez).
  Future<void> init() async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      // Uygulama açıkken ya da arka plandayken yerel bildirime dokunuş
      onDidReceiveNotificationResponse: (response) => _emitTap(response.payload),
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Uygulama, kendi gösterdiğimiz bir bildirime dokunularak SIFIRDAN mı başladı? Öyleyse alarm id'si.
  /// (Ön planda bildirim gösterildi → uygulama kapatıldı → sonra bildirime dokunuldu durumu.)
  Future<int?> launchAlertId() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) {
      return null;
    }
    return int.tryParse(details.notificationResponse?.payload ?? '');
  }

  void _emitTap(String? payload) {
    final id = int.tryParse(payload ?? '');
    if (id != null) {
      _taps.add(id);
    }
  }

  /// Uygulama AÇIKKEN gelen FCM mesajını bildirim olarak göster.
  /// (Uygulama arka planda/kapalıyken bunu Android kendisi yapıyor; ön planda yapmıyor.)
  Future<void> showAlert(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) {
      return; // sadece data içeren mesaj: gösterilecek başlık yok
    }
    final cameraId = int.tryParse(message.data['cameraId'] ?? '') ?? 0;

    await _plugin.show(
      // (tag, id) çifti aynı olan yeni bildirim eskisinin yerine geçer → kamera başına tek satır,
      // backend'in Android'e gönderdiği tag ile aynı mantık
      id: cameraId,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.high,
          priority: Priority.high, // Android 7 ve öncesi için (8+'da kanal belirler)
          tag: 'camera-$cameraId',
          color: const Color(0xFFD32F2F),
          category: AndroidNotificationCategory.alarm,
        ),
      ),
      payload: message.data['alertId'], // 11.6: dokununca hangi alarm açılacak
    );
  }
}
