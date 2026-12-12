import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/time_format.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/status_colors.dart';
import '../../core/widgets/skeleton.dart';
import '../../core/widgets/status_view.dart';
import 'stats_models.dart';
import 'stats_providers.dart';

/// Kameralar sekmesinde ızgaranın altı (13.8): başlık + 7D/30D seçici, 4 özet kartı,
/// günlük tespit grafiği ve kamera başına tespitler.
class StatsSection extends ConsumerWidget {
  const StatsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(alertStatsProvider);
    final data = stats.value; // aralık değişirken eski veri ekranda kalsın (sıçrama olmasın)

    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Header(),
          if (data == null && stats.hasError)
            StatusView.error(
              title: 'Could not load statistics',
              error: stats.error!,
              onRetry: () => ref.invalidate(alertStatsProvider),
              compact: true,
            )
          else if (data == null)
            const _StatsSkeleton()
          else ...[
            _KpiGrid(stats: data),
            const Gap(AppSpacing.md),
            _DailyChartCard(stats: data),
            const Gap(AppSpacing.md),
            _CameraCard(stats: data),
          ],
        ],
      ),
    );
  }
}

/// "STATISTICS" + sağda küçük 7D / 30D seçici
class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final days = ref.watch(statsRangeProvider);

    return Padding(
      padding: const EdgeInsets.only(left: AppSpacing.xs, bottom: AppSpacing.sm),
      child: Row(
        children: [
          Text(
            'STATISTICS',
            style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: 0.8),
          ),
          const Spacer(),
          SegmentedButton<int>(
            segments: [for (final d in statsRanges) ButtonSegment(value: d, label: Text('${d}D'))],
            selected: {days},
            showSelectedIcon: false,
            onSelectionChanged: (s) => ref.read(statsRangeProvider.notifier).select(s.first),
            style: const ButtonStyle(
              visualDensity: VisualDensity.compact, // başlık satırında küçük dursun
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ],
      ),
    );
  }
}

/// 2×2 özet kartları
class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.stats});

  final AlertStats stats;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final rate = stats.falseAlarmRate;
    final detection = stats.avgDetectionSeconds;
    final response = stats.avgResponseSeconds;

    final tiles = [
      _KpiTile(
        icon: Icons.local_fire_department,
        iconColor: status.alarm,
        value: '${stats.total}',
        label: 'Detections',
        caption: '${stats.fire} fire · ${stats.smoke} smoke',
      ),
      _KpiTile(
        icon: Icons.block,
        value: rate == null ? '—' : '${(rate * 100).round()}%',
        label: 'False alarm rate',
        caption: rate == null ? 'No handled alerts' : '${stats.falseAlarmCount} of ${stats.acknowledgedCount + stats.falseAlarmCount} handled',
      ),
      _KpiTile(
        icon: Icons.speed,
        value: detection == null ? '—' : formatDurationShort(detection),
        label: 'Avg detection time',
        caption: 'Model, fire → alert',
      ),
      _KpiTile(
        icon: Icons.timer_outlined,
        value: response == null ? '—' : formatDurationShort(response),
        label: 'Avg response time',
        caption: 'Alert → handled',
      ),
    ];

    // İki satır, her satırda iki eşit kart; IntrinsicHeight: yan yana kartlar aynı yükseklikte
    return Column(
      children: [
        for (var row = 0; row < 2; row++) ...[
          if (row > 0) const Gap(AppSpacing.sm),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: tiles[row * 2]),
                const Gap(AppSpacing.sm),
                Expanded(child: tiles[row * 2 + 1]),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.icon, required this.value, required this.label, required this.caption, this.iconColor});

  final IconData icon;
  final Color? iconColor;
  final String value;
  final String label;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final text = theme.textTheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: iconColor ?? theme.colorScheme.onSurfaceVariant),
            const Gap(AppSpacing.sm),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            ),
            Text(label, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
            const Gap(2),
            Text(caption, style: text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// Kart başlığı + sağda renk açıklaması (Fire / Smoke)
class _ChartTitle extends StatelessWidget {
  const _ChartTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final status = context.status;
    final text = Theme.of(context).textTheme;

    Widget legend(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const Gap(AppSpacing.xs),
            Text(label, style: text.bodySmall),
          ],
        );

    return Row(
      children: [
        Expanded(child: Text(title, style: text.titleSmall)),
        legend(status.alarm, 'Fire'),
        const Gap(AppSpacing.md),
        legend(status.smoke, 'Smoke'),
      ],
    );
  }
}

/// Günlük tespitler: her gün bir çubuk, alt kısım yangın (kırmızı), üstü duman (kehribar)
class _DailyChartCard extends StatelessWidget {
  const _DailyChartCard({required this.stats});

  final AlertStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = context.status;
    final days = stats.daily;
    final weekly = days.length <= 7; // 7 günde her çubuğun altında gün adı, 30 günde haftada bir tarih

    // Y ekseni: en yüksek çubuğun biraz üstü, tam sayılara yuvarlı (en az 4: boş grafikte de çizgiler dursun)
    final maxDay = days.fold(0, (m, d) => math.max(m, d.total));
    final interval = math.max(1, (maxDay / 4).ceil()).toDouble();
    final maxY = math.max(4.0, (maxDay / interval).ceil() * interval);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ChartTitle('Detections per day'),
            const Gap(AppSpacing.lg),
            SizedBox(
              height: 180,
              child: Stack(
                children: [
                  BarChart(
                    BarChartData(
                      maxY: maxY,
                      alignment: BarChartAlignment.spaceBetween,
                      borderData: FlBorderData(show: false),
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        horizontalInterval: interval,
                        getDrawingHorizontalLine: (_) => FlLine(color: theme.colorScheme.outlineVariant, strokeWidth: 1),
                      ),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(),
                        rightTitles: const AxisTitles(),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: interval,
                            getTitlesWidget: (value, meta) => SideTitleWidget(
                              meta: meta,
                              child: Text(value.toInt().toString(), style: theme.textTheme.bodySmall),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 24,
                            getTitlesWidget: (value, meta) {
                              final i = value.toInt();
                              // 30 günde: son günden geriye 7'şer gün (bugün her zaman etiketli)
                              final show = weekly || (days.length - 1 - i) % 7 == 0;
                              if (!show || i < 0 || i >= days.length) return const SizedBox.shrink();
                              final d = days[i].date;
                              return SideTitleWidget(
                                meta: meta,
                                child: Text(weekly ? formatWeekday(d) : formatDayMonth(d), style: theme.textTheme.bodySmall),
                              );
                            },
                          ),
                        ),
                      ),
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          fitInsideHorizontally: true, // kenardaki çubukta balon ekrandan taşmasın
                          fitInsideVertically: true,
                          getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            final d = days[group.x];
                            return BarTooltipItem(
                              '${formatDayMonth(d.date)}\n',
                              theme.textTheme.labelMedium!.copyWith(color: theme.colorScheme.onInverseSurface),
                              children: [
                                TextSpan(
                                  text: '${d.fire} fire · ${d.smoke} smoke',
                                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onInverseSurface),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      barGroups: [
                        for (final (i, d) in days.indexed)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: d.total.toDouble(),
                                width: weekly ? 18 : 6,
                                color: Colors.transparent, // renk yığın parçalarından geliyor
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                                rodStackItems: [
                                  BarChartRodStackItem(0, d.fire.toDouble(), status.alarm),
                                  BarChartRodStackItem(d.fire.toDouble(), d.total.toDouble(), status.smoke),
                                ],
                              ),
                            ],
                          ),
                      ],
                    ),
                    duration: const Duration(milliseconds: 300), // aralık değişince çubuklar kayarak büyüsün
                  ),
                  if (stats.total == 0)
                    Center(
                      child: Text(
                        'No detections in the last ${stats.days} days',
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kamera başına tespitler: ad + sayı, altında yatay yığılmış çubuk (en çok tespit yapan kameraya göre ölçekli).
/// Kamera adları uzun olduğu için grafik eksenine sığmıyor; satır düzeni daha okunur.
class _CameraCard extends StatelessWidget {
  const _CameraCard({required this.stats});

  final AlertStats stats;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = context.status;
    final maxTotal = stats.cameras.fold(0, (m, c) => math.max(m, c.total));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ChartTitle('Detections per camera'),
            for (final c in stats.cameras) ...[
              const Gap(AppSpacing.md),
              Row(
                children: [
                  Expanded(child: Text(c.name, style: theme.textTheme.bodyMedium, overflow: TextOverflow.ellipsis)),
                  Text('${c.total}', style: theme.textTheme.titleSmall),
                ],
              ),
              const Gap(6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 8,
                  child: ColoredBox(
                    color: theme.colorScheme.surfaceContainerHighest, // boş kısım (iz)
                    child: Row(
                      // stretch: içi boş ColoredBox yüksekliği kendisi seçemez; Row'un dikey kısıtı gevşek
                      // (0–8 px) olunca en küçüğü (0) alıyordu → renkli parçalar görünmüyordu
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // flex: parçalar sayılarla orantılı yer kaplar (4 yangın + 0 duman, en çok 4 → çubuk dolu)
                        if (c.fire > 0) Expanded(flex: c.fire, child: ColoredBox(color: status.alarm)),
                        if (c.smoke > 0) Expanded(flex: c.smoke, child: ColoredBox(color: status.smoke)),
                        if (maxTotal - c.total > 0) Spacer(flex: maxTotal - c.total),
                        if (maxTotal == 0) const Spacer(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Yüklenirken: kartların taslağı
class _StatsSkeleton extends StatelessWidget {
  const _StatsSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget card(double height) => Card(margin: EdgeInsets.zero, child: SizedBox(height: height));
    return SkeletonPulse(
      child: Column(
        children: [
          for (var row = 0; row < 2; row++) ...[
            if (row > 0) const Gap(AppSpacing.sm),
            Row(children: [Expanded(child: card(112)), const Gap(AppSpacing.sm), Expanded(child: card(112))]),
          ],
          const Gap(AppSpacing.md),
          card(240),
        ],
      ),
    );
  }
}
