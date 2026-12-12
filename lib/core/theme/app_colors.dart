import 'package:material_ui/material_ui.dart';

/// Uygulamanın bütün renklerinin TEK kaynağı. Widget'lar bu sabitleri doğrudan değil,
/// tema üzerinden (`Theme.of(context).colorScheme` / `context.status`) kullanır;
/// burada sadece temanın kurulduğu ham değerler var.
abstract final class AppColors {
  // --- Anlam taşıyan renkler (iki temada da aynı) ---

  /// Tek alarm kırmızısı: kamera çerçevesi, NEW rozeti, bildirim rengi (backend'deki #D32F2F ile aynı).
  /// Kural: kırmızı SADECE alarm demek; buton/seçim gibi sıradan şeylerde kullanılmaz.
  static const alarm = Color(0xFFD32F2F);

  /// Duman (SMOKE) alarmı: kehribar. Yangından (kırmızı) ayırt edilsin ama yine "dikkat" desin.
  static const smoke = Color(0xFFFFA000);

  /// Kamera normal çalışıyor
  static const ok = Color(0xFF43A047);

  /// Flask'a ulaşılamıyor / bilinmiyor
  static const offline = Color(0xFF9E9E9E);

  // --- Marka (logo) gradyanı: turuncu → kırmızı. "Kırmızı = alarm" kuralının TEK istisnası:
  // sadece logoda (giriş/açılış ekranı, uygulama ikonu) kullanılır, uygulama içinde değil (13.6 kararı).
  static const brandStart = Color(0xFFFFA726);
  static const brandEnd = Color(0xFFE53935);

  // --- Ana renk (mavi): butonlar, seçili sekme, bağlantılar ---
  static const primaryLight = Color(0xFF1565C0);
  static const primaryDark = Color(0xFF7CB4F5); // koyu zeminde okunabilsin diye daha açık ton

  // --- Kamera başlık şeridi: iki temada da koyu (ofis kamera uygulaması görünümü) ---
  static const cameraHeader = Color(0xFF1F2933);

  // --- Koyu tema yüzeyleri (alttan üste: arka plan → kart → daha yüksek kart) ---
  static const darkBackground = Color(0xFF0E1217);
  static const darkSurfaceLow = Color(0xFF151A21);
  static const darkSurface = Color(0xFF1A2028);
  static const darkSurfaceHigh = Color(0xFF222A33);
  static const darkSurfaceHighest = Color(0xFF2B343F);
  static const darkOutline = Color(0xFF3A4552);

  // --- Açık tema yüzeyleri ---
  static const lightBackground = Color(0xFFF4F6F9);
  static const lightSurfaceLow = Color(0xFFFFFFFF);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightSurfaceHigh = Color(0xFFEDF0F4);
  static const lightSurfaceHighest = Color(0xFFE2E7ED);
  static const lightOutline = Color(0xFFD5DBE3);
}
