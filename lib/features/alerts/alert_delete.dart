import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../cameras/camera_api.dart';
import '../stats/stats_providers.dart';
import 'alert_api.dart';
import 'alert_list_notifier.dart';
import 'alert_models.dart';
import 'alert_providers.dart';

/// Listede seçili alarmların id'leri (boş = seçim kapalı). Sadece ADMIN seçim başlatabilir.
final alertSelectionProvider = NotifierProvider.autoDispose<AlertSelectionNotifier, Set<int>>(AlertSelectionNotifier.new);

class AlertSelectionNotifier extends Notifier<Set<int>> {
  /// Filtre değişince seçim sıfırlanır: ekranda görünmeyen bir alarm yanlışlıkla silinmesin
  @override
  Set<int> build() {
    ref.watch(alertFilterProvider);
    return const {};
  }

  void toggle(int id) => state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};

  void selectAll(Iterable<int> ids) => state = ids.toSet();

  void clear() => state = const {};
}

/// Onay ister, siler ve ekranları yeniler. Silindiyse true.
/// Detay ekranı da liste de bunu kullanır; asıl yetki kontrolü backend'de (OPERATOR → 403).
Future<bool> confirmAndDeleteAlerts(BuildContext context, WidgetRef ref, List<Alert> alerts) async {
  final count = alerts.length;
  final newCount = alerts.where((a) => a.status == AlertStatus.newAlert).length;
  final messenger = ScaffoldMessenger.of(context); // await sonrası context kullanmamak için önceden al
  final colors = Theme.of(context).colorScheme;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(count == 1 ? 'Delete this alert?' : 'Delete $count alerts?'),
      content: Text([
        // Bakılmamış alarm gerçek bir yangın olabilir: önce onu söyle
        if (newCount > 0)
          count == 1
              ? 'This alert has not been reviewed yet.'
              : newCount == 1
                  ? '1 of them has not been reviewed yet.'
                  : '$newCount of them have not been reviewed yet.',
        count == 1
            ? 'The alert and its photo will be removed permanently. This cannot be undone.'
            : 'The alerts and their photos will be removed permanently. This cannot be undone.',
      ].join('\n\n')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: colors.error, foregroundColor: colors.onError),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  try {
    await ref.read(alertApiProvider).delete([for (final a in alerts) a.id]);
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(e))));
    return false;
  }
  messenger.showSnackBar(SnackBar(content: Text(count == 1 ? 'Alert deleted' : '$count alerts deleted')));
  if (context.mounted) {
    ref.read(alertSelectionProvider.notifier).clear();
    ref.invalidate(alertListProvider); // bütün filtreler
    ref.invalidate(alertSummaryProvider);
    ref.invalidate(camerasProvider); // kamera rozetleri
    ref.invalidate(alertStatsProvider);
  }
  return true;
}
