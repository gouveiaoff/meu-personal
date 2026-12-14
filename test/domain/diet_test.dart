import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/day_plan.dart';
import 'package:meu_personal/domain/diet.dart';
import 'package:meu_personal/domain/phase.dart';

import 'profile_test.dart' show sampleProfile;

final foods = FoodCatalog.fromJson(File('assets/dieta/alimentos.json').readAsStringSync());
const base = PhaseInfo(year: 1, week: 3, phase: Phase.base, isDeload: false, isTechniqueWeek: false);
const definicao = PhaseInfo(year: 1, week: 45, phase: Phase.definicao, isDeload: false, isTechniqueWeek: false);
const kaioPantry = ['frango', 'ovo', 'carne_vermelha', 'arroz', 'tomate', 'whey'];

List<MealPlan> menu({List<String> pantry = kaioPantry, bool training = true, int day = 0, Set<String> excluded = const {}}) {
  final p = sampleProfile();
  final events = buildDay(profile: p, isTrainingDay: training, sessionTitle: 'Puxar');
  return buildMenu(
    targets: targetsFor(p, base),
    pantry: [for (final id in pantry) foods.byId(id)],
    excluded: excluded,
    meals: mealSlotsFrom(events),
    isTrainingDay: training,
    dayIndex: day,
  );
}

void main() {
  test('metas do Kaio na base: ~2.980 kcal, 145 g proteína, 65 g gordura', () {
    final t = targetsFor(sampleProfile(), base);
    expect(t.kcal, closeTo(2980, 30));
    expect(t.protein, closeTo(145, 2));
    expect(t.fat, closeTo(65, 2));
    expect(t.carbs, closeTo((t.kcal - t.protein * 4 - t.fat * 9) / 4, 1));
  });

  test('na definição as calorias caem 20% e a proteína sobe', () {
    final b = targetsFor(sampleProfile(), base), d = targetsFor(sampleProfile(), definicao);
    expect(d.kcal, closeTo(b.kcal / 1.12 * 0.8, 30));
    expect(d.protein, greaterThan(b.protein));
  });

  test('cardápio usa só os alimentos marcados', () {
    final ids = menu().expand((m) => m.items).map((i) => i.food.id).toSet();
    expect(kaioPantry.toSet().containsAll(ids), isTrue, reason: '$ids');
    expect(ids, containsAll(['frango', 'carne_vermelha', 'ovo', 'arroz']));
  });

  test('almoço e jantar têm carne de verdade: 120 g ou mais', () {
    for (final training in [true, false]) {
      for (final m in menu(training: training).where((m) => m.title == 'Almoço' || m.title == 'Jantar')) {
        final meat = m.items.firstWhere((i) => i.food.category == FoodCategory.proteina);
        expect(meat.grams, greaterThanOrEqualTo(120), reason: '${m.title} treino=$training');
      }
    }
  });

  test('o dia bate a meta: calorias ±5%; proteína é piso, até +20%', () {
    for (final training in [true, false]) {
      final t = targetsFor(sampleProfile(), base);
      final total = dayTotals(menu(training: training));
      expect(total.kcal, closeTo(t.kcal, t.kcal * 0.05), reason: 'treino=$training');
      expect(total.protein, inInclusiveRange(t.protein * 0.95, t.protein * 1.2), reason: 'treino=$training');
    }
  });

  test('refeições seguem os horários do Meu dia e o número escolhido', () {
    final m = menu();
    final main = m.where((x) => !x.preWorkout).toList();
    expect(main.length, sampleProfile().mealsPerDay);
    expect(main.map((x) => x.title), containsAll(['Almoço', 'Jantar']));
    expect(m.first.title, 'Lanche pré-treino');
  });

  test('frango e carne revezam entre almoço e jantar de um dia para o outro', () {
    String protein(List<MealPlan> m, String title) =>
        m.firstWhere((x) => x.title == title).items.firstWhere((i) => i.food.category == FoodCategory.proteina).food.id;
    final d0 = menu(day: 0), d1 = menu(day: 1);
    expect(protein(d0, 'Almoço'), isNot(protein(d0, 'Jantar')));
    expect(protein(d1, 'Almoço'), protein(d0, 'Jantar'));
  });

  test('whey entra no café pós-treino só em dia de treino', () {
    bool hasWhey(MealPlan m) => m.items.any((i) => i.food.id == 'whey');
    expect(hasWhey(menu().firstWhere((m) => m.title.startsWith('Café'))), isTrue);
    expect(hasWhey(menu(training: false).firstWhere((m) => m.title.startsWith('Café'))), isFalse);
  });

  test('sem fruta ou pão, o pré-treino vira dica em vez de comida', () {
    final pre = menu().firstWhere((m) => m.preWorkout);
    expect(pre.items, isEmpty);
    expect(pre.tip, contains('banana'));
    final withBanana = menu(pantry: [...kaioPantry, 'banana']).firstWhere((m) => m.preWorkout);
    expect(withBanana.items.single.food.id, 'banana');
  });

  test('alimentos que não come nunca aparecem', () {
    final ids = menu(pantry: [...kaioPantry, 'atum', 'banana'], excluded: {'peixe', 'ovo'}).expand((m) => m.items).map((i) => i.food.id);
    expect(ids, isNot(contains('atum')));
    expect(ids, isNot(contains('ovo')));
  });

  test('quantidade em unidades quando faz sentido', () {
    final cafe = menu().firstWhere((m) => m.title.startsWith('Café'));
    final ovo = cafe.items.firstWhere((i) => i.food.id == 'ovo');
    expect(ovo.amountLabel, matches(RegExp(r'^\d+ ovos?$')));
    expect(cafe.items.firstWhere((i) => i.food.id == 'whey').amountLabel, '1 dose (30 g)');
    final almoco = menu().firstWhere((m) => m.title == 'Almoço');
    expect(almoco.items.firstWhere((i) => i.food.id == 'arroz').amountLabel, matches(RegExp(r'^\d+0 g$')));
  });

  test('dicas apontam o que falta na lista', () {
    final tips = pantryTips([for (final id in kaioPantry) foods.byId(id)]);
    expect(tips.join(' '), contains('fruta'));
    expect(tips.join(' '), contains('feijão'));
    expect(pantryTips([for (final id in [...kaioPantry, 'banana', 'feijao', 'azeite']) foods.byId(id)]), isEmpty);
  });

  test('todo alimento tem explicação de para que serve', () {
    for (final f in foods.all) {
      expect(f.purpose.length, greaterThan(20), reason: f.id);
    }
  });
}
