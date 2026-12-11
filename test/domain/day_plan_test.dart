import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/day_plan.dart';

import 'profile_test.dart' show sampleProfile;

String at(List<DayEvent> ev, EventKind k) => formatMinute(ev.firstWhere((e) => e.kind == k).minute);

void main() {
  test('academia 06:00, trabalho 09:00: acorda 05:15, dorme 21:15', () {
    final ev = buildDay(profile: sampleProfile(), isTrainingDay: true, sessionTitle: 'Pernas + Glúteos');
    expect(at(ev, EventKind.acordar), '05:15');
    expect(at(ev, EventKind.preTreino), '05:30');
    expect(at(ev, EventKind.treino), '06:00');
    expect(at(ev, EventKind.dormir), '21:15');
    expect(at(ev, EventKind.telas), '20:45');
    expect(ev.first.kind, EventKind.acordar);
    expect(ev.last.kind, EventKind.dormir);
  });

  test('café da manhã com whey 15 min depois do treino', () {
    final ev = buildDay(profile: sampleProfile(), isTrainingDay: true, sessionTitle: 'X');
    final cafe = ev.firstWhere((e) => e.kind == EventKind.refeicao);
    expect(formatMinute(cafe.minute), '07:15');
    expect(cafe.title, contains('Café da manhã'));
  });

  test('número de refeições segue o perfil e o jantar é 1h+ antes de dormir', () {
    final ev = buildDay(profile: sampleProfile(), isTrainingDay: true, sessionTitle: 'X');
    final meals = ev.where((e) => e.kind == EventKind.refeicao).toList();
    expect(meals.length, 5);
    expect(meals.last.title, 'Jantar');
    expect(meals.last.minute, lessThanOrEqualTo(21 * 60 + 15 - 60));
  });

  test('academia 05:00: acorda 04:15 e dorme 20:15', () {
    final ev = buildDay(profile: sampleProfile().copyWith(gymMinute: 300), isTrainingDay: true, sessionTitle: 'X');
    expect(at(ev, EventKind.acordar), '04:15');
    expect(at(ev, EventKind.dormir), '20:15');
    expect(ev.first.kind, EventKind.acordar);
  });

  test('dia de descanso: sem treino, café 30 min depois de acordar', () {
    final ev = buildDay(profile: sampleProfile(), isTrainingDay: false);
    expect(ev.any((e) => e.kind == EventKind.treino || e.kind == EventKind.preTreino), isFalse);
    expect(formatMinute(ev.firstWhere((e) => e.kind == EventKind.refeicao).minute), '05:45');
  });

  test('eventos em ordem a partir do acordar', () {
    final ev = buildDay(profile: sampleProfile(), isTrainingDay: true, sessionTitle: 'X');
    int rel(int m) => (m - ev.first.minute + 1440) % 1440;
    for (var i = 1; i < ev.length; i++) {
      expect(rel(ev[i].minute), greaterThanOrEqualTo(rel(ev[i - 1].minute)));
    }
  });

  test('academia que não termina antes do trabalho é recusada', () {
    expect(validateSchedule(gymMinute: 7 * 60 + 30, sessionMinutes: 90, workMinute: 9 * 60), isNotNull);
    expect(validateSchedule(gymMinute: 6 * 60, sessionMinutes: 60, workMinute: 9 * 60), isNull);
  });

  test('formatMinute usa módulo de 24h', () {
    expect(formatMinute(-60), '23:00');
    expect(formatMinute(1440 + 5), '00:05');
  });
}
