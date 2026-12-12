import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/server_config.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode.dart';
import 'features/auth/auth_gate.dart';
import 'features/notifications/local_notifications.dart';
import 'features/notifications/notification_taps.dart';

Future<void> main() async {
  // runApp'ten önce bir eklenti (shared_preferences) kullanacağımız için gerekli
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // Uygulama ekranın tamamına çizsin; Android'in alt gezinme çubuğu (jest çizgisi) şeffaf olsun ve
  // üstüne gri perde (contrast scrim) koymasın → altındaki NavigationBar'ın rengi görünür (13.1)
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  ));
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
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ref.watch(themeModeProvider), // Account'tan seçilir (System / Light / Dark)
      home: const AuthGate(), // giriş yoksa LoginScreen, varsa AppShell (alt çubuklu kabuk)
    );
  }
}
