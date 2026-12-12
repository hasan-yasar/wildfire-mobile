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
import 'alert_tile.dart';
import 'summary_card.dart';

/// Alerts sekmesi: özet kartı + filtreler + sayfalı liste (12.4'e kadar ana ekran buydu).
/// Kendi Scaffold'u yok: başlık, bildirim uyarısı ve alt çubuk AppShell'de.
class AlertsTab extends ConsumerWidget {
  const AlertsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(alertFilterProvider);
    final alerts = ref.watch(alertListProvider(filter)); // seçili filtrenin listesi

    return RefreshIndicator(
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
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          const SummaryCard(),
          const Gap(AppSpacing.xl),
          Text('Recent alerts', style: Theme.of(context).textTheme.titleMedium),
          const Gap(AppSpacing.sm),
          _FilterChips(selected: filter),
          const Gap(AppSpacing.sm),
          ...alerts.when(
            data: (list) => [
              if (list.items.isEmpty) _EmptyAlerts(filter: filter),
              // Günlere göre gruplar: "TODAY", "YESTERDAY", "01 DEC" başlığı + o günün satırları tek kartta
              for (final day in groupByDay(list.items)) _DayGroup(alerts: day),
              // Sonraki sayfa gelmedi: liste kalır, altta tek satırlık hata + Retry (aynı isteği tekrar dener)
              if (list.loadMoreError != null)
                StatusView.error(
                  title: 'Could not load more alerts',
                  error: list.loadMoreError!,
                  onRetry: () => ref.read(alertListProvider(filter).notifier).loadMore(),
                  compact: true,
                ),
              if (list.hasNext)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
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
            loading: () => [const _AlertListSkeleton()],
            error: (error, _) => [
              StatusView.error(
                title: 'Could not load alerts',
                error: error,
                onRetry: () => ref.invalidate(alertListProvider(filter)),
              ),
            ],
          ),
        ],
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
              padding: const EdgeInsets.only(right: AppSpacing.sm),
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

/// Boş liste: filtreye göre anlamlı mesaj. "New" boşsa bu İYİ haber → yeşil tik.
class _EmptyAlerts extends StatelessWidget {
  const _EmptyAlerts({required this.filter});

  final AlertStatus? filter;

  @override
  Widget build(BuildContext context) {
    return switch (filter) {
      null => const StatusView(
          icon: Icons.notifications_none,
          title: 'No alerts yet',
          message: 'Fire and smoke detections will appear here.',
        ),
      AlertStatus.newAlert => StatusView(
          icon: Icons.check_circle_outline,
          iconColor: context.status.ok,
          title: 'No new alerts',
          message: 'All clear. Every alert has been reviewed.',
        ),
      AlertStatus.acknowledged => const StatusView(
          icon: Icons.task_alt,
          title: 'No acknowledged alerts',
        ),
      AlertStatus.falseAlarm => const StatusView(
          icon: Icons.do_not_disturb_on_outlined,
          title: 'No false alarms',
        ),
    };
  }
}

/// İlk yüklemede liste taslağı: gün başlığı + tek kartta 5 satır (AlertTile ile aynı düzen)
class _AlertListSkeleton extends StatelessWidget {
  const _AlertListSkeleton();

  @override
  Widget build(BuildContext context) {
    return SkeletonPulse(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.md, 0, AppSpacing.sm),
            child: SkeletonBox(width: 60, height: 10),
          ),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < 5; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 68),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
                    child: Row(
                      children: [
                        SkeletonBox.circle(size: 40),
                        Gap(AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(width: 150, height: 16),
                              Gap(AppSpacing.sm),
                              SkeletonBox(width: 80, height: 12),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SkeletonBox(width: 36, height: 12),
                            Gap(AppSpacing.sm),
                            SkeletonBox(width: 44, height: 20, radius: 10),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Liste zaten en yeni üstte geliyor; art arda gelen aynı günlü alarmları bir grupta toplar.
/// (Sayfalı yüklemede yeni sayfa önceki günün devamıysa o grup büyür; yeni başlık açılmaz.)
List<List<Alert>> groupByDay(List<Alert> alerts) {
  final groups = <List<Alert>>[];
  for (final alert in alerts) {
    if (groups.isNotEmpty && isSameDay(groups.last.first.receivedAt, alert.receivedAt)) {
      groups.last.add(alert);
    } else {
      groups.add([alert]);
    }
  }
  return groups;
}

/// Bir günün başlığı ve satırları (aralarında ince çizgi)
class _DayGroup extends StatelessWidget {
  const _DayGroup({required this.alerts});

  final List<Alert> alerts;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.md, 0, AppSpacing.sm),
          child: Text(
            formatDayHeader(alerts.first.receivedAt).toUpperCase(),
            style: text.labelMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant, letterSpacing: 0.8),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias, // NEW şeridi ve dokunma dalgası yuvarlak köşelerden taşmasın
          child: Column(
            children: [
              for (final (i, alert) in alerts.indexed) ...[
                if (i > 0) const Divider(height: 1, indent: 68), // ikonun sağından başlasın
                AlertTile(key: ValueKey(alert.id), alert: alert),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
