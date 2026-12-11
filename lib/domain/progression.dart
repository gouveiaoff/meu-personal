import 'exercise.dart';
import 'workout_plan.dart';

class SetLog {
  final String exerciseId;
  final DateTime date;
  final int setIndex;
  final double loadKg;
  final int reps;

  const SetLog({
    required this.exerciseId,
    required this.date,
    required this.setIndex,
    required this.loadKg,
    required this.reps,
  });
}

class LoadDecision {
  final double loadKg;
  final int missStreak;
  final bool increased;
  final bool decreased;

  const LoadDecision({required this.loadKg, required this.missStreak, this.increased = false, this.decreased = false});
}

/// Converte "40,5" ou "40.5" em número. Devolve null se não for número.
double? parseLoad(String text) => double.tryParse(text.trim().replaceAll(',', '.'));

/// Confere o que o Kaio digitou numa série. null = está ok.
String? validateSetInput({required String reps, required String load}) {
  final r = int.tryParse(reps.trim());
  if (r == null) return 'Digite quantas repetições você fez.';
  if (r < 0 || r > 50) return 'Repetições devem ficar entre 0 e 50.';
  final l = parseLoad(load);
  if (l == null) return 'Digite a carga em kg (ex.: 40 ou 42,5).';
  if (l < 0 || l > 500) return 'A carga deve ficar entre 0 e 500 kg.';
  return null;
}

/// Dupla progressão (spec §10.4).
LoadDecision nextLoad({
  required List<SetLog> lastSession,
  required PlannedExercise plan,
  required Exercise exercise,
  required double currentLoad,
  required int missStreak,
}) {
  if (lastSession.isEmpty) return LoadDecision(loadKg: currentLoad, missStreak: missStreak);

  final allTop = lastSession.length >= plan.sets && lastSession.every((s) => s.reps >= plan.repMax);
  if (allTop) {
    return LoadDecision(loadKg: currentLoad + exercise.loadStepKg, missStreak: 0, increased: exercise.loadStepKg > 0);
  }

  final missed = lastSession.any((s) => s.reps < plan.repMin);
  if (!missed) return LoadDecision(loadKg: currentLoad, missStreak: 0);

  final streak = missStreak + 1;
  if (streak >= 2) {
    final reduced = ((currentLoad * 0.9) * 2).floor() / 2;
    return LoadDecision(loadKg: reduced, missStreak: 0, decreased: true);
  }
  return LoadDecision(loadKg: currentLoad, missStreak: streak);
}
