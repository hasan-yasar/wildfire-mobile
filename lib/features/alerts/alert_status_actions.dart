import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_spacing.dart';
import 'alert_api.dart';
import 'alert_list_notifier.dart';
import 'alert_models.dart';
import 'alert_providers.dart';

/// Detay ekranının altındaki sabit buton çubuğu (10.9).
///
/// Backend kuralları (10.5) ekranda da aynı:
///   NEW                         → "False alarm" + "Acknowledge" (herkes)
///   ACKNOWLEDGED / FALSE_ALARM  → "Reopen" (sadece ADMIN); operatöre buton gösterilmez
/// Ama asıl kontrol backend'de: butonu gizlemek sadece kullanıcı kolaylığı, güvenlik değil.
/// Gösterilecek buton yoksa (operatör + işaretlenmiş alarm) ekran bu çubuğu hiç koymaz: bkz. [hasActions].
class AlertStatusActions extends ConsumerStatefulWidget {
  const AlertStatusActions({super.key, required this.alert});

  final Alert alert;

  /// Bu kullanıcı bu alarm için herhangi bir buton görecek mi?
  static bool hasActions(Alert alert, {required bool isAdmin}) =>
      alert.status == AlertStatus.newAlert || isAdmin;

  @override
  ConsumerState<AlertStatusActions> createState() => _AlertStatusActionsState();
}

/// Her işlemin onay penceresi metinleri ve başarı mesajı
typedef _Action = ({AlertStatus target, String title, String message, String confirmLabel, String done});

const _acknowledge = (
  target: AlertStatus.acknowledged,
  title: 'Acknowledge alert?',
  message: 'You are taking responsibility for responding to this alert. '
      'Other operators will see your name on it.',
  confirmLabel: 'Acknowledge',
  done: 'Alert acknowledged',
);

const _falseAlarm = (
  target: AlertStatus.falseAlarm,
  title: 'Mark as false alarm?',
  message: 'The alert will be closed as not a real fire. Only an admin can reopen it.',
  confirmLabel: 'Mark as false alarm',
  done: 'Alert marked as false alarm',
);

const _reopen = (
  target: AlertStatus.newAlert,
  title: 'Reopen alert?',
  message: 'The alert will become NEW again and the handling information will be cleared.',
  confirmLabel: 'Reopen',
  done: 'Alert reopened',
);

class _AlertStatusActionsState extends ConsumerState<AlertStatusActions> {
  AlertStatus? _pending; // hangi işlem sürüyor (o butonda çember; hepsi pasif → çift dokunma yok)

  Future<void> _run(_Action action) async {
    // 1) Onay (Hasan'ın kararı: her işlemde)
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(action.title),
        content: Text(action.message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action.confirmLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return; // "Cancel" ya da pencere dışına dokunma

    // 2) İstek
    final id = widget.alert.id;
    final messenger = ScaffoldMessenger.of(context); // await sonrası context kullanmamak için önceden al
    setState(() => _pending = action.target);
    try {
      await ref.read(alertApiProvider).changeStatus(id, action.target);
      _refreshAlertData(id);
      messenger.showSnackBar(SnackBar(content: Text(action.done)));
    } catch (e) {
      // 409 "Alert is already acknowledged by ali" gibi mesajlar backend'den aynen gelir
      messenger.showSnackBar(SnackBar(content: Text(friendlyErrorMessage(e))));
      // Sunucu cevap verdiyse (409/403/404) ekrandaki bilgi eskimiş demektir → güncelini getir.
      // Ağ hatasında yenilemiyoruz: alarm bilgisi ekranda kalsın, kullanıcı tekrar deneyebilsin.
      if (e is DioException && e.response != null) {
        _refreshAlertData(id);
      }
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  /// Bu alarmı gösteren her şeyi yenile: detay, listeler (bütün filtreler) ve ana ekrandaki özet kartı.
  /// Fotoğraf değişmediği için alertImageProvider'a dokunmuyoruz.
  void _refreshAlertData(int id) {
    ref.invalidate(alertDetailProvider(id));
    ref.invalidate(alertListProvider); // family: All / New / Acknowledged / False alarm hepsi
    ref.invalidate(alertSummaryProvider);
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.alert.status;
    final busy = _pending != null;

    final List<Widget> buttons;
    if (status == AlertStatus.newAlert) {
      buttons = [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: busy ? null : () => _run(_falseAlarm),
            icon: _icon(_falseAlarm, Icons.do_not_disturb_on_outlined),
            label: const Text('False alarm'),
          ),
        ),
        const Gap(AppSpacing.md),
        Expanded(
          child: FilledButton.icon(
            onPressed: busy ? null : () => _run(_acknowledge),
            icon: _icon(_acknowledge, Icons.check),
            label: const Text('Acknowledge'),
          ),
        ),
      ];
    } else {
      buttons = [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: busy ? null : () => _run(_reopen),
            icon: _icon(_reopen, Icons.restart_alt),
            label: const Text('Reopen'),
          ),
        ),
      ];
    }

    return SafeArea( // telefonun alt çubuğunun (jest alanı) altında kalmasın
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.md),
        child: Row(children: buttons),
      ),
    );
  }

  /// Bu buton işlemdeyse küçük çember, değilse normal ikon
  Widget _icon(_Action action, IconData icon) => _pending == action.target
      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
      : Icon(icon);
}
