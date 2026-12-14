import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/exercise.dart';
import 'package:meu_personal/domain/phase.dart';
import 'package:meu_personal/domain/profile.dart';
import 'package:meu_personal/domain/workout_plan.dart';

import '../ui/test_app.dart' show testCatalog;
import 'profile_test.dart' show sampleProfile;

const base3 = PhaseInfo(year: 1, week: 3, phase: Phase.base, isDeload: false, isTechniqueWeek: false);

Map<Muscle, int> weekly(List<SessionPlan> sessions, ExerciseCatalog c) {
  final out = <Muscle, int>{};
  for (final s in sessions) {
    for (final e in s.exercises) {
      final m = c.byId(e.exerciseId).primary;
      out[m] = (out[m] ?? 0) + e.sets;
    }
  }
  return out;
}

void main() {
  final c = testCatalog();

  test('Kaio, 5 dias de 60 min: todo treino usa bem o tempo (45–60 min)', () {
    final sessions = buildSessions(profile: sampleProfile(), phase: base3, catalog: c);
    for (final s in sessions) {
      expect(estimateMinutes(s), inInclusiveRange(45, 60), reason: '${s.id} ${s.title}');
      expect(s.exercises.length, greaterThanOrEqualTo(4), reason: '${s.id} ${s.title}');
    }
  });

  test('músculos sem foco recebem ao menos 10 séries por semana; focos recebem mais', () {
    final p = sampleProfile().copyWith(sessionMinutes: 90);
    final w = weekly(buildSessions(profile: p, phase: base3, catalog: c), c);
    for (final m in [Muscle.costas, Muscle.ombros, Muscle.coxas]) {
      expect(w[m], greaterThanOrEqualTo(10), reason: m.name);
    }
    for (final f in p.focuses) {
      expect(w[f]!, greaterThan(w[Muscle.costas]!), reason: f.name);
    }
  });
}
