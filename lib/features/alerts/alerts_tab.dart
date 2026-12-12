import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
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
              if (list.items.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Center(
                    child: Text(filter == null
                        ? 'No alerts yet'
                        : 'No alerts with status "${filter.label}"'),
                  ),
                ),
              for (final alert in list.items) AlertTile(alert: alert),
              if (list.loadMoreError != null)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(
                    friendlyErrorMessage(list.loadMoreError!),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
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
            loading: () => [
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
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
