import 'package:material_ui/material_ui.dart';

/// Boşluk ölçeği: ekranlar arası tutarlı "nefes". Rastgele 10, 20, 18 yerine sadece bu değerler kullanılır.
/// (Bileşenin kendi içindeki çok küçük ince ayarlar — rozet dolgusu gibi — buraya girmez.)
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Sekme ve sayfaların kenar boşluğu
  static const page = EdgeInsets.all(lg);

  /// Boş/hata/yükleniyor gibi ortalanmış içeriklerin boşluğu
  static const centered = EdgeInsets.all(xxl);
}

/// Dikey/yatay boşluk kısayolları: `const Gap(AppSpacing.lg)` = `SizedBox(height: 16, width: 16)`.
/// Column'da yükseklik, Row'da genişlik olarak çalışır (diğer yön zaten esner/önemsiz).
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size, width: size);
}
