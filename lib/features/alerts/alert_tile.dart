import 'package:material_ui/material_ui.dart';

import '../../core/format/time_format.dart';
import '../../core/theme/status_colors.dart';
import 'alert_models.dart';
import 'alert_detail_screen.dart';

/// Listedeki tek bir alarm satırı
class AlertTile extends StatelessWidget {
  const AlertTile({super.key, required this.alert});

  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final isFire = alert.type == AlertType.fire;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          // Yangın kırmızı, duman kehribar: listede bir bakışta ayırt edilsin
          backgroundColor: isFire ? status.alarmContainer : status.smokeContainer,
          child: Icon(
            isFire ? Icons.local_fire_department : Icons.cloud,
            color: isFire ? status.alarm : status.smoke,
          ),
        ),
        title: Text(alert.cameraName),
        subtitle: Text(
          '${isFire ? 'Fire' : 'Smoke'} · ${(alert.confidence * 100).round()}% · '
              '${formatRelative(alert.receivedAt)}',
        ),
        trailing: AlertStatusChip(status: alert.status),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => AlertDetailScreen(alertId: alert.id)),
        ),
      ),
    );
  }
}

class AlertStatusChip extends StatelessWidget {
  const AlertStatusChip({super.key, required this.status});

  final AlertStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    // switch ifadesi + record: üç değeri birden seçiyoruz.
    // Enum'a yeni bir durum eklenirse burası derlenmez → unutma imkânı yok.
    final (background, foreground) = switch (status) {
      AlertStatus.newAlert => (colors.error, colors.onError), // tek alarm kırmızısı
      AlertStatus.acknowledged => (colors.primaryContainer, colors.onPrimaryContainer), // biri ilgileniyor: sakin mavi
      AlertStatus.falseAlarm => (colors.surfaceContainerHighest, colors.onSurfaceVariant),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Text(status.label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: foreground)),
    );
  }
}

/// Durumların ekranda görünen adları (etiket ve filtre aynı metni kullanır)
extension AlertStatusLabel on AlertStatus {
  String get label => switch (this) {
    AlertStatus.newAlert => 'New',
    AlertStatus.acknowledged => 'Acknowledged',
    AlertStatus.falseAlarm => 'False alarm',
  };
}