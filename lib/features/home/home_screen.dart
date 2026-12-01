import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../alerts/alert_providers.dart';
import '../settings/server_address_dialog.dart';
import 'summary_card.dart';

import '../alerts/alert_list_notifier.dart';
import '../alerts/alert_tile.dart';
import '../../core/api/api_client.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = ref.watch(alertListProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Wildfire Alerts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'Server address',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const ServerAddressDialog(),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(alertSummaryProvider);
          ref.invalidate(alertListProvider);
          try {
            // İkisini paralel bekle; ikisi de gelince çember kapanır
            await Future.wait([
              ref.read(alertSummaryProvider.future),
              ref.read(alertListProvider.future),
            ]);
          } catch (_) {
            // Hatalar kartlarda gösteriliyor
          }
        },
        child: ListView(
          // İçerik ekranı doldurmasa bile aşağı çekilebilsin
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            const SummaryCard(),
            const SizedBox(height: 24),
            Text('Recent alerts', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...alerts.when(
              data: (list) => [
                if (list.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('No alerts yet')),
                  ),
                for (final alert in list.items) AlertTile(alert: alert),
                if (list.loadMoreError != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(
                      friendlyErrorMessage(list.loadMoreError!),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                if (list.hasNext)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Center(
                      child: list.isLoadingMore
                          ? const CircularProgressIndicator()
                          : OutlinedButton(
                        onPressed: () => ref.read(alertListProvider.notifier).loadMore(),
                        child: const Text('Load more'),
                      ),
                    ),
                  ),
              ],
              loading: () => [
                const Padding(
                  padding: EdgeInsets.all(32),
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
                      onPressed: () => ref.invalidate(alertListProvider),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}