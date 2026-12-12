import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/theme/app_spacing.dart';

/// Bildirim izni verildi mi? (Android 13+ POST_NOTIFICATIONS; daha eski sürümlerde her zaman true)
/// build() sadece durumu OKUR, pencere açmaz: ayarlardan dönünce invalidate edip tekrar okuyabilelim.
final notificationPermissionProvider =
    AsyncNotifierProvider.autoDispose<NotificationPermissionNotifier, bool>(NotificationPermissionNotifier.new);

class NotificationPermissionNotifier extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async => (await Permission.notification.status).isGranted;

  /// Girişten sonra bir kez: izin hiç sorulmadıysa (ya da bir kez reddedildiyse) Android penceresini göster.
  /// Kalıcı reddedildiyse (permanentlyDenied) pencere zaten açılamaz; şerit görünür.
  Future<void> requestIfNeeded() async {
    final status = await Permission.notification.status;
    if (status.isDenied) {
      final result = await Permission.notification.request();
      state = AsyncData(result.isGranted);
    }
  }

  /// Şeritteki "Enable": önce tekrar sor; Android artık pencere göstermiyorsa uygulamanın ayar sayfasını aç.
  /// Kullanıcı ayarlardan dönünce şerit (AppLifecycleListener) durumu yeniden okur.
  Future<void> enable() async {
    final result = await Permission.notification.request();
    if (!result.isGranted) {
      await openAppSettings();
    }
    state = AsyncData(result.isGranted);
  }
}

/// Kabuğun (AppShell) başlığının altındaki uyarı, her sekmede görünür: bildirimler kapalıysa görünür, açıksa yer kaplamaz.
/// Ayrıca ilk açılışta izni ister (11. adım kararı: girişten hemen sonra).
class NotificationPermissionBanner extends ConsumerStatefulWidget {
  const NotificationPermissionBanner({super.key});

  @override
  ConsumerState<NotificationPermissionBanner> createState() => _NotificationPermissionBannerState();
}

class _NotificationPermissionBannerState extends ConsumerState<NotificationPermissionBanner> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // İzin penceresini ilk çizimden SONRA aç (build sırasında yan etki yapılmaz)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationPermissionProvider.notifier).requestIfNeeded();
    });
    // Kullanıcı sistem ayarlarından uygulamaya dönünce izni yeniden oku
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(notificationPermissionProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final granted = ref.watch(notificationPermissionProvider).value;
    // Henüz bilinmiyor (null) ya da izin var → hiçbir şey gösterme
    if (granted != false) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 0),
      child: Card(
        color: colors.errorContainer,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.sm, AppSpacing.sm),
          child: Row(
            children: [
              Icon(Icons.notifications_off, color: colors.onErrorContainer),
              const Gap(AppSpacing.md),
              Expanded(
                child: Text(
                  'Notifications are off. You will not be alerted about new fires.',
                  style: TextStyle(color: colors.onErrorContainer),
                ),
              ),
              TextButton(
                onPressed: () => ref.read(notificationPermissionProvider.notifier).enable(),
                child: const Text('Enable'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
