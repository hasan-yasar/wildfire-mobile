import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildfire/core/api/page_response.dart';
import 'package:wildfire/core/theme/app_theme.dart';
import 'package:wildfire/features/alerts/alert_api.dart';
import 'package:wildfire/features/alerts/alert_models.dart';
import 'package:wildfire/features/alerts/alerts_tab.dart';
import 'package:wildfire/features/auth/auth_notifier.dart';
import 'package:wildfire/features/cameras/camera_api.dart';

import 'alert_models_test.dart' show sampleAlertJson;

class _SignedInAs extends AuthNotifier {
  _SignedInAs(this.role);

  final String role;

  @override
  Future<AuthState> build() async => SignedIn(username: 'someone', role: role);
}

class _FakeAlertApi implements AlertApi {
  List<int> ids = [33, 34, 35];
  final deleted = <List<int>>[];

  @override
  Future<AlertSummary> summary() async => AlertSummary(newCount: ids.length, last24hCount: 0, lastAlertAt: null);

  @override
  Future<PageResponse<Alert>> list({AlertStatus? status, int page = 0, int size = 20}) async => PageResponse.fromJson({
        'items': [
          for (final id in ids.reversed)
            {...sampleAlertJson(), 'id': id, 'cameraName': 'Cam $id', 'status': id == 33 ? 'FALSE_ALARM' : 'NEW'},
        ],
        'page': 0, 'size': 20, 'totalElements': ids.length, 'hasNext': false,
      }, Alert.fromJson);

  @override
  Future<void> delete(List<int> toDelete) async {
    deleted.add(toDelete);
    ids = ids.where((id) => !toDelete.contains(id)).toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_FakeAlertApi> _pump(WidgetTester tester, String role) async {
  tester.view.physicalSize = const Size(1080, 2400);
  addTearDown(tester.view.reset);
  final api = _FakeAlertApi();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      authProvider.overrideWith(() => _SignedInAs(role)),
      alertApiProvider.overrideWithValue(api),
      camerasProvider.overrideWith((ref) async => const <Camera>[]),
    ],
    child: MaterialApp(theme: AppTheme.dark, home: const Scaffold(body: AlertsTab())),
  ));
  await tester.pumpAndSettle();
  return api;
}

void main() {
  testWidgets('admin selects alerts, is warned about unreviewed ones, and deletes them', (tester) async {
    final api = await _pump(tester, 'ADMIN');

    await tester.longPress(find.text('Cam 35'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cam 33')); // seçim açıkken dokunmak detayı açmaz, seçer
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete selected alerts'));
    await tester.pumpAndSettle();
    expect(find.text('Delete 2 alerts?'), findsOneWidget);
    expect(find.textContaining('1 of them has not been reviewed yet.'), findsOneWidget);
    expect(api.deleted, isEmpty); // onaydan önce istek yok

    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(api.deleted.single.toSet(), {33, 35});
    expect(find.text('Cam 35'), findsNothing);
    expect(find.text('Cam 34'), findsOneWidget);
    expect(find.text('2 selected'), findsNothing);
  });

  testWidgets('operator cannot start a selection', (tester) async {
    await _pump(tester, 'OPERATOR');
    await tester.longPress(find.text('Cam 35'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Delete selected alerts'), findsNothing);
  });
}
