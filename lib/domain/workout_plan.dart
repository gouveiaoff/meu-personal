import 'exercise.dart';
import 'phase.dart';
import 'profile.dart';

class PlannedExercise {
  final String exerciseId;
  final int sets;
  final int repMin;
  final int repMax;
  final int restSeconds;

  const PlannedExercise({
    required this.exerciseId,
    required this.sets,
    required this.repMin,
    required this.repMax,
    required this.restSeconds,
  });
}

class SessionPlan {
  final String id;
  final String title;
  final List<Muscle> muscles;
  final List<PlannedExercise> exercises;

  const SessionPlan({required this.id, required this.title, required this.muscles, required this.exercises});
}

/// Séries, repetições e descanso de cada tipo de exercício (spec §10.4).
class _Scheme {
  final int sets, repMin, repMax, rest;
  const _Scheme(this.sets, this.repMin, this.repMax, this.rest);
}

const _schemes = {
  ExerciseKind.basico: _Scheme(4, 6, 8, 150),
  ExerciseKind.acessorio: _Scheme(3, 8, 12, 90),
  ExerciseKind.isolador: _Scheme(3, 12, 15, 60),
};

const _upper = [Muscle.peitoral, Muscle.costas, Muscle.ombros, Muscle.bracos, Muscle.abdomen];
const _lower = [Muscle.gluteos, Muscle.coxas, Muscle.panturrilha, Muscle.abdomen];
const _push = [Muscle.peitoral, Muscle.ombros, Muscle.bracos];
const _pull = [Muscle.costas, Muscle.bracos, Muscle.abdomen];
const _legs = [Muscle.gluteos, Muscle.coxas, Muscle.panturrilha, Muscle.abdomen];

/// Divisão do treino pelo número de dias (spec §10.2).
List<(String, List<Muscle>)> _split(int days) {
  switch (days) {
    case <= 3:
      return [for (final l in ['A', 'B', 'C']) ('Corpo inteiro $l', Muscle.values)];
    case 4:
      return [('Superiores', _upper), ('Inferiores', _lower), ('Superiores', _upper), ('Inferiores', _lower)];
    case 5:
      return [('Superiores', _upper), ('Inferiores', _lower), ('Empurrar', _push), ('Puxar', _pull), ('Pernas + Glúteos', _legs)];
    default:
      return [('Empurrar', _push), ('Puxar', _pull), ('Pernas', _legs), ('Empurrar', _push), ('Puxar', _pull), ('Pernas', _legs)];
  }
}

int estimateMinutes(SessionPlan s) {
  var seconds = 0;
  for (final p in s.exercises) {
    seconds += p.sets * (45 + p.restSeconds) + 60;
  }
  return (seconds / 60).ceil();
}

class _Item {
  final Muscle muscle;
  final bool focus;
  final Exercise exercise;
  int sets;
  _Item(this.muscle, this.focus, this.exercise, this.sets);
}

int _minutes(List<_Item> items) {
  var seconds = 0;
  for (final i in items) {
    seconds += i.sets * (45 + _schemes[i.exercise.kind]!.rest) + 60;
  }
  return (seconds / 60).ceil();
}

List<SessionPlan> buildSessions({required Profile profile, required PhaseInfo phase, required ExerciseCatalog catalog}) {
  final split = _split(profile.trainingWeekdays.length);
  final focuses = profile.focuses.toSet();

  // Quais sessões têm cada músculo. Abdômen em foco entra em até 4 sessões.
  final sessionMuscles = [for (final s in split) s.$2.toList()];
  if (focuses.contains(Muscle.abdomen)) {
    var count = sessionMuscles.where((m) => m.contains(Muscle.abdomen)).length;
    for (final m in sessionMuscles) {
      if (count >= 4) break;
      if (!m.contains(Muscle.abdomen)) {
        m.add(Muscle.abdomen);
        count++;
      }
    }
  }

  double factor = 1;
  if (profile.experience == Experience.iniciante && phase.phase == Phase.base) factor *= 0.8;
  if (profile.experience == Experience.avancado && phase.phase != Phase.base) factor *= 1.1;
  if (phase.isDeload) factor *= 0.5;

  final perSession = <Muscle, int>{};
  for (final m in Muscle.values) {
    final count = sessionMuscles.where((s) => s.contains(m)).length;
    if (count == 0) continue;
    final weekly = ((focuses.contains(m) ? 18 : 14) * factor).round();
    perSession[m] = (weekly / count).ceil();
  }

  final occurrence = <Muscle, int>{};
  final sessions = <SessionPlan>[];
  for (var i = 0; i < split.length; i++) {
    final muscles = _ordered(sessionMuscles[i], profile.focuses);
    final used = <String>{};
    final items = <_Item>[];
    for (final m in muscles) {
      final k = occurrence[m] = (occurrence[m] ?? -1) + 1;
      items.addAll(_fill(m, focuses.contains(m), perSession[m]!, k, catalog, used, split[i].$1));
    }
    _fitTime(items, profile.sessionMinutes);
    if (!phase.isDeload) {
      _fillTime(items, profile.sessionMinutes, muscles, focuses, catalog, used, split[i].$1, occurrence);
    }
    sessions.add(SessionPlan(
      id: String.fromCharCode(65 + i),
      title: split[i].$1,
      muscles: muscles,
      exercises: [
        for (final it in items)
          PlannedExercise(
            exerciseId: it.exercise.id,
            sets: it.sets,
            repMin: _schemes[it.exercise.kind]!.repMin,
            repMax: _schemes[it.exercise.kind]!.repMax,
            restSeconds: _schemes[it.exercise.kind]!.rest,
          ),
      ],
    ));
  }
  return sessions;
}

/// Focos primeiro (na ordem escolhida), depois os outros; panturrilha e abdômen no fim.
List<Muscle> _ordered(List<Muscle> muscles, List<Muscle> focuses) {
  const tail = [Muscle.panturrilha, Muscle.abdomen];
  final first = [for (final f in focuses) if (muscles.contains(f) && !tail.contains(f)) f];
  final middle = [for (final m in muscles) if (!first.contains(m) && !tail.contains(m)) m];
  final end = [for (final m in tail) if (muscles.contains(m)) m];
  return [...first, ...middle, ...end];
}

List<T> _rotate<T>(List<T> l, int k) => l.isEmpty ? l : [...l.skip(k % l.length), ...l.take(k % l.length)];

bool _isBiceps(Exercise e) => e.id.startsWith('rosca');

/// Ordem de escolha: um básico só (pesado), depois acessórios e isoladores,
/// e os outros básicos por último. Braços: bíceps no Puxar, tríceps no Empurrar.
List<_Item> _fill(Muscle m, bool focus, int target, int k, ExerciseCatalog catalog, Set<String> used, String title) {
  var options = catalog.forMuscle(m);
  if (m == Muscle.bracos) {
    if (title == 'Puxar') options = options.where(_isBiceps).toList();
    if (title == 'Empurrar') options = options.where((e) => !_isBiceps(e)).toList();
    if (title != 'Puxar' && title != 'Empurrar') {
      // Alterna bíceps e tríceps.
      final b = options.where(_isBiceps).toList(), t = options.where((e) => !_isBiceps(e)).toList();
      options = [for (var i = 0; i < b.length || i < t.length; i++) ...[if (i < b.length) b[i], if (i < t.length) t[i]]];
    }
  }
  final basics = _rotate(options.where((e) => e.kind == ExerciseKind.basico).toList(), k);
  final ordered = [
    ...basics.take(1),
    ..._rotate(options.where((e) => e.kind == ExerciseKind.acessorio).toList(), k),
    ..._rotate(options.where((e) => e.kind == ExerciseKind.isolador).toList(), k),
  ].where((e) => !used.contains(e.id));
  final items = <_Item>[];
  var remaining = target;
  for (final e in ordered) {
    if (remaining <= 0) break;
    if (remaining == 1 && items.isNotEmpty) {
      // Uma série sobrando vai para o exercício anterior, sem criar outro.
      items.last.sets++;
      remaining = 0;
      break;
    }
    final base = _schemes[e.kind]!.sets;
    final sets = remaining >= base ? base : (remaining < 2 ? 2 : remaining);
    items.add(_Item(m, focus, e, sets));
    used.add(e.id);
    remaining -= sets;
  }
  return items;
}

/// Sobrou tempo? Completa com mais trabalho para os músculos do dia,
/// na ordem do treino: primeiro outro exercício, depois uma série a mais.
void _fillTime(List<_Item> items, int minutes, List<Muscle> muscles, Set<Muscle> focuses, ExerciseCatalog catalog,
    Set<String> used, String title, Map<Muscle, int> occurrence) {
  bool fits() => _minutes(items) <= minutes;
  void insertAfterMuscle(_Item it) {
    final last = items.lastIndexWhere((x) => x.muscle == it.muscle);
    items.insert(last < 0 ? items.length : last + 1, it);
  }

  var changed = true;
  while (changed) {
    changed = false;
    for (final m in muscles) {
      final extra = _fill(m, focuses.contains(m), 20, (occurrence[m] ?? 0) + 1, catalog, {...used}, title)
          .where((x) => x.exercise.kind != ExerciseKind.basico)
          .toList();
      if (extra.isNotEmpty) {
        final it = extra.first..sets = _schemes[extra.first.exercise.kind]!.sets;
        insertAfterMuscle(it);
        if (fits()) {
          used.add(it.exercise.id);
          changed = true;
          continue;
        }
        items.remove(it);
      }
      for (final it in items.where((x) => x.muscle == m && x.sets < 4)) {
        it.sets++;
        if (fits()) {
          changed = true;
          break;
        }
        it.sets--;
      }
    }
  }
}

/// Corta até caber no tempo (spec §10.3): primeiro o que não é foco.
void _fitTime(List<_Item> items, int minutes) {
  bool over() => _minutes(items) > minutes;
  bool lastOfMuscle(_Item it) => items.where((x) => x.muscle == it.muscle).length == 1;

  bool removeWhere(bool Function(_Item) test) {
    for (var i = items.length - 1; i >= 0; i--) {
      if (test(items[i]) && !lastOfMuscle(items[i])) {
        items.removeAt(i);
        return true;
      }
    }
    return false;
  }

  bool reduceWhere(bool Function(_Item) test) {
    for (var i = items.length - 1; i >= 0; i--) {
      if (test(items[i]) && items[i].sets > 2) {
        items[i].sets--;
        return true;
      }
    }
    return false;
  }

  bool dropMuscle() {
    // Último recurso em treinos curtos: tira um músculo sem foco inteiro (o de trás).
    for (var i = items.length - 1; i >= 0; i--) {
      final m = items[i].muscle;
      final muscleCount = items.map((x) => x.muscle).toSet().length;
      if (!items[i].focus && muscleCount > 1) {
        items.removeWhere((x) => x.muscle == m);
        return true;
      }
    }
    return false;
  }

  final stages = <bool Function()>[
    () => removeWhere((it) => !it.focus && it.exercise.kind != ExerciseKind.basico),
    () => removeWhere((it) => !it.focus),
    () => reduceWhere((it) => !it.focus),
    () => reduceWhere((it) => it.focus),
    () => removeWhere((it) => it.focus),
    dropMuscle,
  ];
  for (final stage in stages) {
    while (over() && stage()) {}
    if (!over()) return;
  }
}
