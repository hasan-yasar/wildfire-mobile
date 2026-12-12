import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildfire/core/theme/app_theme.dart';
import 'package:wildfire/core/widgets/status_view.dart';

/// StatusView'ı gerçek temamızla çizer (tema eksik bir şey isterse test patlar)
Widget _wrap(Widget child) => MaterialApp(theme: AppTheme.dark, home: Scaffold(body: child));

void main() {
  testWidgets('error view shows a friendly message and calls onRetry', (tester) async {
    var retries = 0;
    final error = DioException.connectionError(
      requestOptions: RequestOptions(path: '/api/alerts'),
      reason: 'Connection refused',
    );

    await tester.pumpWidget(_wrap(StatusView.error(title: 'Could not load alerts', error: error, onRetry: () => retries++)));

    expect(find.text('Could not load alerts'), findsOneWidget);
    // Teknik "Connection refused" değil, kullanıcıya yönelik metin
    expect(find.text('Cannot reach the server. Check the address and your network.'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    expect(retries, 1);
  });

  testWidgets('empty view has no Retry button', (tester) async {
    await tester.pumpWidget(_wrap(const StatusView(icon: Icons.notifications_none, title: 'No alerts yet')));

    expect(find.text('No alerts yet'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('compact error fits in a single card row', (tester) async {
    await tester.pumpWidget(_wrap(StatusView.error(
      title: 'Could not load the summary',
      error: Exception('x'),
      onRetry: () {},
      compact: true,
    )));

    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}
