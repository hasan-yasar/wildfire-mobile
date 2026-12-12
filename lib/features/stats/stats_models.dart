/// Backend'deki AlertStats'ın karşılığı (GET /api/alerts/stats, 13.8)
class AlertStats {
  const AlertStats({
    required this.days,
    required this.total,
    required this.fire,
    required this.smoke,
    required this.newCount,
    required this.acknowledgedCount,
    required this.falseAlarmCount,
    required this.falseAlarmRate,
    required this.avgDetectionSeconds,
    required this.avgResponseSeconds,
    required this.daily,
    required this.cameras,
  });

  final int days;
  final int total;
  final int fire;
  final int smoke;
  final int newCount;
  final int acknowledgedCount;
  final int falseAlarmCount;
  final double? falseAlarmRate;      // 0–1; işaretlenmiş alarm yoksa null
  final double? avgDetectionSeconds; // modelin ortalama tespit süresi; veri yoksa null
  final double? avgResponseSeconds;  // tespit → operatör işaretlemesi; veri yoksa null
  final List<DayCount> daily;        // pencerenin HER günü, eskiden yeniye
  final List<CameraCount> cameras;   // etkin bütün kameralar

  factory AlertStats.fromJson(Map<String, dynamic> json) => AlertStats(
        days: json['days'] as int,
        total: json['total'] as int,
        fire: json['fire'] as int,
        smoke: json['smoke'] as int,
        newCount: json['newCount'] as int,
        acknowledgedCount: json['acknowledgedCount'] as int,
        falseAlarmCount: json['falseAlarmCount'] as int,
        // JSON'da 0.5 double, ama 1 gibi tam sayı da gelebilir → num üzerinden çevir
        falseAlarmRate: (json['falseAlarmRate'] as num?)?.toDouble(),
        avgDetectionSeconds: (json['avgDetectionSeconds'] as num?)?.toDouble(),
        avgResponseSeconds: (json['avgResponseSeconds'] as num?)?.toDouble(),
        daily: [for (final d in json['daily'] as List) DayCount.fromJson(d as Map<String, dynamic>)],
        cameras: [for (final c in json['cameras'] as List) CameraCount.fromJson(c as Map<String, dynamic>)],
      );
}

class DayCount {
  const DayCount({required this.date, required this.fire, required this.smoke});

  final DateTime date; // sadece tarih ("2026-11-30"), saat yok
  final int fire;
  final int smoke;

  int get total => fire + smoke;

  factory DayCount.fromJson(Map<String, dynamic> json) => DayCount(
        date: DateTime.parse(json['date'] as String),
        fire: json['fire'] as int,
        smoke: json['smoke'] as int,
      );
}

class CameraCount {
  const CameraCount({required this.cameraId, required this.name, required this.fire, required this.smoke});

  final int cameraId;
  final String name;
  final int fire;
  final int smoke;

  int get total => fire + smoke;

  factory CameraCount.fromJson(Map<String, dynamic> json) => CameraCount(
        cameraId: json['cameraId'] as int,
        name: json['name'] as String,
        fire: json['fire'] as int,
        smoke: json['smoke'] as int,
      );
}
