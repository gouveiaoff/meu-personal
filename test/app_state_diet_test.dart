import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/data/repository.dart';
import 'package:meu_personal/domain/day_plan.dart';
import 'package:meu_personal/domain/supplements.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'domain/profile_test.dart' show sampleProfile;
import 'ui/test_app.dart' show testCatalog, testFoods, testMind, testSupplements;

/// Segunda 14/12/2026, 05:00: dia de treino no perfil de exemplo.
Future<AppState> open(AppRepository repo) => AppState.load(
      repo: repo,
      catalog: testCatalog(),
      clock: () => DateTime(2026, 12, 14, 5),
      mind: testMind(),
      foods: testFoods(),
      supplements: testSupplements(),
    );

Future<AppRepository> memoryRepo() async {
  sqfliteFfiInit();
  return AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
}

void main() {
  late AppRepository repo;
  late AppState s;

  setUp(() async {
    repo = await memoryRepo();
    await repo.saveProfile(sampleProfile());
    s = await open(repo);
  });

  test('padrão do Kaio: alimentos e suplementos que ele já tem', () {
    expect(s.pantry, ['frango', 'ovo', 'carne_vermelha', 'arroz', 'tomate', 'whey']);
    expect(s.mySupplements.map((x) => x.id), ['creatina', 'whey', 'pre_treino', 'tribulus']);
  });

  test('cardápio de hoje usa só a despensa e bate as calorias', () {
    final ids = s.todayMenu.expand((m) => m.items).map((i) => i.food.id).toSet();
    expect(s.pantry.toSet().containsAll(ids), isTrue);
    final kcal = s.todayMenu.fold<double>(0, (a, m) => a + m.kcal);
    expect(kcal, closeTo(s.targets!.kcal, s.targets!.kcal * 0.05));
  });

  test('refeição no Meu dia mostra os alimentos do cardápio', () {
    final almoco = s.today.firstWhere((e) => e.title == 'Almoço');
    expect(almoco.subtitle, contains('Arroz'));
  });

  test('suplementos do Kaio entram no Meu dia; pré-treino 30 min antes', () {
    final sup = s.today.where((e) => e.kind == EventKind.suplemento).map((e) => e.title).toList();
    expect(sup, containsAll(['Creatina', 'Whey protein', 'Pré-treino', 'Tribulus']));
    final pre = s.today.firstWhere((e) => e.title == 'Pré-treino');
    expect(pre.minute, 330);
  });

  test('Meu dia continua em ordem a partir do acordar', () {
    final wake = s.today.first.minute;
    final rel = [for (final e in s.today) (e.minute - wake + 1440) % 1440];
    expect(rel, orderedEquals([...rel]..sort()));
  });

  test('despensa e suplementos são salvos e voltam ao abrir', () async {
    await s.togglePantry('banana');
    await s.togglePantry('tomate');
    await s.addSupplement('omega3');
    await s.removeSupplement('tribulus');
    final id = await s.addCustomSupplement(name: 'Colágeno', dose: '10 g', slot: SupplementSlot.antesDeDormir);
    final again = await open(repo);
    expect(again.pantry, ['frango', 'ovo', 'carne_vermelha', 'arroz', 'whey', 'banana']);
    expect(again.mySupplements.map((x) => x.id), ['creatina', 'whey', 'pre_treino', 'omega3', id]);
    expect(again.mySupplements.last.name, 'Colágeno');
    expect(again.today.any((e) => e.title == 'Colágeno'), isTrue);
  });

  test('sugestões não repetem o que já é meu', () async {
    expect(s.supplementSuggestions.map((x) => x.id), contains('omega3'));
    await s.addSupplement('omega3');
    expect(s.supplementSuggestions.map((x) => x.id), isNot(contains('omega3')));
  });

  test('"Tomei" é por dia e fica salvo', () async {
    await s.toggleTaken('creatina');
    expect(s.takenToday, {'creatina'});
    final again = await open(repo);
    expect(again.takenToday, {'creatina'});
    await again.toggleTaken('creatina');
    expect(again.takenToday, isEmpty);
  });

  test('suplementos de hoje vêm em ordem de horário', () {
    expect(s.todaySupplements.map((x) => x.supplement.id), ['pre_treino', 'creatina', 'whey', 'tribulus']);
  });
}
