import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/exercise.dart';
import 'package:meu_personal/domain/phase.dart';
import 'package:meu_personal/domain/profile.dart';
import 'package:meu_personal/domain/workout_plan.dart';

import 'profile_test.dart' show sampleProfile;

const crescimento = PhaseInfo(year: 1, week: 20, phase: Phase.crescimento, isDeload: false, isTechniqueWeek: false);
const deload = PhaseInfo(year: 1, week: 24, phase: Phase.crescimento, isDeload: true, isTechniqueWeek: false);

void main() {
  late ExerciseCatalog catalog;
  setUpAll(() => catalog = ExerciseCatalog.fromJson(File('assets/exercises/catalog.json').readAsStringSync()));

  Profile profile({int days = 5, int minutes = 90, Experience exp = Experience.intermediario}) => sampleProfile().copyWith(
        trainingWeekdays: {1, 2, 3, 4, 5, 6, 7}.take(days).toSet(),
        sessionMinutes: minutes,
        experience: exp,
      );

  int weeklySets(List<SessionPlan> sessions, Muscle m) => sessions
      .expand((s) => s.exercises)
      .where((p) => catalog.byId(p.exerciseId).primary == m)
      .fold(0, (a, p) => a + p.sets);

  test('5 dias: Superiores, Inferiores, Empurrar, Puxar, Pernas + Glúteos', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    expect(s.map((e) => e.title), ['Superiores', 'Inferiores', 'Empurrar', 'Puxar', 'Pernas + Glúteos']);
    expect(s.map((e) => e.id), ['A', 'B', 'C', 'D', 'E']);
  });

  test('3, 4 e 6 dias geram 3, 4 e 6 sessões', () {
    for (final d in [3, 4, 6]) {
      expect(buildSessions(profile: profile(days: d), phase: crescimento, catalog: catalog).length, d);
    }
  });

  test('focos ganham ~15 séries por semana; sem foco ~10 (treino de 90 min)', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    expect(weeklySets(s, Muscle.gluteos), inInclusiveRange(14, 16));
    expect(weeklySets(s, Muscle.peitoral), inInclusiveRange(14, 16));
    expect(weeklySets(s, Muscle.costas), inInclusiveRange(9, 11));
  });

  test('abdômen em foco aparece em 4 sessões', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    final withAbs = s.where((x) => x.exercises.any((p) => catalog.byId(p.exerciseId).primary == Muscle.abdomen));
    expect(withAbs.length, 4);
  });

  test('toda sessão cabe no tempo escolhido (45, 60, 90 min)', () {
    for (final days in [3, 4, 5, 6]) {
      for (final m in [45, 60, 90]) {
        for (final s in buildSessions(profile: profile(days: days, minutes: m), phase: crescimento, catalog: catalog)) {
          expect(estimateMinutes(s), lessThanOrEqualTo(m), reason: '$days dias, $m min, ${s.title}');
          expect(s.exercises, isNotEmpty);
        }
      }
    }
  });

  test('semana leve tem cerca de metade das séries', () {
    total(PhaseInfo ph) => buildSessions(profile: profile(), phase: ph, catalog: catalog)
        .expand((s) => s.exercises)
        .fold(0, (a, p) => a + p.sets);
    final normal = total(crescimento);
    expect(total(deload), inInclusiveRange(normal ~/ 2 - 4, normal ~/ 2 + 4));
  });

  test('em sessão com glúteos em foco, o primeiro exercício é de glúteos', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    final legs = s.firstWhere((x) => x.title == 'Pernas + Glúteos');
    expect(catalog.byId(legs.exercises.first.exerciseId).primary, Muscle.gluteos);
  });

  test('básicos: 6–8 repetições, 2:30 de descanso', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    for (final p in s.expand((x) => x.exercises)) {
      if (catalog.byId(p.exerciseId).kind == ExerciseKind.basico) {
        expect([p.repMin, p.repMax, p.restSeconds], [6, 8, 150]);
      }
    }
  });

  test('iniciante na base faz menos séries que intermediário', () {
    const base = PhaseInfo(year: 1, week: 6, phase: Phase.base, isDeload: false, isTechniqueWeek: false);
    total(Experience e) => buildSessions(profile: profile(exp: e), phase: base, catalog: catalog)
        .expand((s) => s.exercises)
        .fold(0, (a, p) => a + p.sets);
    expect(total(Experience.iniciante), lessThan(total(Experience.intermediario)));
  });

  test('no máximo um exercício básico por músculo em cada sessão', () {
    for (final s in buildSessions(profile: profile(), phase: crescimento, catalog: catalog)) {
      for (final m in Muscle.values) {
        final basics = s.exercises.where((p) {
          final e = catalog.byId(p.exerciseId);
          return e.primary == m && e.kind == ExerciseKind.basico;
        });
        expect(basics.length, lessThanOrEqualTo(1), reason: '${s.title} ${m.label}');
      }
    }
  });

  test('dia de Puxar tem bíceps (rosca), dia de Empurrar tem tríceps', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    armIds(String title) => s
        .firstWhere((x) => x.title == title)
        .exercises
        .map((p) => p.exerciseId)
        .where((id) => catalog.byId(id).primary == Muscle.bracos);
    expect(armIds('Puxar'), everyElement(startsWith('rosca')));
    expect(armIds('Empurrar'), everyElement(isNot(startsWith('rosca'))));
  });

  test('o primeiro exercício de peito muda entre as duas sessões de peito', () {
    final s = buildSessions(profile: profile(), phase: crescimento, catalog: catalog);
    firstChest(String title) => s
        .firstWhere((x) => x.title == title)
        .exercises
        .firstWhere((p) => catalog.byId(p.exerciseId).primary == Muscle.peitoral)
        .exerciseId;
    expect(firstChest('Superiores'), isNot(firstChest('Empurrar')));
  });

  test('sem exercício repetido na mesma sessão', () {
    for (final s in buildSessions(profile: profile(days: 3), phase: crescimento, catalog: catalog)) {
      final ids = s.exercises.map((e) => e.exerciseId).toList();
      expect(ids.toSet().length, ids.length);
    }
  });
}
