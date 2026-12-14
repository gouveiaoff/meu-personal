import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/day_plan.dart';
import '../../domain/diet.dart';
import '../../domain/phase.dart';
import '../../domain/supplements.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'info_sheet.dart';
import 'pantry_screen.dart';
import 'supplements_screen.dart';

/// 2980 → "2.980".
String fmtInt(num v) {
  final s = v.round().toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write('.');
    out.write(s[i]);
  }
  return out.toString();
}

class DietScreen extends StatelessWidget {
  const DietScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile;
    final t = s.targets;
    if (p == null || t == null) return const SizedBox.shrink();
    final session = s.todaySession;
    final menu = s.todayMenu;
    final tips = pantryTips(s.pantryFoods);
    final waterL = (p.weightKg * 35 / 1000 * 10).round() / 10;

    return ScreenList(children: [
      ScreenHeader(eyebrow: session == null ? 'Dia de descanso' : 'Dia de treino · ${session.title}', title: 'Dieta'),
      _TargetsCard(targets: t, menu: menu, cut: s.phase.phase == Phase.definicao),
      for (final m in menu) _MealCard(meal: m),
      if (tips.isNotEmpty)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Eyebrow('Fica melhor com'),
            const SizedBox(height: 8),
            for (final tip in tips)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('• $tip', style: const TextStyle(color: AppColors.muted2, height: 1.45)),
              ),
          ]),
        ),
      OutlineButton('Meus alimentos',
          icon: Icons.kitchen_outlined,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PantryScreen()))),
      const _SupplementsToday(),
      OutlineButton('Meus suplementos',
          icon: Icons.medication_outlined,
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SupplementsScreen()))),
      AppCard(
        child: Row(children: [
          const Icon(Icons.water_drop_outlined, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Água: ${waterL.toString().replaceAll('.', ',')} L por dia, mais 500 ml no dia de treino.',
                style: const TextStyle(color: AppColors.muted2, height: 1.4)),
          ),
        ]),
      ),
    ]);
  }
}

class _TargetsCard extends StatelessWidget {
  final MacroTargets targets;
  final List<MealPlan> menu;
  final bool cut;
  const _TargetsCard({required this.targets, required this.menu, required this.cut});

  Widget _macro(String label, double grams) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${grams.round()} g', style: display(20)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final total = dayTotals(menu);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Eyebrow('Meta do dia'),
        const SizedBox(height: 8),
        Text('${fmtInt(targets.kcal)} kcal', style: display(32)),
        const SizedBox(height: 4),
        Text(
          cut ? 'Definição: 20% abaixo do seu gasto, para secar sem perder músculo.' : 'Crescimento: 12% acima do seu gasto, para ganhar músculo.',
          style: const TextStyle(color: AppColors.muted2, height: 1.4),
        ),
        const SizedBox(height: 16),
        Row(children: [
          _macro('proteína', targets.protein),
          _macro('carboidrato', targets.carbs),
          _macro('gordura', targets.fat),
        ]),
        if (menu.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('Cardápio de hoje: ${fmtInt(total.kcal)} kcal · ${total.protein.round()} g de proteína',
              style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ],
      ]),
    );
  }
}

class _MealCard extends StatelessWidget {
  final MealPlan meal;
  const _MealCard({required this.meal});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(formatMinute(meal.minute), style: display(16, color: AppColors.accent)),
          const SizedBox(width: 12),
          Expanded(child: Text(meal.title, style: display(18))),
          if (meal.items.isNotEmpty)
            Text('${fmtInt(meal.kcal)} kcal', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ]),
        if (meal.items.isNotEmpty) const SizedBox(height: 8),
        for (final i in meal.items)
          InkWell(
            key: Key('meal-item-${i.food.id}'),
            borderRadius: BorderRadius.circular(10),
            onTap: () => showFoodInfo(context, i.food),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Gaps.minTouch),
              child: Row(children: [
                Expanded(child: Text(i.food.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
                const SizedBox(width: 8),
                Text(i.amountLabel, style: const TextStyle(color: AppColors.muted2, fontSize: 14)),
                const SizedBox(width: 6),
                const Icon(Icons.info_outline, size: 16, color: AppColors.muted),
              ]),
            ),
          ),
        if (meal.tip != null) ...[
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.lightbulb_outline, size: 18, color: AppColors.accent),
            const SizedBox(width: 8),
            Expanded(child: Text(meal.tip!, style: const TextStyle(color: AppColors.muted2, height: 1.45))),
          ]),
        ],
      ]),
    );
  }
}

class _SupplementsToday extends StatelessWidget {
  const _SupplementsToday();

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.todaySupplements;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Eyebrow('Suplementos de hoje'),
        const SizedBox(height: 8),
        if (list.isEmpty)
          const Text('Nenhum suplemento para hoje.', style: TextStyle(color: AppColors.muted2)),
        for (final x in list) _SupplementRow(item: x, taken: s.takenToday.contains(x.supplement.id)),
      ]),
    );
  }
}

class _SupplementRow extends StatelessWidget {
  final ScheduledSupplement item;
  final bool taken;
  const _SupplementRow({required this.item, required this.taken});

  @override
  Widget build(BuildContext context) {
    final sup = item.supplement;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => showSupplementInfo(context, sup),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(sup.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('${formatMinute(item.minute)} · ${sup.dose}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 8),
        AppChip(
          key: Key('taken-${sup.id}'),
          label: 'Tomei',
          selected: taken,
          leading: taken ? const Icon(Icons.check_rounded, size: 18, color: AppColors.accent) : null,
          onTap: () => context.read<AppState>().toggleTaken(sup.id),
        ),
      ]),
    );
  }
}
