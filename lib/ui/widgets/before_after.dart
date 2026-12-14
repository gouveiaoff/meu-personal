import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'motion.dart';

/// Foto de antes e de depois, uma sobre a outra. A linha verde mostra o antes
/// à esquerda e o depois à direita; arraste com o dedo.
class BeforeAfter extends StatefulWidget {
  final ImageProvider before;
  final ImageProvider after;

  /// Na abertura, a linha desliza sozinha uma vez para mostrar como funciona.
  final bool autoSweep;

  const BeforeAfter({super.key, required this.before, required this.after, this.autoSweep = false});

  @override
  State<BeforeAfter> createState() => BeforeAfterState();
}

class BeforeAfterState extends State<BeforeAfter> with SingleTickerProviderStateMixin {
  double position = 0.5;
  late final AnimationController _sweep = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..addListener(_onSweep);
  late final Animation<double> _path = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.5, end: 0.2).chain(CurveTween(curve: Curves.easeInOut)), weight: 35),
    TweenSequenceItem(tween: Tween(begin: 0.2, end: 0.8).chain(CurveTween(curve: Curves.easeInOut)), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 0.8, end: 0.5).chain(CurveTween(curve: Curves.easeInOut)), weight: 25),
  ]).animate(_sweep);
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && widget.autoSweep && !reduceMotion(context)) {
      _started = true;
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        if (mounted && !_sweep.isAnimating && position == 0.5) _sweep.forward(from: 0);
      });
    }
  }

  void _onSweep() => setState(() => position = _path.value);

  void _drag(double x, double width) {
    _sweep.stop();
    setState(() => position = (x / width).clamp(0.0, 1.0));
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final x = w * position;
        return Semantics(
          slider: true,
          label: 'Comparar antes e depois',
          value: '${(position * 100).round()}%',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (d) => _drag(d.localPosition.dx, w),
            onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx, w),
            onTapUp: (d) => _drag(d.localPosition.dx, w),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: Image(image: widget.before, fit: BoxFit.cover, gaplessPlayback: true),
                ),
                ClipRect(
                  clipper: _FromLeft(x),
                  child: RepaintBoundary(
                    child: Image(image: widget.after, fit: BoxFit.cover, gaplessPlayback: true),
                  ),
                ),
                Positioned(
                  left: x - 1.5,
                  top: 0,
                  bottom: 0,
                  child: Container(width: 3, color: AppColors.accent),
                ),
                Positioned(
                  left: x - 22,
                  top: h / 2 - 22,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                    child: const Icon(Icons.compare_arrows_rounded, color: AppColors.bg, size: 24),
                  ),
                ),
                const Positioned(left: 12, top: 12, child: _Tag('ANTES')),
                const Positioned(right: 12, top: 12, child: _Tag('DEPOIS', accent: true)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FromLeft extends CustomClipper<Rect> {
  final double x;
  const _FromLeft(this.x);

  @override
  Rect getClip(Size size) => Rect.fromLTRB(x, 0, size.width, size.height);

  @override
  bool shouldReclip(_FromLeft old) => old.x != x;
}

class _Tag extends StatelessWidget {
  final String text;
  final bool accent;
  const _Tag(this.text, {this.accent = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: accent ? AppColors.accent : const Color(0xCC0E0F12),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: accent ? AppColors.bg : AppColors.text,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1,
      ),
    ),
  );
}
