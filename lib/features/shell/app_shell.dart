import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../account/account_tab.dart';
import '../alerts/alert_polling.dart';
import '../alerts/alert_providers.dart';
import '../alerts/alerts_tab.dart';
import '../cameras/cameras_tab.dart';
import '../notifications/foreground_messages.dart';
import '../notifications/notification_permission.dart';
import '../notifications/push_token_service.dart';

/// Alt çubuktaki sekmeler (sıra = NavigationBar'daki sıra)
enum ShellTab {
  cameras('Cameras', Icons.videocam_outlined, Icons.videocam),
  alerts('Alerts', Icons.notifications_outlined, Icons.notifications),
  account('Account', Icons.person_outline, Icons.person);

  const ShellTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Seçili sekme. Riverpod'da tutuyoruz (setState yerine) çünkü başka yerler de okuyacak:
/// 12.6'da kamera ızgarası "Cameras sekmesi görünür mü?" diye bakıp gizliyken yayınları durduracak.
/// autoDispose: çıkış yapınca kabukla birlikte silinir → tekrar girişte yine Cameras'tan başlar.
final shellTabProvider = NotifierProvider.autoDispose<ShellTabNotifier, ShellTab>(ShellTabNotifier.new);

class ShellTabNotifier extends Notifier<ShellTab> {
  @override
  ShellTab build() => ShellTab.cameras; // açılış sekmesi

  void select(ShellTab tab) => state = tab;
}

/// Giriş yapılmışken görünen kabuk: başlık + bildirim uyarısı + seçili sekme + alt çubuk.
/// Giriş yapılmış olduğu sürece ekranda kalan tek şey bu olduğu için, "oturum boyunca yaşaması gereken"
/// provider'lar (bildirim kaydı, ön plan bildirimleri) buraya bağlı. Spring benzetmesi: bu bean'lerin
/// ömrü (scope) artık kabuğun ömrü; çıkış yapınca kabuk kapanır, autoDispose onları da kapatır.
class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(shellTabProvider);

    // Uygulama açıkken gelen bildirimleri göster + listeyi/özeti yenile (11. adım; önceden HomeScreen'deydi)
    ref.watch(foregroundMessagesProvider);

    // Bildirimi gelmeyen alarmlar da görünsün: özet 5 sn'de bir, değişince liste
    ref.watch(alertPollingProvider);

    // Bildirim kaydı (PUT /api/devices). ref.listen provider'ı çalıştırır ve hatayı loglar; ekranı yeniden çizmez.
    ref.listen(pushRegistrationProvider, (_, next) {
      if (next case AsyncError(:final error)) {
        debugPrint('[PUSH] Registration failed: ${friendlyErrorMessage(error)}');
      }
    });

    // Alerts sekmesindeki rozet: bakılmamış (NEW) alarm sayısı. Özet zaten bunu veriyor; hata/yükleniyor → rozet yok.
    final newCount = ref.watch(alertSummaryProvider).value?.newCount ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text(tab.label)),
      body: Column(
        children: [
          // Hangi sekmede olursa olsun görünür: bildirimler kapalıysa yangını kaçırırsın
          const NotificationPermissionBanner(),
          Expanded(
            // IndexedStack: bütün sekmeler bellekte durur, sadece seçili olan çizilir.
            // Alerts'e dönünce kaydırma yeri ve filtre korunur (12.4 kararı).
            child: IndexedStack(
              index: tab.index,
              children: [
                // Gizli sekmeler TickerMode(false): içlerindeki canlı yayınlar ve animasyonlar durur
                for (final t in ShellTab.values) TickerMode(enabled: t == tab, child: _tabContent(t)),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab.index,
        onDestinationSelected: (i) => ref.read(shellTabProvider.notifier).select(ShellTab.values[i]),
        destinations: [
          for (final t in ShellTab.values)
            NavigationDestination(
              icon: _withBadge(t, Icon(t.icon), newCount),
              selectedIcon: _withBadge(t, Icon(t.selectedIcon), newCount),
              label: t.label,
            ),
        ],
      ),
    );
  }

  static Widget _tabContent(ShellTab tab) => switch (tab) {
        ShellTab.cameras => const CamerasTab(),
        ShellTab.alerts => const AlertsTab(),
        ShellTab.account => const AccountTab(),
      };

  static Widget _withBadge(ShellTab tab, Widget icon, int newCount) {
    if (tab != ShellTab.alerts) {
      return icon;
    }
    return Badge.count(count: newCount, isLabelVisible: newCount > 0, child: icon);
  }
}
