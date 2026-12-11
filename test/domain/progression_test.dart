import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/exercise.dart';
import 'package:meu_personal/domain/progression.dart';
import 'package:meu_personal/domain/workout_plan.dart';

void main() {
  late Exercise legPress;
  const plan = PlannedExercise(exerciseId: 'leg_press_45', sets: 4, repMin: 8, repMax: 10, restSeconds: 90);

  setUpAll(() {
    legPress = ExerciseCatalog.fromJson(File('assets/exercises/catalog.json').readAsStringSync()).byId('leg_press_45');
  });

  List<SetLog> logs(List<int> reps, {double load = 160}) => [
        for (var i = 0; i < reps.length; i++)
          SetLog(exerciseId: 'leg_press_45', date: DateTime(2026, 12, 11), setIndex: i, loadKg: load, reps: reps[i]),
      ];

  test('bateu o topo em todas: sobe 5 kg', () {
    final d = nextLoad(lastSession: logs([10, 10, 10, 10]), plan: plan, exercise: legPress, currentLoad: 160, missStreak: 0);
    expect(d.loadKg, 165);
    expect(d.increased, isTrue);
    expect(d.missStreak, 0);
  });

  test('dentro da faixa: mantém', () {
    final d = nextLoad(lastSession: logs([10, 9, 10, 8]), plan: plan, exercise: legPress, currentLoad: 160, missStreak: 0);
    expect(d.loadKg, 160);
    expect(d.increased || d.decreased, isFalse);
  });

  test('abaixo do mínimo duas vezes seguidas: reduz 10%', () {
    final first = nextLoad(lastSession: logs([10, 7, 8, 8]), plan: plan, exercise: legPress, currentLoad: 160, missStreak: 0);
    expect(first.loadKg, 160);
    expect(first.missStreak, 1);
    final second = nextLoad(lastSession: logs([10, 7, 8, 8]), plan: plan, exercise: legPress, currentLoad: 160, missStreak: 1);
    expect(second.loadKg, 144);
    expect(second.decreased, isTrue);
    expect(second.missStreak, 0);
  });

  test('zero repetições conta como abaixo do mínimo', () {
    final d = nextLoad(lastSession: logs([0, 0, 0, 0]), plan: plan, exercise: legPress, currentLoad: 160, missStreak: 0);
    expect(d.missStreak, 1);
  });

  test('redução arredonda para baixo em 0,5 kg', () {
    final d = nextLoad(lastSession: logs([5, 5, 5, 5], load: 47), plan: plan, exercise: legPress, currentLoad: 47, missStreak: 1);
    expect(d.loadKg, 42); // 42,3 -> 42,0
  });

  test('validação de série', () {
    expect(validateSetInput(reps: '', load: '40'), isNotNull);
    expect(validateSetInput(reps: '51', load: '40'), isNotNull);
    expect(validateSetInput(reps: '10', load: '-5'), isNotNull);
    expect(validateSetInput(reps: '10', load: '501'), isNotNull);
    expect(validateSetInput(reps: '10', load: 'abc'), isNotNull);
    expect(validateSetInput(reps: '10', load: '40,5'), isNull);
    expect(validateSetInput(reps: '0', load: '0'), isNull);
  });

  test('parseLoad aceita vírgula', () {
    expect(parseLoad('40,5'), 40.5);
  });
}
