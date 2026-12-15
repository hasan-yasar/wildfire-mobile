import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_view.dart';
import '../../core/format/time_format.dart';
import '../../core/theme/status_colors.dart';
import '../auth/auth_notifier.dart';
import 'alert_delete.dart';
import 'alert_models.dart';
import 'alert_providers.dart';
import 'alert_status_actions.dart';
import 'alert_tile.dart';

class AlertDetailScreen extends ConsumerWidget {
  const AlertDetailScreen({super.key, required this.alertId});

  final int alertId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(alertDetailProvider(alertId));
    final auth = ref.watch(authProvider).value;
    final isAdmin = auth is SignedIn && auth.isAdmin;

    // Alttaki butonlar: alarm yüklendiyse ve bu kullanıcının yapabileceği bir işlem varsa.
    // detail.value: yenilenirken de son bilinen alarmı verir → çubuk yanıp sönmez.
    final alert = detail.value;
    final actions = alert != null && AlertStatusActions.hasActions(alert, isAdmin: isAdmin)
        ? AlertStatusActions(alert: alert)
        : null;

    return Scaffold(
      // Başlık kamera adı (13.5): operatör için "Alert #32" bir şey ifade etmez. Numara en altta "Alert ID" satırında.
      appBar: AppBar(
        title: Text(alert?.cameraName ?? 'Alert'),
        actions: [
          if (alert != null && isAdmin)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete alert',
              onPressed: () async {
                final deleted = await confirmAndDeleteAlerts(context, ref, [alert]);
                if (deleted && context.mounted) Navigator.of(context).pop(); // silinen alarmın ekranında kalma
              },
            ),
        ],
      ),
      bottomNavigationBar: actions,
      body: detail.when(
        data: (alert) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(alertDetailProvider(alertId)); // sadece bilgiler; fotoğraf değişmez
            try {
              await ref.read(alertDetailProvider(alertId).future);
            } catch (_) {
              // Hata ekranda gösteriliyor
            }
          },
          child: _AlertDetailBody(alert: alert),
        ),
        loading: () => const _DetailSkeleton(),
        error: (error, _) => Center(
          child: SingleChildScrollView(
            child: StatusView.error(
              title: 'Could not load this alert',
              error: error,
              onRetry: () => ref.invalidate(alertDetailProvider(alertId)),
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertDetailBody extends StatelessWidget {
  const _AlertDetailBody({required this.alert});

  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final isFire = alert.type == AlertType.fire;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        // Fotoğraf sadece backend "var" diyorsa istenir (gereksiz 404 isteği olmasın). Dokununca yakınlaştırılır.
        if (alert.hasImage)
          _AlertImage(alertId: alert.id)
        else
          const _ImagePlaceholder(icon: Icons.image_not_supported, text: 'No image captured'),
        const Gap(AppSpacing.lg),
        _DetailHeader(alert: alert),
        const Gap(AppSpacing.md),
        _ConfidenceCard(confidence: alert.confidence, color: isFire ? status.alarm : status.smoke),
        _Section(title: 'Detection', rows: [
          ('Detected at', formatDateTime(alert.detectedAt)),
          ('Received at', formatDateTime(alert.receivedAt)),
          ('Camera ID', '#${alert.cameraId}'),
          ('Alert ID', '#${alert.id}'), // backend loglarıyla / veritabanıyla eşleştirmek için
        ]),
        // Ferit'in zamansal analizi. Elle eklenen alarmlarda null olabilir → "—"
        _Section(title: 'Temporal analysis', rows: [
          (
            'Persistence',
            alert.persistenceHits == null || alert.windowSize == null
                ? '—'
                : '${alert.persistenceHits} / ${alert.windowSize} frames',
          ),
          ('Growth ratio', alert.growthRatio == null ? '—' : '${alert.growthRatio!.toStringAsFixed(2)}×'),
          (
            'Time to detection',
            alert.timeToDetectionSec == null ? '—' : '${alert.timeToDetectionSec!.toStringAsFixed(2)} s',
          ),
        ]),
        // Biri müdahale ettiyse kim ve ne zaman
        if (alert.handledBy != null)
          _Section(title: 'Handling', rows: [
            ('Handled by', alert.handledBy!),
            ('Handled at', alert.handledAt == null ? '—' : formatDateTime(alert.handledAt!)),
          ]),
      ],
    );
  }
}

/// Başlık bölümü: büyük tip ikonu, "Smoke detected", durum rozeti; altında "Today 20:34 · 2m ago"
class _DetailHeader extends StatelessWidget {
  const _DetailHeader({required this.alert});

  final Alert alert;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final text = Theme.of(context).textTheme;
    final isFire = alert.type == AlertType.fire;
    final at = alert.receivedAt;

    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: isFire ? status.alarmContainer : status.smokeContainer,
          child: Icon(isFire ? Icons.local_fire_department : Icons.cloud,
              size: 28, color: isFire ? status.alarm : status.smoke),
        ),
        const Gap(AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(isFire ? 'Fire detected' : 'Smoke detected', style: text.headlineSmall),
              Text('${formatDayHeader(at)} ${formatTime(at)} · ${formatAgoShort(at)}', style: text.bodySmall),
            ],
          ),
        ),
        AlertStatusChip(status: alert.status),
      ],
    );
  }
}

/// Modelin güveni: büyük yüzde + çubuk (yangında kırmızı, dumanda kehribar)
class _ConfidenceCard extends StatelessWidget {
  const _ConfidenceCard({required this.confidence, required this.color});

  final double confidence; // 0..1
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Confidence', style: text.titleSmall)),
                Text('${(confidence * 100).round()}%', style: text.titleLarge?.copyWith(color: color)),
              ],
            ),
            const Gap(AppSpacing.sm),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: confidence.clamp(0, 1),
                minHeight: 8,
                color: color,
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Başlık + "etiket: değer" satırlarından oluşan kart
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<(String, String)> rows; // (etiket, değer) çiftleri

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleSmall),
            const Gap(AppSpacing.sm),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(child: Text(label, style: TextStyle(color: colors.onSurfaceVariant))),
                    Text(value, style: text.titleSmall),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AlertImage extends ConsumerWidget {
  const _AlertImage({required this.alertId});

  final int alertId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final image = ref.watch(alertImageProvider(alertId));

    return image.when(
      data: (bytes) => GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => _PhotoViewer(alertId: alertId, bytes: bytes)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 16 / 9, // Ferit'in kareleri 960x540
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Hero: aynı tag'li widget iki sayfa arasında uçarak geçer (fotoğraf yerinden büyür)
                Hero(
                  tag: _photoHeroTag(alertId),
                  child: Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    // Gelen veri bozuk bir JPEG ise uygulama çökmesin
                    errorBuilder: (_, _, _) =>
                        const _ImagePlaceholder(icon: Icons.broken_image, text: 'Image is corrupted'),
                  ),
                ),
                // Sağ altta küçük işaret: "dokun, büyüt"
                Positioned(
                  right: AppSpacing.sm,
                  bottom: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                    child: const Icon(Icons.zoom_out_map, size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      loading: () => const _ImagePlaceholder(icon: Icons.image, text: 'Loading image…'),
      error: (_, _) => const _ImagePlaceholder(icon: Icons.broken_image, text: 'Could not load the image'),
    );
  }
}

String _photoHeroTag(int alertId) => 'alert-photo-$alertId';

/// Tam ekran fotoğraf: siyah zemin, iki parmakla yakınlaştır/kaydır (en fazla 5×).
/// Uzaktaki tepede birkaç piksellik duman ancak böyle seçilebilir.
class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.alertId, required this.bytes});

  final int alertId;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        // Durum çubuğu simgeleri siyah zeminde beyaz olsun (açık temada da)
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: InteractiveViewer(
        minScale: 1,
        maxScale: 5,
        child: Center(
          child: Hero(tag: _photoHeroTag(alertId), child: Image.memory(bytes, fit: BoxFit.contain)),
        ),
      ),
    );
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: colors.surfaceContainerHighest,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: colors.onSurfaceVariant),
              const Gap(AppSpacing.sm),
              Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
            ],
          ),
        ),
      ),
    );
  }
}
/// Detay yüklenirken: fotoğraf + başlık + iki bilgi kartının taslağı
class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget section(int rows) => Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(width: 100),
                const Gap(AppSpacing.md),
                for (var i = 0; i < rows; i++) ...[
                  const Row(
                    children: [
                      SkeletonBox(width: 90, height: 12),
                      Spacer(),
                      SkeletonBox(width: 70, height: 12),
                    ],
                  ),
                  const Gap(AppSpacing.md),
                ],
              ],
            ),
          ),
        );

    return SkeletonPulse(
      child: ListView(
        padding: AppSpacing.page,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          const AspectRatio(aspectRatio: 16 / 9, child: SkeletonBox(radius: 16)),
          const Gap(AppSpacing.lg),
          const Row(
            children: [
              SkeletonBox.circle(size: 32),
              Gap(AppSpacing.sm),
              SkeletonBox(width: 160, height: 22),
            ],
          ),
          const Gap(AppSpacing.lg),
          section(4),
          section(3),
        ],
      ),
    );
  }
}
