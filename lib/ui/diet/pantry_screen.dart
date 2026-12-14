import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/diet.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'info_sheet.dart';

/// "Meus alimentos": o que o Kaio tem em casa. O cardápio usa só isso.
class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final excluded = s.profile?.excludedFoods.toSet() ?? const <String>{};
    final available = [for (final f in s.foods.all) if (f.exclusion == null || !excluded.contains(f.exclusion)) f];
    final tips = pantryTips(s.pantryFoods);

    return Scaffold(
      appBar: AppBar(title: const Text('Meus alimentos'), backgroundColor: AppColors.bg),
      // Coluna inteira (não preguiçosa): são poucos itens e todos ficam montados.
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text.rich(
            TextSpan(children: [
              TextSpan(text: 'Marque o que você tem em casa. O cardápio é montado só com isso. Toque no '),
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Icon(Icons.info_outline, size: 16, color: AppColors.muted2),
              ),
              TextSpan(text: ' para saber para que serve cada um.'),
            ]),
            style: TextStyle(color: AppColors.muted2, height: 1.45),
          ),
          for (final c in FoodCategory.values)
            if (available.any((f) => f.category == c)) ...[
              const SizedBox(height: 20),
              Eyebrow(c.label),
              const SizedBox(height: 8),
              for (final f in available.where((f) => f.category == c))
                _FoodRow(food: f, selected: s.pantry.contains(f.id)),
            ],
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 20),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Eyebrow('Dica'),
                for (final t in tips)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('• $t', style: const TextStyle(color: AppColors.muted2, height: 1.45)),
                  ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  final Food food;
  final bool selected;
  const _FoodRow({required this.food, required this.selected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        key: Key('food-${food.id}'),
        padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
        border: Border.all(color: selected ? AppColors.accent : AppColors.card, width: 2),
        onTap: () => context.read<AppState>().togglePantry(food.id),
        child: Row(children: [
          Icon(selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? AppColors.accent : AppColors.muted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(food.name,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: selected ? AppColors.text : AppColors.muted2)),
          ),
          IconButton(
            tooltip: 'Para que serve',
            icon: const Icon(Icons.info_outline, color: AppColors.muted),
            onPressed: () => showFoodInfo(context, food),
          ),
        ]),
      ),
    );
  }
}
