import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/core/api/page_response.dart';
import 'package:wildfire/features/alerts/alert_models.dart';

/// Backend'in 8. adımdaki gerçek çıktısı (alarm #9). jsonDecode da tam bu yapıyı üretir.
Map<String, dynamic> sampleAlertJson() => {
  'id': 9,
  'cameraId': 1,
  'cameraName': 'North Pine Forest',
  'type': 'FIRE',
  'confidence': 0.48,
  'persistenceHits': 12,
  'windowSize': 12,
  'growthRatio': 11.31,
  'timeToDetectionSec': 3.57,
  'detectedAt': '2026-12-01T13:09:49Z',
  'receivedAt': '2026-12-01T13:09:50.177195Z',
  'status': 'NEW',
  'handledBy': null,
  'handledAt': null,
  'hasImage': true,
};

void main() {
  group('Alert.fromJson', () {
    test('parses a real alert from the backend', () {
      final alert = Alert.fromJson(sampleAlertJson());

      expect(alert.id, 9);
      expect(alert.cameraName, 'North Pine Forest');
      expect(alert.type, AlertType.fire);
      expect(alert.status, AlertStatus.newAlert);
      expect(alert.growthRatio, 11.31);
      expect(alert.hasImage, isTrue);
      expect(alert.handledAt, isNull);
      // Model yerel saat tutuyor; UTC'ye geri çevirince backend'in gönderdiği an çıkmalı (mikrosaniye dahil)
      expect(alert.receivedAt.toUtc(), DateTime.utc(2026, 12, 1, 13, 9, 50, 177, 195));
    });

    test('accepts null temporal metrics (like the manually inserted alert #3)', () {
      final json = sampleAlertJson()
        ..['persistenceHits'] = null
        ..['windowSize'] = null
        ..['growthRatio'] = null
        ..['timeToDetectionSec'] = null;

      final alert = Alert.fromJson(json);

      expect(alert.persistenceHits, isNull);
      expect(alert.growthRatio, isNull);
    });

    test('accepts whole numbers in double fields', () {
      final alert = Alert.fromJson(sampleAlertJson()..['confidence'] = 1);
      expect(alert.confidence, 1.0);
    });

    test('rejects an unknown status', () {
      final json = sampleAlertJson()..['status'] = 'BURNING';
      expect(() => Alert.fromJson(json), throwsFormatException);
    });
  });

  test('PageResponse.fromJson converts every item', () {
    final page = PageResponse.fromJson({
      'items': [sampleAlertJson(), sampleAlertJson()..['id'] = 8],
      'page': 0,
      'size': 20,
      'totalElements': 7,
      'hasNext': false,
    }, Alert.fromJson);

    expect(page.items.map((a) => a.id), [9, 8]);
    expect(page.totalElements, 7);
    expect(page.hasNext, isFalse);
  });

  test('AlertSummary.fromJson allows a missing last alert time', () {
    final summary = AlertSummary.fromJson({
      'newCount': 0,
      'last24hCount': 0,
      'lastAlertAt': null,
    });
    expect(summary.lastAlertAt, isNull);
  });
}