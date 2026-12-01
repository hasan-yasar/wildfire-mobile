import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'alert_api.dart';
import 'alert_models.dart';

/// Ana ekrandaki durum kartının verisi (sunucu adresi değişirse kendiliğinden yeniden istenir)
final alertSummaryProvider = FutureProvider.autoDispose<AlertSummary>((ref) {
  return ref.watch(alertApiProvider).summary();
});
