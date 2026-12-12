import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/features/alerts/alert_models.dart';
import 'package:wildfire/features/alerts/alerts_tab.dart';

import 'alert_models_test.dart' show sampleAlertJson;

/// receivedAt'i verilen yerel saate ayarlanmış örnek alarm
Alert _alertAt(int id, DateTime local) =>
    Alert.fromJson({...sampleAlertJson(), 'id': id, 'receivedAt': local.toUtc().toIso8601String()});

void main() {
  test('groupByDay keeps order and splits on calendar day changes', () {
    final alerts = [
      _alertAt(5, DateTime(2026, 12, 12, 9, 0)),
      _alertAt(4, DateTime(2026, 12, 12, 0, 10)),
      _alertAt(3, DateTime(2026, 12, 11, 23, 50)), // 20 dk önce ama başka gün
      _alertAt(2, DateTime(2026, 12, 1, 21, 32)),
      _alertAt(1, DateTime(2026, 12, 1, 16, 9)),
    ];

    final groups = groupByDay(alerts);

    expect(groups.map((g) => g.map((a) => a.id).toList()).toList(), [
      [5, 4],
      [3],
      [2, 1],
    ]);
  });

  test('groupByDay on an empty list gives no groups', () {
    expect(groupByDay(const []), isEmpty);
  });
}
