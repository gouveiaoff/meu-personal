import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/motion.dart';

String formatRest(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Barra de descanso com contagem regressiva. Vibra no fim.
class RestTimerBar extends StatefulWidget {
  final int seconds;
  final VoidCallback onFinished;
  const RestTimerBar({super.key, required this.seconds, required this.onFinished});

  @override
  State<RestTimerBar> createState() => _RestTimerBarState();
}

class _RestTimerBarState extends State<RestTimerBar> {
  late int _left = widget.seconds;
  late int _total = widget.seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _left--);
    if (_left <= 0) {
      _timer?.cancel();
      HapticFeedback.vibrate();
      SystemSound.play(SystemSoundType.alert);
      widget.onFinished();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('rest-timer'),
      padding: const EdgeInsets.fromLTRB(Gaps.cardPad, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.card2,
        borderRadius: BorderRadius.circular(Gaps.cardRadius),
        border: Border.all(color: AppColors.accent, width: 2),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            height: 40,
            // O anel anda sem parar (não pula de segundo em segundo).
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 1, end: _total == 0 ? 0 : _left / _total),
              duration: motion(context, const Duration(seconds: 1)),
              builder: (c, v, _) => CircularProgressIndicator(
                value: v,
                strokeWidth: 4,
                backgroundColor: AppColors.line,
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Descanso', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                Text(formatRest(_left), style: display(26, color: AppColors.accent)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() {
              _left += 15;
              _total += 15;
            }),
            child: const Text('+15 s'),
          ),
          TextButton(onPressed: widget.onFinished, child: const Text('Pular')),
        ],
      ),
    );
  }
}
