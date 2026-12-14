import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/calendar_export.dart';
import 'package:meu_personal/domain/day_plan.dart';
import 'package:meu_personal/domain/notifications_plan.dart';

import 'profile_test.dart' show sampleProfile;

/// Semana do perfil de exemplo: treino de segunda a sexta às 06:00.
Map<int, List<DayEvent>> week() {
  final p = sampleProfile();
  return {
    for (var d = 1; d <= 7; d++)
      d: [
        ...buildDay(profile: p, isTrainingDay: d <= 5, sessionTitle: 'Puxar'),
        if (d == 1) const DayEvent(minute: 450, kind: EventKind.suplemento, title: 'Creatina', subtitle: '5 g'),
        if (d == 1) const DayEvent(minute: 450, kind: EventKind.suplemento, title: 'Tribulus', subtitle: '1 cápsula'),
      ],
  };
}

/// Quarta, 16/12/2026.
final from = DateTime(2026, 12, 16);

String ics({NotificationPrefs prefs = const NotificationPrefs()}) =>
    buildIcs(week: week(), from: from, prefs: prefs, name: 'Kaio');

List<String> events(String s) => s.split('BEGIN:VEVENT').skip(1).toList();

String unfold(String s) => s.replaceAll('\r\n ', '');

void main() {
  test('é um calendário válido com quebra de linha CRLF', () {
    final s = ics();
    expect(s, startsWith('BEGIN:VCALENDAR\r\n'));
    expect(s.trimRight(), endsWith('END:VCALENDAR'));
    expect(s.replaceAll('\r\n', '').contains('\n'), isFalse);
  });

  test('treino de segunda: toda semana às 06:00, alerta 15 min antes', () {
    final t = events(unfold(ics())).firstWhere((e) => e.contains('SUMMARY:Treino') && e.contains('BYDAY=MO'));
    expect(t, contains('RRULE:FREQ=WEEKLY;BYDAY=MO'));
    expect(t, contains('DTSTART:20261221T060000'));
    expect(t, contains('TRIGGER:-PT15M'));
  });

  test('domingo é descanso: nenhum treino', () {
    final sunday = events(unfold(ics())).where((e) => e.contains('BYDAY=SU'));
    expect(sunday, isNotEmpty);
    expect(sunday.where((e) => e.contains('SUMMARY:Treino')), isEmpty);
  });

  test('dormir avisa 30 min antes', () {
    final d = events(unfold(ics())).firstWhere((e) => e.contains('SUMMARY:Dormir'));
    expect(d, contains('TRIGGER:-PT30M'));
  });

  test('refeição traz o que comer e suplementos do mesmo horário vão juntos', () {
    final s = unfold(ics());
    expect(s, contains('SUMMARY:Almoço'));
    expect(s, contains(r'SUMMARY:Suplementos: Creatina e Tribulus'));
    expect(s, contains(r'DESCRIPTION:Creatina 5 g · Tribulus 1 cápsula'));
  });

  test('humor todo dia às 20:00 e pesagem na segunda', () {
    final s = events(unfold(ics()));
    expect(s.where((e) => e.contains('SUMMARY:Como você se sente hoje?') && e.contains('FREQ=DAILY')), hasLength(1));
    expect(s.where((e) => e.contains('SUMMARY:Pesagem da semana') && e.contains('BYDAY=MO')), hasLength(1));
  });

  test('o que está desligado não vai para o calendário', () {
    final s = unfold(ics(prefs: const NotificationPrefs(refeicoes: false, humor: false)));
    expect(s, isNot(contains('SUMMARY:Almoço')));
    expect(s, isNot(contains('Como você se sente')));
    expect(s, contains('SUMMARY:Treino'));
  });

  test('vírgula e ponto e vírgula escapados; linhas com no máximo 75 bytes', () {
    final w = week();
    w[3] = [
      ...w[3]!,
      const DayEvent(minute: 900, kind: EventKind.refeicao, title: 'Lanche', subtitle: 'Arroz 400 g, Tomate 100 g; ovo'),
    ];
    final s = buildIcs(week: w, from: from, prefs: const NotificationPrefs(), name: 'Kaio');
    expect(unfold(s), contains(r'DESCRIPTION:Arroz 400 g\, Tomate 100 g\; ovo'));
    for (final line in s.split('\r\n')) {
      expect(utf8.encode(line).length, lessThanOrEqualTo(75), reason: line);
    }
  });

  test('cada evento tem um UID único', () {
    final uids = RegExp(r'UID:(\S+)').allMatches(unfold(ics())).map((m) => m.group(1)).toList();
    expect(uids.toSet().length, uids.length);
  });

  test('foto do mês: todo mês no dia do início, na hora de acordar', () {
    final s = unfold(buildIcs(week: week(), from: from, prefs: const NotificationPrefs(), name: 'Kaio', photoDayOfMonth: 14));
    final e = events(s).where((e) => e.contains('SUMMARY:Foto do mês')).single;
    expect(e, contains('RRULE:FREQ=MONTHLY;BYMONTHDAY=14'));
    expect(e, contains('DTSTART:20270114T051500'));
    final off = buildIcs(week: week(), from: from, prefs: const NotificationPrefs(foto: false), name: 'Kaio', photoDayOfMonth: 14);
    expect(off, isNot(contains('Foto do mês')));
  });
}
