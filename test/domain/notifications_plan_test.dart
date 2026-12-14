import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/day_plan.dart';
import 'package:meu_personal/domain/notifications_plan.dart';

import 'profile_test.dart' show sampleProfile;

// 2026-12-14 é segunda-feira.
final monday = DateTime(2026, 12, 14);
final tuesday = DateTime(2026, 12, 15);

List<DayEvent> trainingDay() =>
    buildDay(profile: sampleProfile(), isTrainingDay: true, sessionTitle: 'Pernas + Glúteos');

List<PlannedNotification> plan(DateTime date,
        {DateTime? now, NotificationPrefs prefs = const NotificationPrefs()}) =>
    planNotifications(
      date: date,
      now: now ?? date.subtract(const Duration(days: 1)),
      events: trainingDay(),
      prefs: prefs,
      name: 'Kaio',
      sessionTitle: 'Pernas + Glúteos',
    );

void main() {
  test('treino às 06:00 avisa às 05:45 chamando pelo nome', () {
    final n = plan(tuesday).firstWhere((n) => n.body.contains('Bora, Kaio!'));
    expect(n.at, DateTime(2026, 12, 15, 5, 45));
    expect(n.body, 'Bora, Kaio! Pernas + Glúteos em 15 min.');
  });

  test('dormir avisa 30 min antes; acordar no horário', () {
    final all = plan(tuesday);
    expect(all.any((n) => n.at == DateTime(2026, 12, 15, 20, 45) && n.title.contains('dormir')), isTrue);
    expect(all.any((n) => n.at == DateTime(2026, 12, 15, 5, 15)), isTrue);
  });

  test('refeições desligadas: nenhuma notificação de refeição', () {
    final withMeals = plan(tuesday);
    final without = plan(tuesday, prefs: const NotificationPrefs(refeicoes: false));
    expect(withMeals.where((n) => n.title.contains('Hora de comer')), isNotEmpty);
    expect(without.where((n) => n.title.contains('Hora de comer')), isEmpty);
  });

  test('now às 12:00 descarta tudo que já passou hoje', () {
    final noon = DateTime(2026, 12, 15, 12);
    final all = plan(tuesday, now: noon);
    expect(all, isNotEmpty);
    expect(all.every((n) => n.at.isAfter(noon)), isTrue);
  });

  test('humor às 20:00 e pesagem só na segunda, no horário de acordar', () {
    final mon = plan(monday);
    final tue = plan(tuesday);
    expect(mon.any((n) => n.at == DateTime(2026, 12, 14, 20) && n.title.contains('sente')), isTrue);
    expect(mon.any((n) => n.title.contains('Pesagem') && n.at == DateTime(2026, 12, 14, 5, 15)), isTrue);
    expect(tue.any((n) => n.title.contains('Pesagem')), isFalse);
  });

  test('ids únicos no dia e diferentes entre dias', () {
    final a = plan(monday).map((n) => n.id).toList();
    final b = plan(tuesday).map((n) => n.id).toList();
    expect(a.toSet().length, a.length);
    expect(a.toSet().intersection(b.toSet()), isEmpty);
    expect(a.first ~/ 100, 20261214);
  });

  test('prefs vão e voltam em JSON, tudo ligado por padrão', () {
    const p = NotificationPrefs(humor: false);
    expect(NotificationPrefs.fromJson(p.toJson()).humor, isFalse);
    expect(NotificationPrefs.fromJson(p.toJson()).treino, isTrue);
    expect(NotificationPrefs.fromJson(const {}).dormir, isTrue);
  });

  test('suplementos no mesmo horário viram um só lembrete', () {
    const ev = [
      DayEvent(minute: 450, kind: EventKind.suplemento, title: 'Creatina', subtitle: '5 g'),
      DayEvent(minute: 450, kind: EventKind.suplemento, title: 'Tribulus', subtitle: '1 cápsula'),
      DayEvent(minute: 780, kind: EventKind.suplemento, title: 'Ômega-3', subtitle: '2 cápsulas'),
    ];
    final n = planNotifications(
        date: tuesday, now: monday, events: ev, prefs: const NotificationPrefs(humor: false), name: 'Kaio');
    expect(n, hasLength(2));
    expect(n.first.title, 'Suplementos: Creatina e Tribulus');
    expect(n.first.body, 'Creatina 5 g · Tribulus 1 cápsula');
    expect(n.last.title, 'Suplemento: Ômega-3');
  });

  test('foto do mês: no dia da foto, ao acordar; desligável', () {
    List<PlannedNotification> p({required bool photoDay, NotificationPrefs prefs = const NotificationPrefs()}) => planNotifications(
        date: tuesday, now: monday, events: trainingDay(), prefs: prefs, name: 'Kaio', photoDay: photoDay);
    final n = p(photoDay: true).where((n) => n.title == 'Foto do mês').single;
    expect(n.at, DateTime(2026, 12, 15, 5, 15));
    expect(n.body, contains('Antes e depois'));
    expect(p(photoDay: false).any((n) => n.title == 'Foto do mês'), isFalse);
    expect(p(photoDay: true, prefs: const NotificationPrefs(foto: false)).any((n) => n.title == 'Foto do mês'), isFalse);
    expect(const NotificationPrefs().foto, isTrue);
    expect(NotificationPrefs.fromJson(const NotificationPrefs(foto: false).toJson()).foto, isFalse);
  });
}
