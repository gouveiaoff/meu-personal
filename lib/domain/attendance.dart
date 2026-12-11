import 'phase.dart';

enum DayStatus { fui, faltei }

class ScheduledDay {
  final DateTime date;
  final String? sessionId;
  final DayStatus? status;

  const ScheduledDay({required this.date, required this.sessionId, required this.status});
}

/// Monta a semana (segunda a domingo) com a fila de treinos (spec §10.5).
///
/// Os treinos são consumidos em ordem. "Faltei" mantém o treino na fila e ele
/// passa para o próximo dia; um dia livre entra na agenda quando sobram mais
/// treinos do que dias de treino restantes. O que sobrar no domingo é descartado.
List<ScheduledDay> scheduleWeek({
  required DateTime monday,
  required List<String> sessionIds,
  required Set<int> trainingWeekdays,
  required Map<DateTime, DayStatus> marks,
}) {
  final queue = [...sessionIds];
  final result = <ScheduledDay>[];
  final start = dateOnly(monday);
  for (var i = 0; i < 7; i++) {
    final date = DateTime(start.year, start.month, start.day + i);
    final weekday = i + 1;
    final mark = marks[date];
    final remainingTrainingAfter = trainingWeekdays.where((w) => w > weekday).length;
    final scheduled =
        trainingWeekdays.contains(weekday) || queue.length > remainingTrainingAfter || mark == DayStatus.fui;
    String? session;
    if (scheduled && queue.isNotEmpty) {
      session = queue.first;
      if (mark != DayStatus.faltei) queue.removeAt(0);
    }
    result.add(ScheduledDay(date: date, sessionId: session, status: mark));
  }
  return result;
}

/// Dias seguidos sem falhar, contando dias de descanso.
/// Começa em hoje se já marcado ou se hoje é descanso; senão em ontem.
int streak({required DateTime today, required List<ScheduledDay> history}) {
  final byDate = {for (final d in history) dateOnly(d.date): d};
  var cursor = dateOnly(today);
  final todayEntry = byDate[cursor];
  final todayPending = todayEntry == null || (todayEntry.status == null && todayEntry.sessionId != null);
  if (todayPending) cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  var count = 0;
  while (true) {
    final d = byDate[cursor];
    if (d == null) break;
    if (d.status == DayStatus.faltei) break;
    if (d.sessionId != null && d.status != DayStatus.fui) break;
    count++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return count;
}

class MonthStats {
  final int fui;
  final int faltei;
  final int frequencyPercent;

  const MonthStats({required this.fui, required this.faltei, required this.frequencyPercent});
}

MonthStats monthStats(Map<DateTime, DayStatus> marks, int year, int month) {
  var fui = 0, faltei = 0;
  marks.forEach((d, s) {
    if (d.year != year || d.month != month) return;
    if (s == DayStatus.fui) fui++;
    if (s == DayStatus.faltei) faltei++;
  });
  final total = fui + faltei;
  return MonthStats(fui: fui, faltei: faltei, frequencyPercent: total == 0 ? 0 : (100 * fui / total).round());
}
