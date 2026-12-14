import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/exercise.dart';
import 'package:meu_personal/domain/profile.dart';

void main() {
  late ExerciseCatalog catalog;

  setUpAll(() {
    catalog = ExerciseCatalog.fromJson(File('assets/exercises/catalog.json').readAsStringSync());
  });

  test('catálogo tem pelo menos 80 exercícios com ids únicos', () {
    expect(catalog.all.length, greaterThanOrEqualTo(80));
    expect(catalog.all.map((e) => e.id).toSet().length, catalog.all.length);
  });

  test('cada músculo tem pelo menos 6 exercícios', () {
    for (final m in Muscle.values) {
      expect(catalog.forMuscle(m).length, greaterThanOrEqualTo(6), reason: m.label);
    }
  });

  test('músculos grandes têm pelo menos um exercício básico', () {
    for (final m in [Muscle.peitoral, Muscle.costas, Muscle.coxas, Muscle.gluteos, Muscle.ombros]) {
      expect(catalog.forMuscle(m).any((e) => e.kind == ExerciseKind.basico), isTrue, reason: m.label);
    }
  });

  test('exercícios-chave dos focos existem', () {
    ids(Muscle m) => catalog.forMuscle(m).map((e) => e.id).toSet();
    expect(ids(Muscle.gluteos), containsAll(['elevacao_pelvica_barra', 'agachamento_bulgaro', 'stiff_barra', 'abducao_maquina']));
    expect(ids(Muscle.abdomen), containsAll(['abdominal_polia', 'elevacao_pernas_barra', 'prancha']));
    expect(ids(Muscle.coxas), containsAll(['leg_press_45', 'agachamento_livre', 'cadeira_extensora']));
  });

  test('equivalentes existem, treinam o mesmo músculo e não estão vazios', () {
    for (final e in catalog.all) {
      expect(e.equivalents, isNotEmpty, reason: e.id);
      for (final id in e.equivalents) {
        expect(catalog.byId(id).primary, e.primary, reason: '${e.id} -> $id');
      }
    }
  });

  test('cada exercício ensina: ajuste, 3+ passos, 2+ erros e 2 fotos', () {
    for (final e in catalog.all) {
      expect(e.setup.trim(), isNotEmpty, reason: e.id);
      expect(e.steps.length, greaterThanOrEqualTo(3), reason: e.id);
      expect(e.mistakes.length, greaterThanOrEqualTo(2), reason: e.id);
      expect(e.images.length, 2, reason: e.id);
      for (final img in e.images) {
        expect(File(img).existsSync(), isTrue, reason: img);
      }
    }
  });

  test('fotos dos exercícios são leves (WebP, até 60 KB cada, menos de 6 MB no total)', () {
    var total = 0;
    for (final e in catalog.all) {
      for (final img in e.images) {
        expect(img, endsWith('.webp'), reason: img);
        final size = File(img).lengthSync();
        expect(size, lessThanOrEqualTo(60 * 1024), reason: img);
        total += size;
      }
    }
    expect(total, lessThan(6 * 1000 * 1000));
  });

  test('passo de carga: 5 kg em pernas/glúteos com barra ou máquina, 0 no peso do corpo, 2,5 no resto', () {
    for (final e in catalog.all) {
      final heavyLower = (e.primary == Muscle.coxas || e.primary == Muscle.gluteos) &&
          (e.equipment == Equipment.barra || e.equipment == Equipment.maquina);
      final expected = e.equipment == Equipment.pesoCorporal ? 0.0 : (heavyLower ? 5.0 : 2.5);
      expect(e.loadStepKg, expected, reason: e.id);
    }
  });
}
