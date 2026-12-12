import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/server_config.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/theme_mode.dart';
import '../../core/widgets/section_label.dart';
import '../auth/auth_notifier.dart';
import '../notifications/notification_permission.dart';
import '../admin/users_screen.dart';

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
    final themeMode = ref.watch(themeModeProvider);

    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // Profil başlığı: büyük harf avatar, ad, rol rozeti (13.5)
        Center(
          child: Column(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: colors.primaryContainer,
                child: Text(_initial(user?.displayName),
                    style: text.headlineMedium?.copyWith(color: colors.onPrimaryContainer)),
              ),
              const Gap(AppSpacing.md),
              Text(user?.displayName ?? '', style: text.titleLarge),
              // Ad soyad varsa kullanıcı adı altında küçük: girişte bu yazılıyor
              if (user != null && user.displayName != user.username)
                Text(user.username, style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant)),
              const Gap(AppSpacing.xs),
              if (user != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2),
                  decoration: BoxDecoration(color: colors.surfaceContainerHighest, borderRadius: BorderRadius.circular(8)),
                  child: Text(user.isAdmin ? 'Admin' : 'Operator', style: text.labelMedium),
                ),
            ],
          ),
        ),
        const Gap(AppSpacing.lg),
        const SectionLabel('Server'),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: Text(server),
            // Adres oturum açıkken değiştirilemez: token o sunucuya ait (10. adım kararı)
            subtitle: const Text('To change it, sign out first.'),
          ),
        ),
        const SectionLabel('Notifications'),
        Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            leading: Icon(notificationsOn == false ? Icons.notifications_off : Icons.notifications_active),
            title: Text(switch (notificationsOn) {
              true => 'Fire alerts are on',
              false => 'Fire alerts are off',
              null => 'Checking…',
            }),
            subtitle: notificationsOn == false ? const Text('You will not be alerted about new fires.') : null,
            trailing: notificationsOn == false
                ? TextButton(
                    onPressed: () => ref.read(notificationPermissionProvider.notifier).enable(),
                    child: const Text('Enable'),
                  )
                : null,
          ),
        ),
        // Yönetim (15.4): sadece ADMIN görür. Asıl kontrol backend'de (OPERATOR çağırsa 403).
        if (user != null && user.isAdmin) ...[
          const SectionLabel('Administration'),
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              leading: const Icon(Icons.manage_accounts_outlined),
              title: const Text('Users'),
              subtitle: const Text('Activate, delete, invite'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const UsersScreen())),
            ),
          ),
        ],
        // Görünüm: seçim telefona kaydedilir, MaterialApp anında yeni temaya geçer (13.1)
        const SectionLabel('Appearance'),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto), label: Text('System')),
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode), label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode), label: Text('Dark')),
              ],
              selected: {themeMode},
              showSelectedIcon: false, // seçili segmentte ikonun yerine tik çıkmasın
              onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).select(s.first),
            ),
          ),
        ),
        const Gap(AppSpacing.xl),
        // Nötr buton (13.5 kararı): kırmızı sadece alarm; yanlışlığa karşı zaten onay penceresi var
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
