import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildfire/core/theme/app_theme.dart';
import 'package:wildfire/features/alerts/alert_list_notifier.dart';
import 'package:wildfire/features/alerts/alert_models.dart';
import 'package:wildfire/features/alerts/alert_providers.dart';
import 'package:wildfire/features/alerts/summary_card.dart';

/// Özet kartını sahte bir özetle çizer (ağ yok): provider override = Spring testindeki @MockBean gibi
Future<ProviderContainer> _pump(WidgetTester tester, AlertSummary summary) async {
  final container = ProviderContainer(overrides: [
    alertSummaryProvider.overrideWith((ref) async => summary),
  ]);
  addTearDown(container.dispose);
  await tester.pumpWidget(UncontrolledProviderScope(
    container: container,
    child: MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: SummaryCard())),
  ));
  await tester.pump(); // Future tamamlansın
  return container;
}

void main() {
  testWidgets('tapping the Active tile selects the New filter', (tester) async {
    final container = await _pump(tester, AlertSummary(newCount: 7, last24hCount: 1, lastAlertAt: DateTime.now()));

    expect(container.read(alertFilterProvider), isNull); // başlangıç: All
    await tester.tap(find.text('Active'));
    expect(container.read(alertFilterProvider), AlertStatus.newAlert);
  });

  testWidgets('with no active alerts the tile is not tappable', (tester) async {
    final container = await _pump(tester, const AlertSummary(newCount: 0, last24hCount: 0, lastAlertAt: null));

    await tester.tap(find.text('Active'));
    expect(container.read(alertFilterProvider), isNull);
    expect(find.text('—'), findsOneWidget); // hiç alarm yok → Last alert boş
  });
}
