import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/format/time_format.dart';
import '../alerts/alert_models.dart';
import '../alerts/alert_providers.dart';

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
    final onColor = hasActive ? colors.onErrorContainer : colors.onSecondaryContainer;
    final lastAlertAt = summary.lastAlertAt;

    return Card(
      // Aktif alarm varsa kart kırmızımsı, yoksa sakin renkte
      color: hasActive ? colors.errorContainer : colors.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(hasActive ? Icons.local_fire_department : Icons.verified, size: 48, color: onColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasActive
                        ? '${summary.newCount} active alert${summary.newCount == 1 ? '' : 's'}'
                        : 'All clear',
                    style: text.titleLarge?.copyWith(color: onColor, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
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
