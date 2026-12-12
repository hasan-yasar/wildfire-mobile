import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/format/time_format.dart';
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
      loading: () => const Card(
        child: SizedBox(height: 120, child: Center(child: CircularProgressIndicator())),
      ),
      error: (error, _) => Card(
        child: ListTile(
          leading: const Icon(Icons.cloud_off),
          title: const Text('Could not load the summary'),
          subtitle: Text(friendlyErrorMessage(error)),
          trailing: IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Retry',
            onPressed: () => ref.invalidate(alertSummaryProvider),
          ),
        ),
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
