import 'dart:convert';

import 'day_plan.dart';
import 'notifications_plan.dart';

const _byDay = ['MO', 'TU', 'WE', 'TH', 'FR', 'SA', 'SU'];

/// Minutos do aviso de humor (igual às notificações do Android).
const _humorMinute = 20 * 60;

String _two(int v) => v.toString().padLeft(2, '0');

/// Hora local "flutuante" (sem fuso): o iPhone usa o fuso do próprio aparelho.
String _stamp(DateTime d) => '${d.year}${_two(d.month)}${_two(d.day)}T${_two(d.hour)}${_two(d.minute)}00';

String _escape(String s) =>
    s.replaceAll(r'\', r'\\').replaceAll(';', r'\;').replaceAll(',', r'\,').replaceAll('\n', r'\n');

/// Dobra linhas em 75 bytes (RFC 5545), sem partir um caractere no meio.
String _fold(String line) {
  final out = StringBuffer();
  var bytes = 0;
  var limit = 75;
  for (final r in line.runes) {
    final ch = String.fromCharCode(r);
    final n = utf8.encode(ch).length;
    if (bytes + n > limit) {
      out.write('\r\n ');
      bytes = 1;
      limit = 75;
    }
    out.write(ch);
    bytes += n;
  }
  return out.toString();
}

class _Item {
  final int weekday; // 0 = todos os dias
  final DateTime start;
  final int minutes;
  final String title;
  final String description;
  final int alarmBefore;
  final int? monthDay;
  const _Item(this.weekday, this.start, this.minutes, this.title, this.description, this.alarmBefore, [this.monthDay]);
}

/// Lembretes do Meu dia como eventos semanais do Calendário (.ics), com alerta.
/// [week]: eventos de cada dia da semana (1 = segunda). [from]: a partir de quando.
String buildIcs({
  required Map<int, List<DayEvent>> week,
  required DateTime from,
  required NotificationPrefs prefs,
  required String name,
  int? photoDayOfMonth,
}) {
  final first = DateTime(from.year, from.month, from.day);
  DateTime dayOf(int weekday) => DateTime(first.year, first.month, first.day + (weekday - first.weekday + 7) % 7);

  final items = <_Item>[];
  for (final MapEntry(key: weekday, value: events) in week.entries) {
    if (events.isEmpty) continue;
    final date = dayOf(weekday);
    final wake = events.firstWhere((e) => e.kind == EventKind.acordar, orElse: () => events.first).minute;
    // Depois da meia-noite ainda é a noite deste dia.
    DateTime at(int m) => date.add(Duration(minutes: m < wake ? m + 1440 : m));

    final supplements = <int, List<DayEvent>>{};
    for (final e in events) {
      switch (e.kind) {
        case EventKind.acordar:
          if (prefs.acordar) items.add(_Item(weekday, at(e.minute), 15, 'Acordar', e.subtitle, 0));
          if (prefs.pesagem && weekday == DateTime.monday) {
            items.add(_Item(weekday, at(e.minute), 15, 'Pesagem da semana',
                'Suba na balança em jejum, depois do banheiro, e anote no app.', 0));
          }
        case EventKind.treino:
          if (prefs.treino) {
            items.add(_Item(weekday, at(e.minute), 60, 'Treino',
                'Bora, $name! Abra o Meu Personal para ver o treino de hoje.', 15));
          }
        case EventKind.refeicao:
          if (prefs.refeicoes) items.add(_Item(weekday, at(e.minute), 30, e.title, e.subtitle, 0));
        case EventKind.suplemento:
          if (prefs.suplementos) (supplements[e.minute] ??= []).add(e);
        case EventKind.dormir:
          if (prefs.dormir) {
            items.add(_Item(weekday, at(e.minute), 15, 'Dormir', 'Larga o celular, $name. Em 30 min é hora de dormir.', 30));
          }
        case EventKind.preTreino:
        case EventKind.trabalho:
        case EventKind.telas:
          break;
      }
    }
    for (final MapEntry(key: m, value: list) in supplements.entries) {
      final names = list.map((e) => e.title).toList();
      final title = list.length == 1
          ? 'Suplemento: ${names.first}'
          : 'Suplementos: ${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';
      items.add(_Item(weekday, at(m), 15, title, list.map((e) => '${e.title} ${e.subtitle}').join(' · '), 0));
    }
  }
  if (prefs.foto && photoDayOfMonth != null && week[first.weekday]?.isNotEmpty == true) {
    final events = week[first.weekday]!;
    final wake = events.firstWhere((e) => e.kind == EventKind.acordar, orElse: () => events.first).minute;
    var day = DateTime(first.year, first.month, photoDayOfMonth);
    if (day.isBefore(first)) day = DateTime(first.year, first.month + 1, photoDayOfMonth);
    items.add(_Item(0, day.add(Duration(minutes: wake)), 15, 'Foto do mês', photoReminderText, 0, photoDayOfMonth));
  }
  if (prefs.humor) {
    items.add(_Item(0, first.add(const Duration(minutes: _humorMinute)), 15, 'Como você se sente hoje?',
        'Leva 10 segundos: marque seu humor na aba Mente.', 0));
  }

  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Meu Personal//PT-BR',
    'CALSCALE:GREGORIAN',
    'X-WR-CALNAME:Meu Personal',
  ];
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    final rule = it.monthDay != null
        ? 'FREQ=MONTHLY;BYMONTHDAY=${it.monthDay}'
        : it.weekday == 0
            ? 'FREQ=DAILY' : 'FREQ=WEEKLY;BYDAY=${_byDay[it.weekday - 1]}';
    lines.addAll([
      'BEGIN:VEVENT',
      'UID:meupersonal-${it.weekday}-$i@meupersonal.app',
      'DTSTAMP:${_stamp(first)}',
      'DTSTART:${_stamp(it.start)}',
      'DURATION:PT${it.minutes}M',
      'RRULE:$rule',
      'SUMMARY:${_escape(it.title)}',
      if (it.description.isNotEmpty) 'DESCRIPTION:${_escape(it.description)}',
      'BEGIN:VALARM',
      'ACTION:DISPLAY',
      'DESCRIPTION:${_escape(it.title)}',
      'TRIGGER:${it.alarmBefore == 0 ? 'PT0S' : '-PT${it.alarmBefore}M'}',
      'END:VALARM',
      'END:VEVENT',
    ]);
  }
  lines.add('END:VCALENDAR');
  return '${lines.map(_fold).join('\r\n')}\r\n';
}
