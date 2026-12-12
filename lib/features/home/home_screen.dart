import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../alerts/alert_list_notifier.dart';
import '../alerts/alert_models.dart';
import '../alerts/alert_providers.dart';
import '../alerts/alert_tile.dart';
import '../auth/auth_notifier.dart';
import '../notifications/foreground_messages.dart';
import '../notifications/notification_permission.dart';
import '../notifications/push_token_service.dart';
import 'summary_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(alertFilterProvider);
    final alerts = ref.watch(alertListProvider(filter)); // seçili filtrenin listesi

    // Uygulama açıkken gelen bildirimleri göster + listeyi yenile (provider HomeScreen'le birlikte yaşar)
    ref.watch(foregroundMessagesProvider);

    // Bildirim kaydı: HomeScreen açık olduğu sürece (= giriş yapılmışken) provider canlı kalır.
    // ref.listen hem provider'ı çalıştırır hem de hatasını loglamamızı sağlar; ekranı yeniden çizmez.
    ref.listen(pushRegistrationProvider, (_, next) {
      if (next case AsyncError(:final error)) {
        debugPrint('[PUSH] Registration failed: ${friendlyErrorMessage(error)}');
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Wildfire Alerts'),
        // Sunucu adresi ayarı giriş ekranına taşındı: oturum açıkken adres değişirse token o sunucuya ait olmaz
        actions: const [_AccountMenu()],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(alertSummaryProvider);
          ref.invalidate(alertListProvider); // parametresiz: family'nin bütün örnekleri
          try {
            await Future.wait([
              ref.read(alertSummaryProvider.future),
              ref.read(alertListProvider(filter).future),
            ]);
          } catch (_) {
            // Hatalar kartlarda gösteriliyor
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const NotificationPermissionBanner(), // izin yoksa uyarı; varsa yer kaplamaz
            const SummaryCard(),
            const SizedBox(height: 24),
            Text('Recent alerts', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            _FilterChips(selected: filter),
            const SizedBox(height: 8),
            ...alerts.when(
              data: (list) => [
                if (list.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(filter == null
                          ? 'No alerts yet'
                          : 'No alerts with status "${filter.label}"'),
                    ),
                  ),
                for (final alert in list.items) AlertTile(alert: alert),
                if (list.loadMoreError != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      friendlyErrorMessage(list.loadMoreError!),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                if (list.hasNext)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Center(
                      child: list.isLoadingMore
                          ? const CircularProgressIndicator()
                          : OutlinedButton(
                        onPressed: () => ref.read(alertListProvider(filter).notifier).loadMore(),
                        child: const Text('Load more'),
                      ),
                    ),
                  ),
              ],
              loading: () => [
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ],
              error: (error, _) => [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.cloud_off),
                    title: const Text('Could not load alerts'),
                    subtitle: Text(friendlyErrorMessage(error)),
                    trailing: IconButton(
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Retry',
                      onPressed: () => ref.invalidate(alertListProvider(filter)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// All / New / Acknowledged / False alarm
class _FilterChips extends ConsumerWidget {
  const _FilterChips({required this.selected});

  final AlertStatus? selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // null ("All") + enum'daki bütün durumlar
    const options = <AlertStatus?>[null, ...AlertStatus.values];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal, // dar ekranda yana kaydırılabilsin
      child: Row(
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(option?.label ?? 'All'),
                selected: selected == option,
                onSelected: (_) => ref.read(alertFilterProvider.notifier).select(option),
              ),
            ),
        ],
      ),
    );
  }
}
/// Sağ üstteki hesap menüsü: kim olarak girildiği + çıkış
class _AccountMenu extends ConsumerWidget {
  const _AccountMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // AuthGate bu ekranı sadece SignedIn iken gösterir; yine de güvenli olsun diye "is" kontrolü
    final auth = ref.watch(authProvider).value;
    final user = auth is SignedIn ? auth : null;

    return PopupMenuButton<void>(
      icon: const Icon(Icons.account_circle),
      tooltip: 'Account',
      itemBuilder: (context) => [
        PopupMenuItem<void>(
          enabled: false, // sadece bilgi
          child: ListTile(
            leading: const Icon(Icons.person),
            title: Text(user?.username ?? ''),
            subtitle: Text(user == null ? '' : (user.isAdmin ? 'Admin' : 'Operator')),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem<void>(
          onTap: () => ref.read(authProvider.notifier).logout(),
          child: const ListTile(leading: Icon(Icons.logout), title: Text('Sign out')),
        ),
      ],
    );
  }
}
