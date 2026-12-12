import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildfire/core/format/time_format.dart';
import 'package:wildfire/core/theme/app_colors.dart';
import 'package:wildfire/core/theme/app_theme.dart';
import 'package:wildfire/features/stats/stats_models.dart';
import 'package:wildfire/features/stats/stats_providers.dart';
import 'package:wildfire/features/stats/stats_section.dart';

// Backend'in gerçek cevabının kısaltılmışı (curl ile alınan 30 günlük örnekten)
Map<String, dynamic> sampleStatsJson({int total = 8}) => {
      'days': 30,
      'timeZone': 'Europe/Istanbul',
      'fromDate': '2026-11-13',
      'toDate': '2026-12-12',
      'total': total,
      'fire': total == 0 ? 0 : 6,
      'smoke': total == 0 ? 0 : 2,
      'newCount': 6,
      'acknowledgedCount': 1,
      'falseAlarmCount': 1,
      'falseAlarmRate': total == 0 ? null : 0.5,
      'avgDetectionSeconds': total == 0 ? null : 3.9714,
      'avgResponseSeconds': total == 0 ? null : 600112.18,
      'daily': [
        {'date': '2026-11-30', 'fire': total == 0 ? 0 : 2, 'smoke': total == 0 ? 0 : 2},
        {'date': '2026-12-01', 'fire': total == 0 ? 0 : 4, 'smoke': 0},
      ],
      'cameras': [
        {'cameraId': 1, 'name': 'North Pine Forest', 'fire': total == 0 ? 0 : 4, 'smoke': 0},
        {'cameraId': 4, 'name': 'South Watchtower', 'fire': 0, 'smoke': 0},
      ],
    };

void main() {
  test('formatDurationShort picks a readable unit', () {
    expect(formatDurationShort(3.9714), '4.0 s');
    expect(formatDurationShort(42), '42 s');
    expect(formatDurationShort(240), '4.0 min');
    expect(formatDurationShort(2520), '42 min');
    expect(formatDurationShort(600112.18), '6.9 d');
  });

  test('AlertStats parses the backend response, nulls included', () {
    final s = AlertStats.fromJson(sampleStatsJson());
    expect(s.total, 8);
    expect(s.falseAlarmRate, 0.5);
    expect(s.daily.first.date, DateTime(2026, 11, 30));
    expect(s.daily.first.total, 4);
    expect(s.cameras.last.total, 0);

    final empty = AlertStats.fromJson(sampleStatsJson(total: 0));
    expect(empty.falseAlarmRate, isNull);
    expect(empty.avgDetectionSeconds, isNull);
  });

  Future<void> pumpSection(WidgetTester tester, Map<String, dynamic> json) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [alertStatsProvider.overrideWith((ref) async => AlertStats.fromJson(json))],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(body: SingleChildScrollView(child: StatsSection())),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('StatsSection shows the summary cards and both charts', (tester) async {
    await pumpSection(tester, sampleStatsJson());
    expect(find.text('6 fire · 2 smoke'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('4.0 s'), findsOneWidget);
    expect(find.text('6.9 d'), findsOneWidget);
    expect(find.text('Detections per day'), findsOneWidget);
    expect(find.text('North Pine Forest'), findsOneWidget);
    expect(find.text('30D'), findsOneWidget);

    // Kamera çubuğu gerçekten çizilmeli: kırmızı parça 8 px yüksekliğinde olsun (0 px hatası, 13.8)
    final fireSegment = find.byWidgetPredicate((w) => w is ColoredBox && w.color == AppColors.alarm && w.child == null);
    expect(fireSegment, findsWidgets);
    expect(tester.getSize(fireSegment.first).height, 8);
  });

  testWidgets('StatsSection with no detections shows dashes and an empty chart note', (tester) async {
    await pumpSection(tester, sampleStatsJson(total: 0));
    expect(find.text('—'), findsNWidgets(3));
    expect(find.text('No detections in the last 30 days'), findsOneWidget);
  });
}
