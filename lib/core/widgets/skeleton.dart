import 'package:material_ui/material_ui.dart';

/// Yükleniyor iskeleti: gelecek içeriğin gri taslağı, hafifçe "nefes alır" (opaklık 0.45 ↔ 1).
/// Veri gelince aynı yere gerçek içerik oturur → sayfa zıplamaz, kullanıcı ne geleceğini önceden görür.
///
/// Animasyon tek bir [SkeletonPulse]'ta; içindeki bütün [SkeletonBox]'lar birlikte nefes alır.
/// SingleTickerProviderStateMixin TickerMode'a uyar: gizli sekmede / örtülü sayfada animasyon kendiliğinden durur.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: widget.child,
    );
  }
}

/// İskeletin tek parçası: yuvarlatılmış gri kutu (yazı satırı, fotoğraf, ikon yerine)
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({super.key, this.width, this.height = 14, this.radius = 6, this.color});

  final double? width; // null → bulunduğu yer kadar geniş
  final double height;
  final double radius;
  final Color? color;

  /// Daire (ikon/avatar yeri)
  const SkeletonBox.circle({super.key, required double size, this.color})
      : width = size,
        height = size,
        radius = size / 2;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}
