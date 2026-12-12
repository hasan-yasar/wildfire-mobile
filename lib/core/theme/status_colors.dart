import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Material'ın ColorScheme'inde olmayan, bu uygulamaya özel renk rolleri (alarm, duman, normal, çevrimdışı…).
/// ThemeExtension: temaya kendi alanlarımızı eklemenin resmi yolu. Açık/koyu temada farklı değer verilebilir
/// ve tema değişirken (lerp) yumuşak geçiş yapar.
/// Kullanım: `context.status.smoke`
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.alarm,
    required this.onAlarm,
    required this.alarmContainer,
    required this.onAlarmContainer,
    required this.smoke,
    required this.onSmoke,
    required this.smokeContainer,
    required this.onSmokeContainer,
    required this.ok,
    required this.offline,
    required this.cameraHeader,
    required this.onCameraHeader,
  });

  final Color alarm;            // dolgu: rozet, çerçeve, başlık şeridi
  final Color onAlarm;          // alarm dolgusunun üstündeki yazı
  final Color alarmContainer;   // hafif kırmızı zemin (özet kartı, ikon arka planı)
  final Color onAlarmContainer;
  final Color smoke;
  final Color onSmoke;
  final Color smokeContainer;
  final Color onSmokeContainer;
  final Color ok;
  final Color offline;
  final Color cameraHeader;     // ızgaradaki kamera başlığı (iki temada da koyu)
  final Color onCameraHeader;

  static const dark = StatusColors(
    alarm: AppColors.alarm,
    onAlarm: Colors.white,
    alarmContainer: Color(0xFF3D1616),
    onAlarmContainer: Color(0xFFFFB4AB),
    smoke: AppColors.smoke,
    onSmoke: Color(0xFF2A1C00),
    smokeContainer: Color(0xFF3A2C0A),
    onSmokeContainer: Color(0xFFFFD580),
    ok: Color(0xFF5CC46A), // koyu zeminde biraz daha parlak yeşil
    offline: AppColors.offline,
    cameraHeader: AppColors.cameraHeader,
    onCameraHeader: Colors.white,
  );

  static const light = StatusColors(
    alarm: AppColors.alarm,
    onAlarm: Colors.white,
    alarmContainer: Color(0xFFFDE4E1),
    onAlarmContainer: Color(0xFF8C1D18),
    smoke: AppColors.smoke,
    onSmoke: Color(0xFF2A1C00),
    smokeContainer: Color(0xFFFFF0CC),
    onSmokeContainer: Color(0xFF6B4A00),
    ok: AppColors.ok,
    offline: AppColors.offline,
    cameraHeader: AppColors.cameraHeader,
    onCameraHeader: Colors.white,
  );

  @override
  StatusColors copyWith({
    Color? alarm,
    Color? onAlarm,
    Color? alarmContainer,
    Color? onAlarmContainer,
    Color? smoke,
    Color? onSmoke,
    Color? smokeContainer,
    Color? onSmokeContainer,
    Color? ok,
    Color? offline,
    Color? cameraHeader,
    Color? onCameraHeader,
  }) {
    return StatusColors(
      alarm: alarm ?? this.alarm,
      onAlarm: onAlarm ?? this.onAlarm,
      alarmContainer: alarmContainer ?? this.alarmContainer,
      onAlarmContainer: onAlarmContainer ?? this.onAlarmContainer,
      smoke: smoke ?? this.smoke,
      onSmoke: onSmoke ?? this.onSmoke,
      smokeContainer: smokeContainer ?? this.smokeContainer,
      onSmokeContainer: onSmokeContainer ?? this.onSmokeContainer,
      ok: ok ?? this.ok,
      offline: offline ?? this.offline,
      cameraHeader: cameraHeader ?? this.cameraHeader,
      onCameraHeader: onCameraHeader ?? this.onCameraHeader,
    );
  }

  /// Tema değişirken iki renk grubu arasında ara değer (MaterialApp geçişi animasyonlu yapar)
  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return StatusColors(
      alarm: mix(alarm, other.alarm),
      onAlarm: mix(onAlarm, other.onAlarm),
      alarmContainer: mix(alarmContainer, other.alarmContainer),
      onAlarmContainer: mix(onAlarmContainer, other.onAlarmContainer),
      smoke: mix(smoke, other.smoke),
      onSmoke: mix(onSmoke, other.onSmoke),
      smokeContainer: mix(smokeContainer, other.smokeContainer),
      onSmokeContainer: mix(onSmokeContainer, other.onSmokeContainer),
      ok: mix(ok, other.ok),
      offline: mix(offline, other.offline),
      cameraHeader: mix(cameraHeader, other.cameraHeader),
      onCameraHeader: mix(onCameraHeader, other.onCameraHeader),
    );
  }
}

/// Kısayol: `Theme.of(context).extension<StatusColors>()!` yerine `context.status`
extension StatusColorsContext on BuildContext {
  StatusColors get status => Theme.of(this).extension<StatusColors>()!;
}
