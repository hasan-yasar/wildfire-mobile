import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../alerts/alert_providers.dart';
import '../settings/server_address_dialog.dart';
import 'summary_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          ref.invalidate(alertSummaryProvider); // eski sonucu at
          try {
            await ref.read(alertSummaryProvider.future); // yenisi gelene kadar çember dönsün
          } catch (_) {
            // Hata kartın kendisinde gösteriliyor; burada sadece çemberi kapatıyoruz
          }
        },
        child: ListView(
          // İçerik ekranı doldurmasa bile aşağı çekilebilsin
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: const [
            SummaryCard(),
            // 9.5b: alarm listesi buraya gelecek
          ],
        ),
      ),
    );
  }
}