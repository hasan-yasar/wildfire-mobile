import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/server_config.dart';
import '../auth/auth_notifier.dart';
import '../notifications/notification_permission.dart';

/// Account sekmesi: kim olarak girildiği, bağlı sunucu, bildirim izni ve çıkış.
/// (12.4'e kadar bunlar sağ üstteki hesap menüsündeydi.)
class AccountTab extends ConsumerWidget {
  const AccountTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // AuthGate kabuğu sadece SignedIn iken gösterir; yine de güvenli olsun diye "is" kontrolü
    final auth = ref.watch(authProvider).value;
    final user = auth is SignedIn ? auth : null;
    final server = ref.watch(serverUrlProvider);
    final notificationsOn = ref.watch(notificationPermissionProvider).value; // null = henüz bilinmiyor

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: CircleAvatar(child: Text(_initial(user?.username))),
            title: Text(user?.username ?? ''),
            subtitle: Text(user == null ? '' : (user.isAdmin ? 'Admin' : 'Operator')),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.dns_outlined),
                title: const Text('Server'),
                // Adres oturum açıkken değiştirilemez: token o sunucuya ait (10. adım kararı)
                subtitle: Text('$server\nTo change it, sign out first.'),
                isThreeLine: true,
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(notificationsOn == false ? Icons.notifications_off : Icons.notifications_active),
                title: const Text('Notifications'),
                subtitle: Text(switch (notificationsOn) {
                  true => 'On',
                  false => 'Off: you will not be alerted about new fires',
                  null => '…',
                }),
                trailing: notificationsOn == false
                    ? TextButton(
                        onPressed: () => ref.read(notificationPermissionProvider.notifier).enable(),
                        child: const Text('Enable'),
                      )
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          onPressed: () => _confirmSignOut(context, ref),
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }

  static String _initial(String? username) =>
      (username == null || username.isEmpty) ? '?' : username.substring(0, 1).toUpperCase();

  /// Büyük bir buton yanlışlıkla basılabilir ve çıkış bildirimleri de durdurur: önce sor.
  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('This phone will stop receiving fire alerts until you sign in again.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authProvider.notifier).logout();
    }
  }
}
