import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'alert_api.dart';
import 'alert_models.dart';
import 'dart:typed_data';

/// Ana ekrandaki durum kartının verisi (sunucu adresi değişirse kendiliğinden yeniden istenir)
final alertSummaryProvider = FutureProvider.autoDispose<AlertSummary>((ref) {
  return ref.watch(alertApiProvider).summary();
});

/// Tek bir alarmın güncel hali (detay ekranı; 11. adımda bildirimden de açılacak)
final alertDetailProvider = FutureProvider.autoDispose.family<Alert, int>((ref, id) {
  return ref.watch(alertApiProvider).get(id);
});

/// Tespit fotoğrafı. Ayrı provider: detay yenilenince fotoğraf tekrar indirilmesin.
final alertImageProvider = FutureProvider.autoDispose.family<Uint8List, int>((ref, id) {
  return ref.watch(alertApiProvider).image(id);
});
