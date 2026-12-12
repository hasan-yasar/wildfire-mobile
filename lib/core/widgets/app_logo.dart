import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Uygulamanın logosu: turuncu→kırmızı gradyanlı yuvarlak kare içinde beyaz alev.
/// Giriş ekranında ve açılış ("Signing in…") ekranında; uygulama ikonu (13.7) da aynı tasarım.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.28), // Android ikonlarına benzer köşe
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandStart, AppColors.brandEnd],
        ),
        boxShadow: [
          BoxShadow(color: AppColors.brandEnd.withValues(alpha: 0.35), blurRadius: size * 0.3, offset: Offset(0, size * 0.08)),
        ],
      ),
      child: Icon(Icons.local_fire_department, color: Colors.white, size: size * 0.6),
    );
  }
}
