import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/server_config.dart';
import 'features/auth/auth_gate.dart';
import 'features/notifications/local_notifications.dart';
import 'features/notifications/notification_taps.dart';

Future<void> main() async {
  // runApp'ten önce bir eklenti (shared_preferences) kullanacağımız için gerekli
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Firebase'i başlat (ayarlar google-services.json'dan, Gradle eklentisiyle uygulamaya gömüldü). FCM bunu ister.
  await Firebase.initializeApp();
  // fire_alerts kanalını oluştur: arka planda gelen FCM bildirimleri de bu kanala (heads-up, titreşim) düşsün
  final localNotifications = LocalNotifications();
  await localNotifications.init();

  runApp(ProviderScope(
    // Riverpod 3 hata veren provider'ları otomatik olarak tekrar dener.
    // Kapatıyoruz: hata ekranda görünsün, tekrar denemeyi kullanıcı başlatsın.
    retry: (retryCount, error) => null,
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      localNotificationsProvider.overrideWithValue(localNotifications),
    ],
    child: const WildfireApp(),
  ));
}

class WildfireApp extends ConsumerWidget {
  const WildfireApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Bildirime dokunuşları uygulama açıldığı andan itibaren dinle (getInitialMessage bir kez verilir)
    ref.watch(notificationTapsProvider);

    return MaterialApp(
      title: 'Wildfire Alerts',
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange), // 13. adımda profesyonelleşecek
      home: const AuthGate(), // giriş yoksa LoginScreen, varsa AppShell (alt çubuklu kabuk)
    );
  }
}
