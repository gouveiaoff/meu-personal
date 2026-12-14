import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'day_plan.dart';

/// Quando tomar, preso aos eventos do Meu dia.
enum SupplementSlot {
  preTreino('Antes do treino'),
  posTreino('Depois do treino'),
  cafe('No café da manhã'),
  almoco('No almoço'),
  jantar('No jantar'),
  antesDeDormir('Antes de dormir'),
  qualquerHora('Qualquer hora');

  final String label;
  const SupplementSlot(this.label);
}

enum SupplementFrequency {
  todoDia('Todo dia'),
  diaDeTreino('Só em dia de treino');

  final String label;
  const SupplementFrequency(this.label);
}

enum Evidence {
  forte('Evidência forte'),
  moderada('Evidência moderada'),
  fraca('Evidência fraca');

  final String label;
  const Evidence(this.label);
}

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((v) => v.name == name, orElse: () => fallback);

class Supplement {
  final String id;
  final String name;

  /// Para que serve, em português simples e honesto.
  final String purpose;
  final String dose;
  final SupplementSlot slot;
  final SupplementFrequency frequency;
  final Evidence? evidence;
  final String? caution;

  /// Sugestão "só se quiser": fora do padrão do Kaio.
  final bool suggestion;

  /// Criado pelo Kaio no app.
  final bool custom;

  const Supplement({
    required this.id,
    required this.name,
    required this.purpose,
    required this.dose,
    required this.slot,
    this.frequency = SupplementFrequency.todoDia,
    this.evidence,
    this.caution,
    this.suggestion = false,
    this.custom = false,
  });

  factory Supplement.fromJson(Map<String, dynamic> j) => Supplement(
        id: j['id'] as String,
        name: j['nome'] as String,
        purpose: (j['serve'] as String?) ?? '',
        dose: (j['dose'] as String?) ?? '',
        slot: _enum(SupplementSlot.values, j['quando'], SupplementSlot.qualquerHora),
        frequency: _enum(SupplementFrequency.values, j['frequencia'], SupplementFrequency.todoDia),
        evidence: j['evidencia'] == null ? null : _enum(Evidence.values, j['evidencia'], Evidence.fraca),
        caution: j['cuidado'] as String?,
        suggestion: (j['sugestao'] as bool?) ?? false,
        custom: (j['proprio'] as bool?) ?? false,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': name,
        'serve': purpose,
        'dose': dose,
        'quando': slot.name,
        'frequencia': frequency.name,
        if (evidence != null) 'evidencia': evidence!.name,
        if (caution != null) 'cuidado': caution,
        if (suggestion) 'sugestao': true,
        if (custom) 'proprio': true,
      };
}

class SupplementCatalog {
  final List<Supplement> all;
  final Map<String, Supplement> _byId;

  SupplementCatalog._(this.all) : _byId = {for (final s in all) s.id: s};

  factory SupplementCatalog.fromJson(String json) => SupplementCatalog._(
      (jsonDecode(json) as List).map((e) => Supplement.fromJson(e as Map<String, dynamic>)).toList());

  static final empty = SupplementCatalog._(const []);

  Supplement? byId(String id) => _byId[id];

  /// "Só se quiser": bons, mas fora do que o Kaio já tem.
  List<Supplement> get suggestions => [for (final s in all) if (s.suggestion) s];
}

Future<SupplementCatalog> loadSupplements() async =>
    SupplementCatalog.fromJson(await rootBundle.loadString('assets/dieta/suplementos.json'));

/// O que o Kaio já tem em casa.
const defaultSupplements = ['creatina', 'whey', 'pre_treino', 'tribulus'];

/// Dinheiro que não precisa ser gasto (spec §10.8).
const skipNote = 'Não precisa gastar com BCAA, glutamina nem termogênico: com a proteína do cardápio batida, '
    'eles não acrescentam nada para ganhar músculo.';

/// Cafeína depois das 14h atrapalha o sono.
const _caffeineCutoff = 14 * 60;

class ScheduledSupplement {
  final Supplement supplement;
  final int minute;
  const ScheduledSupplement(this.supplement, this.minute);
}

/// Eventos de suplemento do dia, encaixados nos horários do Meu dia.
List<DayEvent> supplementEvents({required List<Supplement> mine, required List<DayEvent> day, required bool isTrainingDay}) => [
      for (final x in scheduleSupplements(mine: mine, day: day, isTrainingDay: isTrainingDay))
        DayEvent(minute: x.minute, kind: EventKind.suplemento, title: x.supplement.name, subtitle: x.supplement.dose),
    ];

/// Quais suplementos entram hoje e em que horário, em ordem a partir do acordar.
List<ScheduledSupplement> scheduleSupplements(
    {required List<Supplement> mine, required List<DayEvent> day, required bool isTrainingDay}) {
  DayEvent? find(bool Function(DayEvent) test) {
    for (final e in day) {
      if (test(e)) return e;
    }
    return null;
  }

  final wake = find((e) => e.kind == EventKind.acordar)?.minute ?? 0;
  final breakfast = find((e) => e.kind == EventKind.refeicao && e.title.startsWith('Café'))?.minute ?? wake + 30;
  final gym = find((e) => e.kind == EventKind.treino)?.minute;
  final lunch = find((e) => e.kind == EventKind.refeicao && e.title == 'Almoço')?.minute ?? breakfast;
  final dinner = find((e) => e.kind == EventKind.refeicao && e.title == 'Jantar')?.minute ?? breakfast;
  final sleep = find((e) => e.kind == EventKind.dormir)?.minute;

  final out = <ScheduledSupplement>[];
  for (final s in mine) {
    if (s.frequency == SupplementFrequency.diaDeTreino && !isTrainingDay) continue;
    final minute = switch (s.slot) {
      SupplementSlot.preTreino => gym != null && isTrainingDay ? gym - 30 : breakfast,
      SupplementSlot.posTreino || SupplementSlot.cafe || SupplementSlot.qualquerHora => breakfast,
      SupplementSlot.almoco => lunch,
      SupplementSlot.jantar => dinner,
      SupplementSlot.antesDeDormir => sleep == null ? dinner : sleep - 30,
    };
    final m = (minute + 1440) % 1440;
    if (s.id == 'pre_treino' && m >= _caffeineCutoff) continue;
    out.add(ScheduledSupplement(s, m));
  }
  int rel(ScheduledSupplement x) => (x.minute - wake + 1440) % 1440;
  final indexed = out.indexed.toList()
    ..sort((a, b) {
      final c = rel(a.$2).compareTo(rel(b.$2));
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
  return [for (final (_, x) in indexed) x];
}
