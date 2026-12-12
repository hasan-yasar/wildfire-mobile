import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildfire/core/theme/app_theme.dart';
import 'package:wildfire/features/auth/register_screen.dart';

void main() {
  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(theme: AppTheme.dark, home: const RegisterScreen()),
    ));
  }

  Future<void> fill(WidgetTester tester, String label, String value) =>
      tester.enterText(find.widgetWithText(TextFormField, label), value);

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Create account'));
    await tester.tap(find.widgetWithText(FilledButton, 'Create account'));
    await tester.pump();
  }

  testWidgets('empty form shows a message for every field', (tester) async {
    await pump(tester);
    await submit(tester);
    expect(find.text('Enter your first name'), findsOneWidget);
    expect(find.text('Enter your last name'), findsOneWidget);
    expect(find.text('The code has 8 characters, like K7QM-2XPA'), findsOneWidget);
    expect(find.text('Use at least 12 characters'), findsOneWidget);
  });

  testWidgets('invite code is upper-cased and mismatched passwords are caught', (tester) async {
    await pump(tester);
    await fill(tester, 'First name', 'Çağla');
    await fill(tester, 'Last name', 'Güneş');
    await fill(tester, 'Invite code', 'k7qm-2xpa');
    await fill(tester, 'Password', 'correct-horse-battery');
    await fill(tester, 'Confirm password', 'correct-horse-battery!');
    await submit(tester);

    expect(find.text('K7QM-2XPA'), findsOneWidget);
    expect(find.text('Use letters only'), findsNothing); // Türkçe harfler geçerli
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('names with digits are rejected', (tester) async {
    await pump(tester);
    await fill(tester, 'First name', 'Ali2');
    await submit(tester);
    expect(find.text('Use letters only'), findsOneWidget);
  });
}
