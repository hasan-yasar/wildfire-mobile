import 'package:material_ui/material_ui.dart';

import '../../core/format/time_format.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import 'alert_models.dart';
import 'alert_detail_screen.dart';

/// Listedeki tek bir alarm satırı (13.4: kartsız, düz satır; günün kartı bunları alt alta dizer).
/// Bakılmamış (NEW) alarm: solda kırmızı şerit + kalın kamera adı → listede ilk bakışta seçilir.
class AlertTile extends StatelessWidget {
  const AlertTile({super.key, required this.alert, this.selected = false, this.onTap, this.onLongPress});

  final Alert alert;
  final bool selected;
  final VoidCallback? onTap;       // null → detay ekranını açar (seçim kapalıyken)
  final VoidCallback? onLongPress; // ADMIN: çoklu seçimi başlatır

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final text = Theme.of(context).textTheme;
    final isFire = alert.type == AlertType.fire;
    final isNew = alert.status == AlertStatus.newAlert;

    return InkWell(
      onTap: onTap ??
          () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => AlertDetailScreen(alertId: alert.id)),
              ),
      onLongPress: onLongPress,
      // IntrinsicHeight: şerit satırın tam boyu kadar uzasın
      child: Ink(
        color: selected ? Theme.of(context).colorScheme.secondaryContainer : null,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: isNew ? status.alarm : Colors.transparent),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        // Yangın kırmızı, duman kehribar: listede bir bakışta ayırt edilsin
                        backgroundColor: selected
                            ? Theme.of(context).colorScheme.primary
                            : isFire
                                ? status.alarmContainer
                                : status.smokeContainer,
                        child: selected
                            ? Icon(Icons.check, size: 22, color: Theme.of(context).colorScheme.onPrimary)
                            : Icon(
                                isFire ? Icons.local_fire_department : Icons.cloud,
                                size: 22,
                                color: isFire ? status.alarm : status.smoke,
                              ),
                      ),
                      const Gap(AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              alert.cameraName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyLarge?.copyWith(fontWeight: isNew ? FontWeight.w700 : FontWeight.w500),
                            ),
                            const Gap(2),
                            Text(
                              '${isFire ? 'Fire' : 'Smoke'} · ${(alert.confidence * 100).round()}%',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const Gap(AppSpacing.sm),
                      // Sağ sütun: saat üstte, durum rozeti altta (gün zaten grup başlığında)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(formatTime(alert.receivedAt), style: text.labelMedium),
                          const Gap(AppSpacing.xs),
                          AlertStatusChip(status: alert.status),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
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