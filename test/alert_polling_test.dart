import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wildfire/core/api/page_response.dart';
import 'package:wildfire/features/alerts/alert_api.dart';
import 'package:wildfire/features/alerts/alert_list_notifier.dart';
import 'package:wildfire/features/alerts/alert_models.dart';
import 'package:wildfire/features/alerts/alert_polling.dart';
import 'package:wildfire/features/alerts/alert_providers.dart';

/// Sunucudaki alarm sayısı testin içinden artırılabilen sahte API (id'ler 1..count, en yeni üstte)
class _FakeAlertApi implements AlertApi {
  _FakeAlertApi(this.count);

  int count;

  @override
  Future<AlertSummary> summary() async =>
      AlertSummary(newCount: count, last24hCount: count, lastAlertAt: DateTime(2026, 12, 15).add(Duration(seconds: count)));

  @override
  Future<PageResponse<Alert>> list({AlertStatus? status, int page = 0, int size = 20}) async {
    final ids = [for (var id = count; id > 0; id--) id].skip(page * size).take(size).toList();
    return PageResponse.fromJson({
      'items': [
        for (final id in ids)
          {
            'id': id, 'cameraId': 4, 'cameraName': 'South Watchtower', 'type': 'FIRE', 'confidence': 0.8,
            'detectedAt': '2026-12-15T14:00:00Z', 'receivedAt': '2026-12-15T14:00:01Z', 'status': 'NEW', 'hasImage': false,
          },
      ],
      'page': page, 'size': size, 'totalElements': count, 'hasNext': (page + 1) * size < count,
    }, Alert.fromJson);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  List<int> ids(ProviderContainer c) => c.read(alertListProvider(null)).value!.items.map((a) => a.id).toList();

  testWidgets('new alert without a push updates the badge count and the list', (tester) async {
    final api = _FakeAlertApi(3);
    final container = ProviderContainer(overrides: [alertApiProvider.overrideWithValue(api)]);
    container.listen(alertListProvider(null), (_, _) {});
    container.listen(alertPollingProvider, (_, _) {});
    await tester.pump();
    await tester.pump();
    expect(ids(container), [3, 2, 1]);

    api.count = 4; // alarm kaydedildi, bildirim gelmedi
    await tester.pump(const Duration(seconds: 5));
    await tester.pump();
    await tester.pump();

    expect(container.read(alertSummaryProvider).value!.newCount, 4);
    expect(ids(container), [4, 3, 2, 1]);
    container.dispose();
  });

  testWidgets('refreshTop keeps loaded pages, but resets when there would be a gap', (tester) async {
    final api = _FakeAlertApi(50);
    final container = ProviderContainer(overrides: [alertApiProvider.overrideWithValue(api)]);
    container.listen(alertListProvider(null), (_, _) {});
    await tester.pump();
    final notifier = container.read(alertListProvider(null).notifier);
    await notifier.loadMore();
    expect(ids(container).length, 40);

    api.count = 52;
    await notifier.refreshTop();
    expect(ids(container), [for (var id = 52; id >= 11; id--) id]);

    api.count = 100; // 20'den çok yeni alarm
    await notifier.refreshTop();
    expect(ids(container), [for (var id = 100; id > 80; id--) id]);
    await notifier.loadMore();
    expect(ids(container).last, 61);
    container.dispose();
  });
}
