import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/day_plan.dart';
import 'package:meu_personal/domain/supplements.dart';

import 'profile_test.dart' show sampleProfile;

SupplementCatalog catalog() =>
    SupplementCatalog.fromJson(File('assets/dieta/suplementos.json').readAsStringSync());

List<DayEvent> day(bool training) => buildDay(profile: sampleProfile(), isTrainingDay: training, sessionTitle: 'Puxar');

List<DayEvent> events(List<Supplement> mine, bool training) =>
    supplementEvents(mine: mine, day: day(training), isTrainingDay: training);

void main() {
  final c = catalog();
  final kaio = [for (final id in defaultSupplements) c.byId(id)!];

  test('o padrão do Kaio é creatina, whey, pré-treino e tribulus', () {
    expect(kaio.map((s) => s.name), ['Creatina', 'Whey protein', 'Pré-treino', 'Tribulus']);
  });

  test('creatina aparece todo dia, com ou sem treino', () {
    expect(events(kaio, true).where((e) => e.title == 'Creatina'), hasLength(1));
    expect(events(kaio, false).where((e) => e.title == 'Creatina'), hasLength(1));
  });

  test('pré-treino só em dia de treino, 30 min antes da academia', () {
    final pre = events(kaio, true).singleWhere((e) => e.title == 'Pré-treino');
    expect(pre.minute, sampleProfile().gymMinute - 30);
    expect(events(kaio, false).where((e) => e.title == 'Pré-treino'), isEmpty);
  });

  test('pré-treino depois das 14h não entra (cafeína atrapalha o sono)', () {
    final late = buildDay(profile: sampleProfile().copyWith(gymMinute: 15 * 60, workMinute: 9 * 60), isTrainingDay: true, sessionTitle: 'X');
    final ev = supplementEvents(mine: kaio, day: late, isTrainingDay: true);
    expect(ev.where((e) => e.title == 'Pré-treino'), isEmpty);
  });

  test('whey vai junto do café depois do treino', () {
    final d = day(true);
    final cafe = d.firstWhere((e) => e.title == 'Café da manhã + whey');
    final whey = events(kaio, true).singleWhere((e) => e.title == 'Whey protein');
    expect(whey.minute, cafe.minute);
  });

  test('suplemento próprio aparece no horário escolhido', () {
    const mine = Supplement(
        id: 'custom-1', name: 'Colágeno', purpose: 'Eu que quis', dose: '10 g', slot: SupplementSlot.antesDeDormir, custom: true);
    final ev = events([mine], false).single;
    final sleep = day(false).firstWhere((e) => e.kind == EventKind.dormir);
    expect(ev.minute, sleep.minute - 30);
    expect(ev.subtitle, '10 g');
  });

  test('tribulus tem evidência fraca e diz isso', () {
    final t = c.byId('tribulus')!;
    expect(t.evidence, Evidence.fraca);
    expect(t.purpose.toLowerCase(), contains('fraca'));
  });

  test('pré-treino avisa sobre ansiedade e sono', () {
    final p = c.byId('pre_treino')!;
    expect(p.caution, isNotNull);
    expect(p.caution!.toLowerCase(), allOf(contains('ansiedade'), contains('14h')));
  });

  test('sugestões "só se quiser" existem e não são do padrão', () {
    final s = c.suggestions;
    expect(s.map((x) => x.id), containsAll(['omega3', 'vitamina_d', 'magnesio']));
    expect(s.every((x) => x.suggestion && !defaultSupplements.contains(x.id)), isTrue);
  });

  test('todo suplemento explica para que serve e tem dose', () {
    for (final s in c.all) {
      expect(s.purpose.length, greaterThan(40), reason: s.id);
      expect(s.dose, isNotEmpty, reason: s.id);
    }
  });

  test('suplemento próprio vai e volta em JSON', () {
    const mine = Supplement(id: 'custom-9', name: 'ZMA', purpose: '', dose: '1 cápsula', slot: SupplementSlot.jantar, custom: true);
    final back = Supplement.fromJson(jsonDecode(jsonEncode(mine.toJson())) as Map<String, dynamic>);
    expect(back.name, 'ZMA');
    expect(back.slot, SupplementSlot.jantar);
    expect(back.custom, isTrue);
  });

  test('agenda do dia guarda qual suplemento é cada horário', () {
    final rest = scheduleSupplements(mine: kaio, day: day(false), isTrainingDay: false);
    expect(rest.map((x) => x.supplement.id), ['creatina', 'tribulus']);
    expect(rest.first.minute, day(false).firstWhere((e) => e.title == 'Café da manhã').minute);
  });
}
