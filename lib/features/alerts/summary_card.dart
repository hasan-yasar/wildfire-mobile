import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/format/time_format.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_view.dart';
import '../../core/theme/status_colors.dart';
import 'alert_models.dart';
import 'alert_providers.dart';

class SummaryCard extends ConsumerWidget {
  const SummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(alertSummaryProvider);

    return summary.when(
      data: (s) => _SummaryContent(summary: s),
      loading: () => const _SummarySkeleton(),
      // Tek satırlık hata: liste altta yine görünebilsin, ekranı iki büyük hata kaplamasın
      error: (error, _) => StatusView.error(
        title: 'Could not load the summary',
        error: error,
        onRetry: () => ref.invalidate(alertSummaryProvider),
        compact: true,
      ),
    );
  }
}

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary});

  final AlertSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final hasActive = summary.newCount > 0;
    final status = context.status;
    final onColor = hasActive ? colors.onErrorContainer : colors.onSurface;
    final lastAlertAt = summary.lastAlertAt;

    return Card(
      // Aktif alarm varsa kart kırmızımsı, yoksa normal kart (yeşil ikonla "her şey yolunda")
      color: hasActive ? colors.errorContainer : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(hasActive ? Icons.local_fire_department : Icons.verified, size: 48,
                color: hasActive ? status.alarm : status.ok),
            const Gap(AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasActive
                        ? '${summary.newCount} active alert${summary.newCount == 1 ? '' : 's'}'
                        : 'All clear',
                    style: text.titleLarge?.copyWith(color: onColor),
                  ),
                  const Gap(AppSpacing.xs),
                  Text('${summary.last24hCount} in the last 24 hours', style: TextStyle(color: onColor)),
                  Text(
                    lastAlertAt == null ? 'No alerts yet' : 'Last alert: ${formatRelative(lastAlertAt)}',
                    style: TextStyle(color: onColor),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Özet kartının taslağı: ikon + üç satır, gerçek kartla aynı yükseklikte
class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: SkeletonPulse(
          child: Row(
            children: [
              SkeletonBox.circle(size: 48),
              Gap(AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 160, height: 20),
                    Gap(AppSpacing.sm),
                    SkeletonBox(width: 140),
                    Gap(AppSpacing.xs),
                    SkeletonBox(width: 120),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
