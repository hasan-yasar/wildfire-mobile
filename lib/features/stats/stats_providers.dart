import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import 'stats_models.dart';

/// Günler Türkiye saatine göre sayılır (13.8 kararı: proje Türkiye'de kullanılacak, paket eklemeye gerek yok).
/// Backend sadece bölge adı kabul ediyor ("GMT+3" değil).
const statsTimeZone = 'Europe/Istanbul';

/// Seçilebilen aralıklar (gün)
const statsRanges = [7, 30];

/// Seçili aralık: 7 ya da 30 gün (varsayılan 30: test verisi 7 günden eski, demoda grafik boş görünmesin)
final statsRangeProvider = NotifierProvider<StatsRangeNotifier, int>(StatsRangeNotifier.new);

class StatsRangeNotifier extends Notifier<int> {
  @override
  int build() => 30;

  void select(int days) => state = days;
}

/// İstatistikler: aralık değişince ya da sunucu adresi değişince kendiliğinden yeniden istenir
final alertStatsProvider = FutureProvider.autoDispose<AlertStats>((ref) async {
  final days = ref.watch(statsRangeProvider);
  final json = await ref.watch(apiClientProvider).getJson('/api/alerts/stats', query: {
    'days': days,
    'tz': statsTimeZone,
  });
  return AlertStats.fromJson(json);
});
