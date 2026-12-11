import 'profile.dart';

enum Phase {
  base('Base'),
  crescimento('Crescimento'),
  definicao('Definição');

  const Phase(this.label);
  final String label;
}

/// O que o Kaio escolheu na semana 39: definir ou seguir crescendo.
enum CutChoice { undecided, definir, crescer }

class PhaseInfo {
  final int year;
  final int week;
  final Phase phase;
  final bool isDeload;
  final bool isTechniqueWeek;

  const PhaseInfo({
    required this.year,
    required this.week,
    required this.phase,
    required this.isDeload,
    required this.isTechniqueWeek,
  });

  /// Número da fase (1 = Base, 2 = Crescimento, 3 = Definição), como nas telas.
  int get phaseNumber => phase.index + 1;
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// Diferença em dias de calendário, ignorando a hora (e o horário de verão).
int daysBetweenDates(DateTime a, DateTime b) {
  final ua = DateTime.utc(a.year, a.month, a.day);
  final ub = DateTime.utc(b.year, b.month, b.day);
  return ub.difference(ua).inDays;
}

PhaseInfo phaseFor({
  required DateTime start,
  required DateTime today,
  required Experience experience,
  required CutChoice cutChoice,
}) {
  final days = daysBetweenDates(start, today);
  final week0 = days < 0 ? 0 : days ~/ 7;
  final year = week0 ~/ 52 + 1;
  final week = week0 % 52 + 1;

  Phase phase;
  if (year > 1) {
    phase = Phase.crescimento;
  } else if (week <= 12) {
    phase = Phase.base;
  } else if (week <= 39) {
    phase = Phase.crescimento;
  } else {
    phase = cutChoice == CutChoice.definir ? Phase.definicao : Phase.crescimento;
  }

  final techniqueWeeks = experience == Experience.iniciante ? 4 : 2;
  return PhaseInfo(
    year: year,
    week: week,
    phase: phase,
    isDeload: week % 8 == 0,
    isTechniqueWeek: year == 1 && week <= techniqueWeeks,
  );
}
