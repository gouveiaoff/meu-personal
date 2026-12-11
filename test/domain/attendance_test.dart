import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/attendance.dart';

final monday = DateTime(2026, 12, 7);
DateTime day(int i) => monday.add(Duration(days: i));
const sessions = ['A', 'B', 'C', 'D', 'E'];
const weekdays = {1, 2, 3, 4, 5};

List<String?> ids(Map<DateTime, DayStatus> marks) =>
    scheduleWeek(monday: monday, sessionIds: sessions, trainingWeekdays: weekdays, marks: marks)
        .map((d) => d.sessionId)
        .toList();

void main() {
  test('sem marcações: A a E de segunda a sexta, fim de semana livre', () {
    expect(ids({}), ['A', 'B', 'C', 'D', 'E', null, null]);
  });

  test('faltei na segunda: tudo anda um dia e o E vai para sábado', () {
    expect(ids({day(0): DayStatus.faltei}), ['A', 'A', 'B', 'C', 'D', 'E', null]);
  });

  test('o que sobra no domingo é descartado: semana seguinte começa no A', () {
    final marks = {for (var i = 0; i < 7; i++) day(i): DayStatus.faltei};
    final week = scheduleWeek(monday: monday, sessionIds: sessions, trainingWeekdays: weekdays, marks: marks);
    expect(week.last.sessionId, isNotNull); // ainda havia treino pendente no domingo
    final next = scheduleWeek(monday: day(7), sessionIds: sessions, trainingWeekdays: weekdays, marks: marks);
    expect(next.first.sessionId, 'A');
  });

  test('treinar num dia de descanso consome o próximo treino', () {
    final r = ids({day(5): DayStatus.fui});
    expect(r[5], isNull); // A..E já foram nos dias úteis; sábado não tem mais treino
    final early = scheduleWeek(
      monday: monday,
      sessionIds: sessions,
      trainingWeekdays: {1, 3, 5},
      marks: {day(1): DayStatus.fui},
    ).map((d) => d.sessionId).toList();
    expect(early.sublist(0, 3), ['A', 'B', 'C']);
  });

  test('sequência: fui seg–qua, hoje (qui) sem marcação = 3', () {
    final marks = {day(0): DayStatus.fui, day(1): DayStatus.fui, day(2): DayStatus.fui};
    final week = scheduleWeek(monday: monday, sessionIds: sessions, trainingWeekdays: weekdays, marks: marks);
    expect(streak(today: day(3), history: week.sublist(0, 4)), 3);
  });

  test('sequência zera num faltei', () {
    final marks = {day(0): DayStatus.fui, day(1): DayStatus.fui, day(2): DayStatus.faltei};
    final week = scheduleWeek(monday: monday, sessionIds: sessions, trainingWeekdays: weekdays, marks: marks);
    expect(streak(today: day(2), history: week.sublist(0, 3)), 0);
  });

  test('dias de descanso contam na sequência', () {
    final marks = {for (var i = 0; i < 5; i++) day(i): DayStatus.fui};
    final week = scheduleWeek(monday: monday, sessionIds: sessions, trainingWeekdays: weekdays, marks: marks);
    expect(streak(today: day(6), history: week), 7);
  });

  test('frequência do mês sem marcações é 0%', () {
    expect(monthStats({}, 2026, 12).frequencyPercent, 0);
  });

  test('frequência: 8 fui e 1 faltei = 89%', () {
    final marks = {
      for (var i = 1; i <= 8; i++) DateTime(2026, 12, i): DayStatus.fui,
      DateTime(2026, 12, 9): DayStatus.faltei,
      DateTime(2026, 11, 30): DayStatus.faltei, // outro mês não conta
    };
    final s = monthStats(marks, 2026, 12);
    expect([s.fui, s.faltei, s.frequencyPercent], [8, 1, 89]);
  });
}
