import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wildfire/core/theme/app_theme.dart';
import 'package:wildfire/features/admin/admin_api.dart';
import 'package:wildfire/features/admin/admin_models.dart';
import 'package:wildfire/features/admin/users_screen.dart';
import 'package:wildfire/features/auth/auth_notifier.dart';

class _SignedInAsAdmin extends AuthNotifier {
  @override
  Future<AuthState> build() async => const SignedIn(username: 'admin', role: 'ADMIN');
}

AppUser _user(int id, String username, {String? first, String? last, String role = 'OPERATOR', bool enabled = true}) =>
    AppUser(
      id: id,
      username: username,
      firstName: first,
      lastName: last,
      role: role,
      enabled: enabled,
      createdAt: DateTime(2026, 12, 12),
    );

void main() {
  testWidgets('lists users and invites; own row has no switch or delete', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_SignedInAsAdmin.new),
        usersProvider.overrideWith((ref) async => [
              _user(1, 'admin', role: 'ADMIN'),
              _user(5, 'hasan.yasar', first: 'Hasan', last: 'YAŞAR'),
              _user(6, 'veli.kaya', first: 'Veli', last: 'Kaya', enabled: false),
            ]),
        invitesProvider.overrideWith((ref) async => [
              Invite(
                id: 7,
                codeHint: '64C9',
                role: 'OPERATOR',
                status: InviteStatus.used,
                createdBy: 'admin',
                createdAt: DateTime(2026, 12, 12),
                expiresAt: DateTime(2026, 12, 19),
                usedBy: 'hasan.yasar',
              ),
              Invite(
                id: 8,
                codeHint: 'K2PA',
                role: 'ADMIN',
                status: InviteStatus.active,
                createdBy: 'admin',
                createdAt: DateTime(2026, 12, 12),
                expiresAt: DateTime(2026, 12, 19),
                usedBy: null,
              ),
            ]),
      ],
      child: MaterialApp(theme: AppTheme.dark, home: const UsersScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Hasan YAŞAR'), findsOneWidget);
    expect(find.text('veli.kaya · Operator · Inactive'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(2)); // admin'in kendi satırında yok
    expect(find.byTooltip('Delete user'), findsNWidgets(2));

    expect(find.text('…64C9 · Operator'), findsOneWidget);
    expect(find.textContaining('Used by hasan.yasar', findRichText: true), findsOneWidget);
    expect(find.byTooltip('Revoke'), findsOneWidget); // sadece aktif kodda
  });

  testWidgets('Invite opens the role picker with Operator selected', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authProvider.overrideWith(_SignedInAsAdmin.new),
        usersProvider.overrideWith((ref) async => [_user(1, 'admin', role: 'ADMIN')]),
        invitesProvider.overrideWith((ref) async => const <Invite>[]),
      ],
      child: MaterialApp(theme: AppTheme.dark, home: const UsersScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('No invite codes'), findsOneWidget);

    await tester.tap(find.text('Invite'));
    await tester.pumpAndSettle();
    expect(find.text('Create invite code'), findsOneWidget);
    expect(find.text('Operators watch cameras and handle alerts.'), findsOneWidget);
    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Admins can also manage users and reopen alerts.'), findsOneWidget);
  });
}
