import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/status_view.dart';
import '../notifications/notification_taps.dart';
import '../settings/server_address_dialog.dart';
import '../shell/app_shell.dart';
import 'auth_notifier.dart';
import 'login_screen.dart';

/// Uygulamanın kapısı: oturum durumuna göre hangi ekranın görüneceğine karar verir.
/// Spring benzetmesi: Security filtresi gibi; giriş yoksa korunan ekrana (AppShell) hiç ulaşılamaz.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return auth.when(
      // switch + sealed class: SignedIn/SignedOut dışında bir durum olamaz, derleyici bunu biliyor
      data: (state) => switch (state) {
        // Bildirime dokunulduysa detay ekranı ancak giriş yapılmışken açılır (11.6)
        SignedIn() => const NotificationTapHandler(child: AppShell()),
        SignedOut() => const LoginScreen(),
      },
      // Açılış: splash'taki CoreAI logosu AYNI yerde ve boyutta kalır, altında ilerleme çubuğu belirir (13.7).
      // Stack: logo tam ortada; çubuk ayrı katmanda logonun altında → çubuk eklenince logo yukarı kaymaz.
      loading: () => Scaffold(
        body: Stack(
          children: [
            const Center(child: CoreAiLogo()),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(top: CoreAiLogo.splashHeight + AppSpacing.xxl * 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(width: 120, child: LinearProgressIndicator()),
                    const Gap(AppSpacing.md),
                    Text('Signing in…', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Açılışta sunucuya ulaşılamadı. Token silinmedi; sunucu gelince "Retry" ile devam edilir.
      error: (error, _) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  StatusView.error(
                    title: 'Could not connect',
                    error: error,
                    onRetry: () => ref.invalidate(authProvider), // build()'i baştan çalıştır
                  ),
                  const ServerSettingsLink(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
