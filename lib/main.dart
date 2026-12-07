import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/server_config.dart';
import 'features/auth/auth_gate.dart';

Future<void> main() async {
  // runApp'ten önce bir eklenti (shared_preferences) kullanacağımız için gerekli
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(ProviderScope(
    // Riverpod 3 hata veren provider'ları otomatik olarak tekrar dener.
    // Kapatıyoruz: hata ekranda görünsün, tekrar denemeyi kullanıcı başlatsın.
    retry: (retryCount, error) => null,
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    child: const WildfireApp(),
  ));
}

class WildfireApp extends StatelessWidget {
  const WildfireApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Wildfire Alerts',
      theme: ThemeData(colorSchemeSeed: Colors.deepOrange), // 13. adımda profesyonelleşecek
      home: const AuthGate(), // giriş yoksa LoginScreen, varsa HomeScreen
    );
  }
}