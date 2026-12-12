import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import '../notifications/notification_taps.dart';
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
      loading: () => const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              Gap(AppSpacing.lg),
              Text('Signing in…'),
            ],
          ),
        ),
      ),
      // Açılışta sunucuya ulaşılamadı. Token silinmedi; sunucu gelince "Retry" ile devam edilir.
      error: (error, _) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.cloud_off, size: 48),
                    const Gap(AppSpacing.md),
                    Text(friendlyErrorMessage(error), textAlign: TextAlign.center),
                    const Gap(AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: () => ref.invalidate(authProvider), // build()'i baştan çalıştır
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                    const Gap(AppSpacing.xl),
                    const ServerAddressTile(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
