/// Backend: AlertType { FIRE, SMOKE }
enum AlertType {
  fire('FIRE'),
  smoke('SMOKE');

  const AlertType(this.wire);
  final String wire; // backend'in JSON'daki adı

  static AlertType fromWire(String value) => values.firstWhere(
        (t) => t.wire == value,
    orElse: () => throw FormatException('Unknown alert type: $value'),
  );
}

/// Backend: AlertStatus { NEW, ACKNOWLEDGED, FALSE_ALARM }
enum AlertStatus {
  newAlert('NEW'), // "new" Dart'ta ayrılmış bir kelime, değişken adı olamıyor
  acknowledged('ACKNOWLEDGED'),
  falseAlarm('FALSE_ALARM');

  const AlertStatus(this.wire);
  final String wire; // backend'in JSON'daki adı (PATCH isteğinde de bu gönderilir)

  static AlertStatus fromWire(String value) => values.firstWhere(
        (s) => s.wire == value,
    orElse: () => throw FormatException('Unknown alert status: $value'),
  );
}

/// Backend'deki AlertResponse'un karşılığı
class Alert {
  const Alert({
    required this.id,
    required this.cameraId,
    required this.cameraName,
    required this.type,
    required this.confidence,
    required this.persistenceHits,
    required this.windowSize,
    required this.growthRatio,
    required this.timeToDetectionSec,
    required this.detectedAt,
    required this.receivedAt,
    required this.status,
    required this.handledBy,
    required this.handledAt,
    required this.hasImage,
  });

  final int id;
  final int cameraId;
  final String cameraName;
  final AlertType type;
  final double confidence;
  final int? persistenceHits;       // null olabilir (örn. elle eklenen #3)
  final int? windowSize;            // null olabilir
  final double? growthRatio;        // null olabilir
  final double? timeToDetectionSec; // null olabilir
  final DateTime detectedAt;        // telefonun yerel saati
  final DateTime receivedAt;        // telefonun yerel saati
  final AlertStatus status;
  final String? handledBy;          // henüz müdahale edilmediyse null
  final DateTime? handledAt;        // henüz müdahale edilmediyse null
  final bool hasImage;              // fotoğraf sadece true ise istenecek

  factory Alert.fromJson(Map<String, dynamic> json) {
    return Alert(
      id: json['id'] as int,
      cameraId: json['cameraId'] as int,
      cameraName: json['cameraName'] as String,
      type: AlertType.fromWire(json['type'] as String),
      confidence: _toDouble(json['confidence']),
      persistenceHits: json['persistenceHits'] as int?,
      windowSize: json['windowSize'] as int?,
      growthRatio: _toDoubleOrNull(json['growthRatio']),
      timeToDetectionSec: _toDoubleOrNull(json['timeToDetectionSec']),
      detectedAt: _toLocalTime(json['detectedAt']),
      receivedAt: _toLocalTime(json['receivedAt']),
      status: AlertStatus.fromWire(json['status'] as String),
      handledBy: json['handledBy'] as String?,
      handledAt: _toLocalTimeOrNull(json['handledAt']),
      hasImage: json['hasImage'] as bool,
    );
  }
}

/// Ana ekrandaki durum kartı (backend: AlertSummary)
class AlertSummary {
  const AlertSummary({
    required this.newCount,
    required this.last24hCount,
    required this.lastAlertAt,
  });

  final int newCount;          // aktif (NEW) alarm sayısı
  final int last24hCount;      // son 24 saatteki alarm sayısı
  final DateTime? lastAlertAt; // hiç alarm yoksa null

  factory AlertSummary.fromJson(Map<String, dynamic> json) {
    return AlertSummary(
      newCount: json['newCount'] as int,
      last24hCount: json['last24hCount'] as int,
      lastAlertAt: _toLocalTimeOrNull(json['lastAlertAt']),
    );
  }
}

// --- JSON yardımcıları (sadece bu dosyada) ---

// JSON'da 1 gelirse int, 1.5 gelirse double olur; num ikisini de kapsar
double _toDouble(Object? value) => (value as num).toDouble();
double? _toDoubleOrNull(Object? value) => (value as num?)?.toDouble();

// Backend UTC gönderiyor ("...Z") → telefonun saat dilimine çevir
DateTime _toLocalTime(Object? value) => DateTime.parse(value as String).toLocal();
DateTime? _toLocalTimeOrNull(Object? value) => value == null ? null : _toLocalTime(value);