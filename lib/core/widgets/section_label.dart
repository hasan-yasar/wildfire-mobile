import 'package:material_ui/material_ui.dart';

import '../theme/app_spacing.dart';

/// Küçük, büyük harfli, sönük bölüm başlığı: "TODAY", "SERVER", "APPEARANCE".
/// Alerts'teki gün başlıkları ve Account'taki ayar grupları aynı görünsün diye ortak.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.md, 0, AppSpacing.sm),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant, letterSpacing: 0.8),
      ),
    );
  }
}
