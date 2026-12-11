import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/cards.dart';

/// Respiração quadrada 4-4-4-4 por 2 minutos.
class BreathingCard extends StatefulWidget {
  final bool highlight;
  const BreathingCard({super.key, this.highlight = false});

  static const phases = ['Puxe o ar', 'Segure', 'Solte', 'Segure'];
  static const phaseSeconds = 4;
  static const totalSeconds = 120;

  @override
  State<BreathingCard> createState() => _BreathingCardState();
}

class _BreathingCardState extends State<BreathingCard> {
  Timer? _timer;
  int _elapsed = 0;
  bool _running = false;
  bool _finished = false;

  int get _phase => (_elapsed ~/ BreathingCard.phaseSeconds) % 4;
  int get _left => BreathingCard.phaseSeconds - _elapsed % BreathingCard.phaseSeconds;

  void _start() {
    _timer?.cancel();
    setState(() {
      _elapsed = 0;
      _running = true;
      _finished = false;
    });
    HapticFeedback.lightImpact();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsed++);
      if (_elapsed >= BreathingCard.totalSeconds) {
        _stop(finished: true);
      } else if (_elapsed % BreathingCard.phaseSeconds == 0) {
        HapticFeedback.lightImpact();
      }
    });
  }

  void _stop({bool finished = false}) {
    _timer?.cancel();
    setState(() {
      _running = false;
      _finished = finished;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Puxar: cresce; segurar cheio: grande; soltar: diminui; segurar vazio: pequeno.
    final big = _running && (_phase == 0 || _phase == 1);
    final remaining = BreathingCard.totalSeconds - _elapsed;
    return AppCard(
      border: widget.highlight ? Border.all(color: AppColors.accent, width: 2) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (widget.highlight) ...[
          const Eyebrow('Faz comigo agora'),
          const SizedBox(height: 6),
        ],
        Text('Respiração quadrada · 2 min', style: display(18)),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: Center(
            child: AnimatedContainer(
              duration: Duration(seconds: _running ? BreathingCard.phaseSeconds : 0),
              curve: Curves.easeInOut,
              width: big ? 170 : 100,
              height: big ? 170 : 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.accent.withValues(alpha: _running ? 0.18 : 0.1),
                border: Border.all(color: AppColors.accent, width: 3),
              ),
              alignment: Alignment.center,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(
                  _running ? BreathingCard.phases[_phase] : (_finished ? 'Muito bem' : 'Pronto?'),
                  textAlign: TextAlign.center,
                  style: display(17),
                ),
                if (_running) Text('$_left', style: display(28, color: AppColors.accent)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          _running
              ? 'Faltam ${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}'
              : _finished
                  ? 'Pronto. Repara como o corpo ficou mais calmo.'
                  : 'Puxe o ar 4 s, segure 4 s, solte 4 s, segure 4 s. Acalma o corpo em poucos minutos.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted2, height: 1.45),
        ),
        const SizedBox(height: 12),
        _running
            ? OutlineButton('Parar', onPressed: _stop)
            : PrimaryButton(_finished ? 'Fazer de novo' : 'Começar', icon: Icons.air, onPressed: _start),
      ]),
    );
  }
}
