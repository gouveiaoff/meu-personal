import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

import 'day_plan.dart';
import 'phase.dart';
import 'profile.dart';

enum FoodCategory {
  proteina('Proteínas'),
  carboidrato('Carboidratos'),
  fruta('Frutas'),
  legume('Legumes e verduras'),
  laticinio('Leite e derivados'),
  gordura('Gorduras boas');

  const FoodCategory(this.label);
  final String label;
}

/// Alimento com valores por 100 g (base TACO).
class Food {
  final String id;
  final String name;
  final FoodCategory category;
  final double kcal, protein, carbs, fat;
  final String? unitName;
  final double? unitGrams;

  /// Id do questionário ("alimentos que não come") que exclui este alimento.
  final String? exclusion;

  /// Para que serve, em uma frase.
  final String purpose;

  const Food({
    required this.id,
    required this.name,
    required this.category,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.purpose,
    this.unitName,
    this.unitGrams,
    this.exclusion,
  });

  factory Food.fromJson(Map<String, dynamic> j) => Food(
        id: j['id'] as String,
        name: j['nome'] as String,
        category: FoodCategory.values.byName(j['categoria'] as String),
        kcal: (j['kcal'] as num).toDouble(),
        protein: (j['p'] as num).toDouble(),
        carbs: (j['c'] as num).toDouble(),
        fat: (j['g'] as num).toDouble(),
        purpose: j['serve'] as String,
        unitName: j['unidade'] as String?,
        unitGrams: (j['unidadeG'] as num?)?.toDouble(),
        exclusion: j['exclusao'] as String?,
      );
}

class FoodCatalog {
  final List<Food> all;
  final Map<String, Food> _byId;
  FoodCatalog._(this.all) : _byId = {for (final f in all) f.id: f};

  factory FoodCatalog.fromJson(String json) =>
      FoodCatalog._((jsonDecode(json) as List).map((e) => Food.fromJson(e as Map<String, dynamic>)).toList());

  static final empty = FoodCatalog._(const []);

  Food byId(String id) {
    final f = _byId[id];
    if (f == null) throw ArgumentError('Alimento desconhecido: $id');
    return f;
  }

  Food? maybe(String id) => _byId[id];
}

Future<FoodCatalog> loadFoods() async => FoodCatalog.fromJson(await rootBundle.loadString('assets/dieta/alimentos.json'));

/// O que o Kaio marcou ao montar o app.
const defaultPantry = ['frango', 'ovo', 'carne_vermelha', 'arroz', 'tomate', 'whey'];

class MacroTargets {
  final double kcal, protein, carbs, fat;
  const MacroTargets({required this.kcal, required this.protein, required this.carbs, required this.fat});
}

/// Metas do dia (spec §10.6).
MacroTargets targetsFor(Profile p, PhaseInfo phase) {
  final bmr = 10 * p.weightKg + 6.25 * p.heightCm - 5 * p.age + (p.sex == Sex.masculino ? 5 : -161);
  final days = p.trainingWeekdays.length;
  final activity = days <= 3 ? 1.45 : (days <= 5 ? 1.55 : 1.7);
  final cut = phase.phase == Phase.definicao;
  final kcal = bmr * activity * (cut ? 0.8 : 1.12);
  final protein = p.weightKg * (cut ? 2.2 : 2.0);
  final fat = p.weightKg * 0.9;
  final carbs = max(0.0, (kcal - protein * 4 - fat * 9) / 4);
  return MacroTargets(kcal: kcal, protein: protein, carbs: carbs, fat: fat);
}

enum MealKind { preTreino, posTreino, cafe, lanche, almoco, jantar }

class MealSlot {
  final int minute;
  final String title;
  final MealKind kind;
  const MealSlot(this.minute, this.title, this.kind);
}

/// Refeições do Meu dia, na ordem do dia.
List<MealSlot> mealSlotsFrom(List<DayEvent> events) => [
      for (final e in events)
        if (e.kind == EventKind.preTreino)
          MealSlot(e.minute, e.title, MealKind.preTreino)
        else if (e.kind == EventKind.refeicao)
          MealSlot(
            e.minute,
            e.title,
            e.title.startsWith('Café')
                ? (e.title.contains('whey') ? MealKind.posTreino : MealKind.cafe)
                : e.title == 'Almoço'
                    ? MealKind.almoco
                    : e.title == 'Jantar'
                        ? MealKind.jantar
                        : MealKind.lanche,
          ),
    ];

const _plural = {'colher de sopa': 'colheres de sopa', 'pão': 'pães', 'maçã': 'maçãs', 'dose': 'doses'};

class MealItem {
  final Food food;
  final double grams;
  const MealItem(this.food, this.grams);

  double get kcal => food.kcal * grams / 100;
  double get protein => food.protein * grams / 100;
  double get carbs => food.carbs * grams / 100;
  double get fat => food.fat * grams / 100;

  String get amountLabel {
    final u = food.unitName, ug = food.unitGrams;
    if (u == null || ug == null) return '${grams.round()} g';
    final n = (grams / ug).round();
    final name = n == 1 ? u : (_plural[u] ?? '${u}s');
    return u == 'dose' ? '$n $name (${grams.round()} g)' : '$n $name';
  }
}

class MealPlan {
  final int minute;
  final String title;
  final bool preWorkout;
  final List<MealItem> items;
  final String? tip;
  const MealPlan({required this.minute, required this.title, required this.items, this.preWorkout = false, this.tip});

  double get kcal => items.fold(0, (a, i) => a + i.kcal);
  double get protein => items.fold(0, (a, i) => a + i.protein);
  double get carbs => items.fold(0, (a, i) => a + i.carbs);
  double get fat => items.fold(0, (a, i) => a + i.fat);

  /// "Frango 180 g, arroz 300 g, tomate 100 g" para o Meu dia e as notificações.
  String get summary => items.isEmpty
      ? (tip ?? '')
      : items.map((i) => '${i.food.name.split(' ').first} ${i.amountLabel.replaceAll(RegExp(r' \(.*\)'), '')}').join(', ');
}

MacroTargets dayTotals(List<MealPlan> meals) => MacroTargets(
      kcal: meals.fold(0, (a, m) => a + m.kcal),
      protein: meals.fold(0, (a, m) => a + m.protein),
      carbs: meals.fold(0, (a, m) => a + m.carbs),
      fat: meals.fold(0, (a, m) => a + m.fat),
    );

// Preferências por tipo de refeição (o que é mais natural comer em cada uma).
const _proteinPrefs = {
  MealKind.posTreino: ['ovo', 'iogurte', 'queijo', 'leite', 'frango', 'carne_moida'],
  MealKind.cafe: ['ovo', 'iogurte', 'queijo', 'leite', 'whey', 'frango'],
  MealKind.lanche: ['whey', 'iogurte', 'ovo', 'atum', 'leite', 'queijo', 'frango', 'carne_moida'],
};
const _mealMeats = ['frango', 'carne_vermelha', 'carne_moida', 'tilapia', 'atum'];
const _quickCarbs = ['banana', 'pao', 'aveia', 'maca'];
const _lightCarbs = ['pao', 'aveia', 'banana', 'maca', 'batata_doce', 'mandioca', 'arroz', 'arroz_integral', 'macarrao'];
const _plateCarbs = ['arroz', 'arroz_integral', 'batata_doce', 'macarrao', 'mandioca'];

double _round(Food f, double grams) {
  if (grams <= 0) return 0;
  final ug = f.unitGrams;
  if (ug != null) return max(1, (grams / ug).round()) * ug;
  return max(20, (grams / 10).round() * 10).toDouble();
}

/// Monta o cardápio do dia só com os alimentos da lista (spec §10.7).
List<MealPlan> buildMenu({
  required MacroTargets targets,
  required List<Food> pantry,
  required List<MealSlot> meals,
  required bool isTrainingDay,
  required int dayIndex,
  Set<String> excluded = const {},
}) {
  final foods = [for (final f in pantry) if (f.exclusion == null || !excluded.contains(f.exclusion)) f];
  final byId = {for (final f in foods) f.id: f};
  List<Food> pick(List<String> ids) => [for (final id in ids) ?byId[id]];
  List<Food> ofCategory(FoodCategory c) => foods.where((f) => f.category == c).toList();
  final proteins = [...ofCategory(FoodCategory.proteina), ...ofCategory(FoodCategory.laticinio)];
  final carbsAll = [...ofCategory(FoodCategory.carboidrato), ...ofCategory(FoodCategory.fruta)];
  final legumes = ofCategory(FoodCategory.legume);
  final fats = ofCategory(FoodCategory.gordura);

  // Pesos de cada refeição na proteína e no carboidrato do dia.
  const weight = {
    MealKind.posTreino: 1.2,
    MealKind.cafe: 1.0,
    MealKind.lanche: 0.7,
    MealKind.almoco: 1.3,
    MealKind.jantar: 1.2,
    MealKind.preTreino: 0.0,
  };
  final quick = pick(_quickCarbs);
  const preCarbs = 25.0;
  final preUses = quick.isNotEmpty ? preCarbs : 0.0;
  final totalWeight = meals.fold(0.0, (a, m) => a + weight[m.kind]!);

  final meats = pick(_mealMeats);
  var mainCount = 0;
  var wheyInSnack = false;
  final plans = <MealPlan>[];
  final mutable = <List<MealItem>>[];

  for (final m in meals) {
    final items = <MealItem>[];
    if (m.kind == MealKind.preTreino) {
      if (quick.isEmpty) {
        plans.add(MealPlan(
          minute: m.minute,
          title: m.title,
          preWorkout: true,
          items: const [],
          tip: 'Sem fruta ou pão na sua lista: treine só com água (e o pré-treino, se usar). '
              'Uma banana aqui ajuda muito; dá para adicionar em Meus alimentos.',
        ));
      } else {
        final f = quick.first;
        items.add(MealItem(f, _round(f, preCarbs / f.carbs * 100)));
        plans.add(MealPlan(minute: m.minute, title: m.title, preWorkout: true, items: items));
      }
      mutable.add(items);
      continue;
    }
    final share = totalWeight == 0 ? 0.0 : weight[m.kind]! / totalWeight;
    final mealP = targets.protein * share;
    final mealC = (targets.carbs - preUses) * share;

    // Carboidrato.
    final isPlate = m.kind == MealKind.almoco || m.kind == MealKind.jantar;
    var carbFoods = pick(isPlate ? _plateCarbs : _lightCarbs);
    if (carbFoods.isEmpty) carbFoods = carbsAll.where((f) => f.id != 'feijao').toList();
    final feijao = isPlate ? byId['feijao'] : null;
    var carbLeft = mealC;
    if (feijao != null) {
      final g = _round(feijao, min(150, carbLeft * 0.3 / feijao.carbs * 100));
      items.add(MealItem(feijao, g));
      carbLeft -= feijao.carbs * g / 100;
    }
    if (carbFoods.isNotEmpty && carbLeft > 5) {
      final f = carbFoods[(dayIndex + mainCount) % min(2, carbFoods.length)];
      items.add(MealItem(f, _round(f, carbLeft / f.carbs * 100)));
    }

    // Legumes no prato.
    if (isPlate) {
      for (final l in legumes.take(2)) {
        items.add(MealItem(l, 100));
      }
    }

    // Proteína.
    var pLeft = mealP - items.fold(0.0, (a, i) => a + i.protein);
    if (m.kind == MealKind.posTreino && isTrainingDay && byId['whey'] != null) {
      final w = byId['whey']!;
      items.add(MealItem(w, w.unitGrams ?? 30));
      pLeft -= w.protein * (w.unitGrams ?? 30) / 100;
    }
    List<Food> protOptions;
    if (isPlate) {
      final pool = meats.isNotEmpty ? meats : proteins;
      protOptions = pool.isEmpty ? [] : [pool[(dayIndex + (m.kind == MealKind.jantar ? 1 : 0)) % pool.length]];
    } else {
      protOptions = pick(_proteinPrefs[m.kind == MealKind.posTreino ? MealKind.posTreino : m.kind]!)
          .where((f) => !(f.id == 'whey' && (wheyInSnack || m.kind != MealKind.lanche || isTrainingDay && _hasPost(meals))))
          .toList();
      if (protOptions.isEmpty) protOptions = proteins.where((f) => f.id != 'whey').toList();
    }
    final isBreakfast = m.kind == MealKind.cafe || m.kind == MealKind.posTreino;
    if (protOptions.isNotEmpty && (pLeft > 3 || isBreakfast)) {
      final f = protOptions.first;
      var g = _round(f, max(0, pLeft) / f.protein * 100);
      // Café sem proteína de verdade não sustenta: no mínimo 2 unidades (ex.: 2 ovos).
      final hasWhey = items.any((i) => i.food.id == 'whey');
      if (isBreakfast && f.unitGrams != null) g = max(g, (hasWhey ? 1 : 2) * f.unitGrams!);
      // Prato de academia: carne de verdade, nunca menos de 120 g.
      if (isPlate) g = max(g, 120);
      if (f.id == 'whey') wheyInSnack = true;
      items.add(MealItem(f, g));
    }
    mainCount++;
    plans.add(MealPlan(minute: m.minute, title: m.title, items: items));
    mutable.add(items);
  }

  // Gordura que faltou: azeite (ou outra gordura boa) no almoço e no jantar.
  final total = dayTotals(plans);
  if (fats.isNotEmpty && total.fat < targets.fat - 5) {
    final f = fats.first;
    final plateIdx = [for (var i = 0; i < meals.length; i++) if (meals[i].kind == MealKind.almoco || meals[i].kind == MealKind.jantar) i];
    for (final i in plateIdx) {
      final need = (targets.fat - total.fat) / plateIdx.length;
      final unit = f.unitGrams ?? 10;
      final g = min(2 * unit, _round(f, need / f.fat * 100));
      mutable[i].add(MealItem(f, g));
    }
  }

  final plates = [
    for (var i = 0; i < meals.length; i++)
      if (meals[i].kind == MealKind.almoco || meals[i].kind == MealKind.jantar) i
  ];

  // Duas voltas: a carne do prato acerta a proteína e o carboidrato do prato
  // fecha as calorias (spec: o carboidrato completa).
  for (var round = 0; round < 2; round++) {
    // Sobrou proteína? Primeiro tira dos lanches (fica 1 unidade), depois da
    // carne do prato, que nunca fica abaixo de 120 g.
    var excess = dayTotals(plans).protein - targets.protein;
    if (excess > targets.protein * 0.04) {
      final small = [
        for (var i = 0; i < meals.length; i++)
          if (meals[i].kind == MealKind.lanche) i,
        for (var i = 0; i < meals.length; i++)
          if (meals[i].kind == MealKind.cafe || meals[i].kind == MealKind.posTreino) i,
      ];
      for (final i in small) {
        final items = mutable[i];
        final idx = items.indexWhere((x) => x.food.category == FoodCategory.proteina && x.food.unitGrams != null && x.food.id != 'whey');
        if (idx < 0 || excess <= 0) continue;
        final p = items[idx];
        final breakfast = meals[i].kind != MealKind.lanche;
        final units = breakfast && !items.any((x) => x.food.id == 'whey') ? 2 : 1;
        final g = _round(p.food, max(units * p.food.unitGrams!, p.grams - excess / p.food.protein * 100));
        excess -= (p.grams - g) * p.food.protein / 100;
        items[idx] = MealItem(p.food, g);
      }
    }
    if (excess.abs() > targets.protein * 0.04) {
      for (final i in plates) {
        final items = mutable[i];
        final idx = items.indexWhere((x) => x.food.category == FoodCategory.proteina && x.food.unitGrams == null);
        if (idx < 0) continue;
        final p = items[idx];
        items[idx] = MealItem(p.food, _round(p.food, max(120, p.grams - excess / plates.length / p.food.protein * 100)));
      }
    }
    final gap = targets.kcal - dayTotals(plans).kcal;
    if (gap.abs() > targets.kcal * 0.02) {
      for (final i in plates) {
        final items = mutable[i];
        final idx = items.lastIndexWhere((x) =>
            (x.food.category == FoodCategory.carboidrato || x.food.category == FoodCategory.fruta) && x.food.id != 'feijao');
        if (idx < 0) continue;
        final c = items[idx];
        items[idx] = MealItem(c.food, _round(c.food, max(0, c.grams + gap / plates.length / c.food.kcal * 100)));
      }
    }
  }
  return plans;
}

bool _hasPost(List<MealSlot> meals) => meals.any((m) => m.kind == MealKind.posTreino);

/// O que falta na lista para uma dieta mais completa.
List<String> pantryTips(List<Food> pantry) {
  final ids = pantry.map((f) => f.id).toSet();
  bool has(FoodCategory c) => pantry.any((f) => f.category == c);
  return [
    if (!has(FoodCategory.fruta)) 'Adicione uma fruta: banana antes do treino dá energia e potássio.',
    if (!ids.any(['feijao', 'aveia', 'arroz_integral', 'batata_doce'].contains))
      'Adicione feijão (ou aveia): fibra e ferro, e o arroz com feijão vira proteína completa.',
    if (!has(FoodCategory.gordura)) 'Adicione azeite: 1 colher na salada completa a gordura boa do dia.',
    if (!has(FoodCategory.legume)) 'Adicione salada ou legumes: vitaminas e fibra quase sem calorias.',
  ];
}
