import 'package:material_ui/material_ui.dart';

import '../../domain/diet.dart';
import '../../domain/supplements.dart';
import '../theme.dart';
import '../widgets/cards.dart';

String _g(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1).replaceAll('.', ',');

/// Selo de evidência: verde forte, cinza moderada, apagado fraca.
class EvidenceBadge extends StatelessWidget {
  final Evidence evidence;
  const EvidenceBadge(this.evidence, {super.key});

  @override
  Widget build(BuildContext context) {
    final color = switch (evidence) {
      Evidence.forte => AppColors.accent,
      Evidence.moderada => AppColors.muted2,
      Evidence.fraca => AppColors.muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), border: Border.all(color: color)),
      child: Text(evidence.label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

Future<void> _sheet(BuildContext context, List<Widget> children) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      builder: (c) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.85),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(Gaps.side, 20, Gaps.side, 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              ...children,
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: TextButton(onPressed: () => Navigator.of(c).pop(), child: const Text('Entendi')),
              ),
            ]),
          ),
        ),
      ),
    );

Widget _section(String title, String text) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Eyebrow(title),
        const SizedBox(height: 6),
        Text(text, style: const TextStyle(color: AppColors.muted2, height: 1.5, fontSize: 15)),
      ]),
    );

Widget _caution(String text) => Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppColors.card2, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline, color: AppColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.text, height: 1.45))),
        ]),
      ),
    );

Future<void> showFoodInfo(BuildContext context, Food f) => _sheet(context, [
      Text(f.name, style: display(22)),
      const SizedBox(height: 4),
      Text(f.category.label, style: const TextStyle(color: AppColors.muted)),
      _section('Para que serve', f.purpose),
      _section(
        'Em 100 g',
        '${_g(f.kcal)} kcal · ${_g(f.protein)} g de proteína · ${_g(f.carbs)} g de carboidrato · ${_g(f.fat)} g de gordura'
            '${f.unitName == null ? '' : '\n1 ${f.unitName} ≈ ${_g(f.unitGrams!)} g'}',
      ),
    ]);

Future<void> showSupplementInfo(BuildContext context, Supplement s) => _sheet(context, [
      Text(s.name, style: display(22)),
      if (s.evidence != null) ...[const SizedBox(height: 10), EvidenceBadge(s.evidence!)],
      _section('Para que serve', s.purpose.isEmpty ? 'Suplemento que você adicionou.' : s.purpose),
      _section('Quanto e quando', '${s.dose}\n${s.slot.label} · ${s.frequency.label.toLowerCase()}'),
      if (s.caution != null) _caution(s.caution!),
    ]);
