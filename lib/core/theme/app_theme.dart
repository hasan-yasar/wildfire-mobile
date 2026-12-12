import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'status_colors.dart';

/// Açık ve koyu temalar. İkisi de aynı fonksiyondan kurulur → sadece renkler farklı, şekiller/boyutlar aynı.
abstract final class AppTheme {
  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        primary: AppColors.primaryDark,
        background: AppColors.darkBackground,
        surfaceLow: AppColors.darkSurfaceLow,
        surface: AppColors.darkSurface,
        surfaceHigh: AppColors.darkSurfaceHigh,
        surfaceHighest: AppColors.darkSurfaceHighest,
        outline: AppColors.darkOutline,
        status: StatusColors.dark,
      );

  static ThemeData get light => _build(
        brightness: Brightness.light,
        primary: AppColors.primaryLight,
        background: AppColors.lightBackground,
        surfaceLow: AppColors.lightSurfaceLow,
        surface: AppColors.lightSurface,
        surfaceHigh: AppColors.lightSurfaceHigh,
        surfaceHighest: AppColors.lightSurfaceHighest,
        outline: AppColors.lightOutline,
        status: StatusColors.light,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color background,
    required Color surfaceLow,
    required Color surface,
    required Color surfaceHigh,
    required Color surfaceHighest,
    required Color outline,
    required StatusColors status,
  }) {
    // fromSeed ana renkten uyumlu tonlar (primaryContainer, onPrimary…) üretir;
    // ama yüzeyleri ve hata rengini kendimiz veriyoruz → seed'in pembe/mavi tonlu arka planı gelmez,
    // ve "error" bizim tek alarm kırmızımız olur.
    final scheme = ColorScheme.fromSeed(seedColor: primary, brightness: brightness).copyWith(
      primary: primary,
      error: status.alarm,
      onError: status.onAlarm,
      errorContainer: status.alarmContainer,
      onErrorContainer: status.onAlarmContainer,
      surface: background,
      surfaceContainerLowest: background,
      surfaceContainerLow: surfaceLow,
      surfaceContainer: surface,
      surfaceContainerHigh: surfaceHigh,
      surfaceContainerHighest: surfaceHighest,
      outlineVariant: outline,
      surfaceTint: Colors.transparent, // Material 3'ün yükseklikte yüzeyi ana renge boyamasını kapat
    );

    final shape12 = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    final textTheme = _textTheme(brightness, scheme);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Inter',
      textTheme: textTheme,
      scaffoldBackgroundColor: background,
      extensions: [status],
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0, // kaydırınca renk değiştirmesin
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 4),
        // Gölge yerine ince kenar: koyu temada gölge görünmez, kenar görünür
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: outline),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceLow,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
      ),
      badgeTheme: BadgeThemeData(backgroundColor: status.alarm, textColor: status.onAlarm),
      dividerTheme: DividerThemeData(color: outline, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 48), shape: shape12),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: shape12,
          side: BorderSide(color: outline),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        side: BorderSide(color: outline),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(side: BorderSide(color: outline)), // kartların kenarıyla aynı ton
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      dialogTheme: DialogThemeData(backgroundColor: surfaceHigh),
    );
  }

  /// Yazı rolleri. Widget'lar boyut/kalınlık uydurmaz, buradan rol ister:
  ///   titleLarge  → AppBar başlığı, büyük vurgu (özet kartı)
  ///   titleMedium → bölüm başlığı ("Recent alerts")
  ///   titleSmall  → kart başlığı ("Detection", "Theme")
  ///   bodyLarge/Medium → normal metin, bodySmall → ikincil bilgi
  ///   labelSmall  → rozet / chip yazısı
  static TextTheme _textTheme(Brightness brightness, ColorScheme scheme) {
    // Material'ın varsayılan boyutları (2021 ölçeği) + bizim renklerimiz; font ThemeData.fontFamily'den gelir
    final base = Typography.material2021(platform: TargetPlatform.android)
        .englishLike
        .merge(brightness == Brightness.dark ? Typography.material2021().white : Typography.material2021().black)
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface, fontFamily: 'Inter');

    TextStyle? tune(TextStyle? s, {double? size, FontWeight? weight, double? spacing}) => s?.copyWith(
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
          // Tabular rakamlar: her rakam aynı genişlikte → yüzdeler, saatler, "2 / 4" alt alta hizalı durur
          // ve sayı değişirken yazı titremez. Bu uygulamada metnin çoğu sayı olduğu için her yerde açık.
          fontFeatures: const [FontFeature.tabularFigures()],
        );

    return base.copyWith(
      headlineMedium: tune(base.headlineMedium, weight: FontWeight.w700, spacing: -0.5),
      headlineSmall: tune(base.headlineSmall, size: 22, weight: FontWeight.w600, spacing: -0.3),
      titleLarge: tune(base.titleLarge, size: 20, weight: FontWeight.w600, spacing: -0.2),
      titleMedium: tune(base.titleMedium, size: 16, weight: FontWeight.w600, spacing: 0),
      titleSmall: tune(base.titleSmall, size: 14, weight: FontWeight.w600, spacing: 0),
      bodyLarge: tune(base.bodyLarge, size: 16, spacing: 0),
      bodyMedium: tune(base.bodyMedium, size: 14, spacing: 0),
      bodySmall: tune(base.bodySmall, size: 12, spacing: 0)?.copyWith(color: scheme.onSurfaceVariant),
      labelLarge: tune(base.labelLarge, size: 14, weight: FontWeight.w600, spacing: 0.1),
      labelMedium: tune(base.labelMedium, size: 12, weight: FontWeight.w500, spacing: 0.2),
      labelSmall: tune(base.labelSmall, size: 11, weight: FontWeight.w600, spacing: 0.3),
    );
  }
}
