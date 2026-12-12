import 'package:material_ui/material_ui.dart';

import '../api/api_client.dart';
import '../theme/app_spacing.dart';

/// Ekranın "veri yok" halleri için ortak görünüm: hata ya da boş liste.
/// Her ekranda aynı düzen → kullanıcı bir kez öğrenir: büyük ikon, başlık, açıklama, gerekiyorsa Retry.
///
/// [compact]: bir kartın yerine geçen tek satırlık hali (örn. özet kartı yüklenemedi ama liste duruyor).
class StatusView extends StatelessWidget {
  const StatusView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.onRetry,
    this.iconColor,
    this.compact = false,
  });

  /// Hata hali: ikon bulut, açıklama hatadan üretilen kullanıcı dostu mesaj, Retry butonu
  StatusView.error({
    super.key,
    required this.title,
    required Object error,
    required this.onRetry,
    this.compact = false,
  })  : icon = Icons.cloud_off,
        message = friendlyErrorMessage(error),
        iconColor = null;

  final IconData icon;
  final String title;
  final String? message;
  final VoidCallback? onRetry;
  final Color? iconColor; // null → sönük gri (onSurfaceVariant); iyi haber için yeşil verilebilir
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final color = iconColor ?? colors.onSurfaceVariant;

    if (compact) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.md),
          child: Row(
            children: [
              Icon(icon, color: color),
              const Gap(AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleSmall),
                    if (message != null) Text(message!, style: text.bodySmall),
                  ],
                ),
              ),
              if (onRetry != null) TextButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: AppSpacing.centered,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // İkon yumuşak bir dairenin içinde: boş ekran "kırık" değil, tasarlanmış görünsün
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: color),
          ),
          const Gap(AppSpacing.lg),
          Text(title, style: text.titleMedium, textAlign: TextAlign.center),
          if (message != null) ...[
            const Gap(AppSpacing.xs),
            Text(message!, style: text.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                textAlign: TextAlign.center),
          ],
          if (onRetry != null) ...[
            const Gap(AppSpacing.lg),
            FilledButton.tonalIcon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Retry')),
          ],
        ],
      ),
    );
  }
}
