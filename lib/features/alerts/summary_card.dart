import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/time_format.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_view.dart';
import 'alert_list_notifier.dart';
import 'alert_models.dart';
import 'alert_providers.dart';

/// Alerts sekmesinin üstündeki özet: yan yana üç sayı kutusu (13.4).
///   Active     → bakılmamış (NEW) alarm sayısı; 0'dan büyükse kırmızı. Dokununca "New" filtresi seçilir.
///   Last 24 h  → son 24 saatteki alarm sayısı
///   Last alert → son alarmdan bu yana geçen süre
class SummaryCard extends ConsumerWidget {
  const SummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(alertSummaryProvider);

    return summary.when(
      data: (s) => _SummaryTiles(
        summary: s,
        onActiveTap: () => ref.read(alertFilterProvider.notifier).select(AlertStatus.newAlert),
      ),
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

class _SummaryTiles extends StatelessWidget {
  const _SummaryTiles({required this.summary, required this.onActiveTap});

  final AlertSummary summary;
  final VoidCallback onActiveTap;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final active = summary.newCount;
    final lastAlertAt = summary.lastAlertAt;

    // IntrinsicHeight: üç kutu en uzun olanın yüksekliğinde olsun (biri iki satıra düşerse diğerleri de uzar)
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _StatTile(
              value: '$active',
              label: 'Active',
              icon: active > 0 ? Icons.local_fire_department : Icons.check_circle_outline,
              // Bakılmamış alarm varsa kutu kırmızı (tek alarm kırmızısı), yoksa yeşil tik = her şey yolunda
              accent: active > 0 ? status.alarm : status.ok,
              background: active > 0 ? status.alarmContainer : null,
              onTap: active > 0 ? onActiveTap : null,
            ),
          ),
          const Gap(AppSpacing.sm),
          Expanded(child: _StatTile(value: '${summary.last24hCount}', label: 'Last 24 h')),
          const Gap(AppSpacing.sm),
          Expanded(
            child: _StatTile(
              value: lastAlertAt == null ? '—' : formatAgoShort(lastAlertAt),
              label: 'Last alert',
            ),
          ),
        ],
      ),
    );
  }
}

/// Tek bir sayı kutusu: üstte (isteğe bağlı) ikon, ortada büyük değer, altta küçük etiket
class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label, this.icon, this.accent, this.background, this.onTap});

  final String value;
  final String label;
  final IconData? icon;
  final Color? accent;     // ikon ve değerin rengi (null → normal yazı rengi)
  final Color? background; // null → normal kart rengi
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Card(
      color: background,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias, // dokunma dalgası kartın köşelerinden taşmasın
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (icon != null || onTap != null) ...[
                Row(
                  children: [
                    if (icon != null) Icon(icon, size: 20, color: accent),
                    const Spacer(),
                    // Dokunulabilir kutuda sağ üstte küçük ok: "buradan bir yere gidilir" işareti
                    if (onTap != null) Icon(Icons.chevron_right, size: 20, color: accent),
                  ],
                ),
                const Gap(AppSpacing.xs),
              ],
              // FittedBox: "10d ago" gibi uzun değer dar ekranda taşmasın, gerekirse küçülsün
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value, style: text.headlineSmall?.copyWith(color: accent, fontWeight: FontWeight.w700)),
              ),
              Text(label, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yüklenirken: aynı ölçülerde üç kutu taslağı
class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    Widget tile() => const Expanded(
          child: Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(width: 20, height: 20),
                  Gap(AppSpacing.sm),
                  SkeletonBox(width: 48, height: 24),
                  Gap(AppSpacing.sm),
                  SkeletonBox(width: 56, height: 10),
                ],
              ),
            ),
          ),
        );

    return SkeletonPulse(
      child: Row(children: [tile(), const Gap(AppSpacing.sm), tile(), const Gap(AppSpacing.sm), tile()]),
    );
  }
}
