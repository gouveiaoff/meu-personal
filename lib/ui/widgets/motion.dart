import 'package:material_ui/material_ui.dart';

/// "Reduzir movimento" ligado no celular (ou nos testes): animações viram instantâneas.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Duração que respeita "reduzir movimento".
Duration motion(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;

/// Curva padrão das entradas: rápida no começo, suave no fim.
const Curve enterCurve = Curves.easeOutCubic;

/// Entra subindo e aparecendo, com um pequeno atraso por posição (cartões em sequência).
class Entrance extends StatefulWidget {
  final Widget child;
  final int index;
  const Entrance({super.key, required this.child, this.index = 0});

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  static const _step = 55, _maxDelay = 8;
  late final AnimationController _c;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay = _step * widget.index.clamp(0, _maxDelay);
    final total = delay + 420;
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
    final curve = CurvedAnimation(
      parent: _c,
      curve: Interval(delay / total, 1, curve: enterCurve),
    );
    _fade = curve;
    _slide = Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(curve);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (reduceMotion(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: SlideTransition(position: _slide, child: widget.child),
  );
}

/// Afunda um pouco enquanto o dedo está em cima (não atrapalha o toque).
class Pressable extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double scale;
  const Pressable({super.key, required this.child, this.enabled = true, this.scale = 0.97});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: motion(context, const Duration(milliseconds: 120)),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Barra de progresso que enche aos poucos (e anda suave quando o valor muda).
class AnimatedBar extends StatelessWidget {
  final double value;
  final double minHeight;
  const AnimatedBar({super.key, required this.value, this.minHeight = 8});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: motion(context, const Duration(milliseconds: 700)),
      curve: enterCurve,
      builder: (c, v, _) => LinearProgressIndicator(
        value: v,
        minHeight: minHeight,
        backgroundColor: const Color(0xFF26272D),
        color: const Color(0xFFC6F432),
      ),
    ),
  );
}

/// Número que sobe até o valor.
class CountUp extends StatelessWidget {
  final int value;
  final String Function(int) format;
  final TextStyle? style;
  const CountUp(this.value, {super.key, required this.format, this.style});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.toDouble()),
    duration: motion(context, const Duration(milliseconds: 800)),
    curve: enterCurve,
    builder: (c, v, _) => Text(format(v.round()), style: style),
  );
}

/// Um pulinho quando [trigger] liga (confirmação de "Tomei", "Fui treinar").
class Pop extends StatefulWidget {
  final bool trigger;
  final Widget child;
  const Pop({super.key, required this.trigger, required this.child});

  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: 1.08).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
    TweenSequenceItem(tween: Tween<double>(begin: 1.08, end: 1).chain(CurveTween(curve: Curves.easeInOut)), weight: 60),
  ]).animate(_c);

  @override
  void didUpdateWidget(Pop old) {
    super.didUpdateWidget(old);
    if (widget.trigger && !old.trigger && !reduceMotion(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _scale, child: widget.child);
}

/// Telas novas: aparecem subindo um pouquinho; a de trás escurece de leve.
class FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlidePageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final inCurve = CurvedAnimation(parent: animation, curve: enterCurve, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.6).animate(secondaryAnimation),
      child: FadeTransition(
        opacity: inCurve,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(inCurve),
          child: child,
        ),
      ),
    );
  }
}
