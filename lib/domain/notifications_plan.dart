import 'day_plan.dart';

/// Quais lembretes o Kaio quer receber. Tudo ligado por padrão.
class NotificationPrefs {
  final bool acordar, treino, refeicoes, suplementos, dormir, humor, pesagem, foto;

  const NotificationPrefs({
    this.acordar = true,
    this.treino = true,
    this.refeicoes = true,
    this.suplementos = true,
    this.dormir = true,
    this.humor = true,
    this.pesagem = true,
    this.foto = true,
  });

  NotificationPrefs copyWith({
    bool? acordar,
    bool? treino,
    bool? refeicoes,
    bool? suplementos,
    bool? dormir,
    bool? humor,
    bool? pesagem,
    bool? foto,
  }) =>
      NotificationPrefs(
        acordar: acordar ?? this.acordar,
        treino: treino ?? this.treino,
        refeicoes: refeicoes ?? this.refeicoes,
        suplementos: suplementos ?? this.suplementos,
        dormir: dormir ?? this.dormir,
        humor: humor ?? this.humor,
        pesagem: pesagem ?? this.pesagem,
        foto: foto ?? this.foto,
      );

  Map<String, dynamic> toJson() => {
        'acordar': acordar,
        'treino': treino,
        'refeicoes': refeicoes,
        'suplementos': suplementos,
        'dormir': dormir,
        'humor': humor,
        'pesagem': pesagem,
        'foto': foto,
      };

  factory NotificationPrefs.fromJson(Map<String, dynamic> j) => NotificationPrefs(
        acordar: j['acordar'] as bool? ?? true,
        treino: j['treino'] as bool? ?? true,
        refeicoes: j['refeicoes'] as bool? ?? true,
        suplementos: j['suplementos'] as bool? ?? true,
        dormir: j['dormir'] as bool? ?? true,
        humor: j['humor'] as bool? ?? true,
        pesagem: j['pesagem'] as bool? ?? true,
        foto: j['foto'] as bool? ?? true,
      );
}

class PlannedNotification {
  final int id;
  final DateTime at;
  final String title;
  final String body;

  const PlannedNotification({required this.id, required this.at, required this.title, required this.body});
}

const _humorMinute = 20 * 60;

const photoReminderText = 'Tire as fotos de frente, lado e costas em Progresso → Antes e depois.';

List<PlannedNotification> planNotifications({
  required DateTime date,
  required DateTime now,
  required List<DayEvent> events,
  required NotificationPrefs prefs,
  required String name,
  String? sessionTitle,
  bool photoDay = false,
}) {
  final day = DateTime(date.year, date.month, date.day);
  final wake = events.isEmpty ? 0 : events.first.minute % 1440;
  // Minutos do dia relativos ao acordar: o que fica "antes" do acordar
  // (ex.: dormir depois da meia-noite) cai no dia seguinte.
  int abs(int m) {
    final mm = ((m % 1440) + 1440) % 1440;
    return mm < wake ? mm + 1440 : mm;
  }

  DateTime at(int absMinute) => day.add(Duration(minutes: absMinute));

  final raw = <(DateTime, String, String)>[];
  final supplements = <int, List<DayEvent>>{};
  for (final e in events) {
    final m = abs(e.minute);
    switch (e.kind) {
      case EventKind.acordar:
        if (prefs.acordar) raw.add((at(m), 'Bom dia, $name!', 'Hora de acordar. Água e bora começar o dia.'));
        if (prefs.pesagem && day.weekday == DateTime.monday) {
          raw.add((at(m), 'Pesagem da semana', 'Suba na balança em jejum, depois do banheiro, e anote no app.'));
        }
        if (prefs.foto && photoDay) raw.add((at(m), 'Foto do mês', photoReminderText));
      case EventKind.treino:
        if (prefs.treino) {
          final t = sessionTitle ?? 'Treino';
          raw.add((at(m - 15), 'Treino em 15 min', 'Bora, $name! $t em 15 min.'));
        }
      case EventKind.refeicao:
        if (prefs.refeicoes) raw.add((at(m), 'Hora de comer: ${e.title}', e.subtitle));
      case EventKind.suplemento:
        if (prefs.suplementos) (supplements[m] ??= []).add(e);
      case EventKind.dormir:
        if (prefs.dormir) {
          raw.add((at(m - 30), 'Hora de ir dormir', 'Larga o celular, $name. Em 30 min é hora de dormir.'));
        }
      case EventKind.preTreino:
      case EventKind.trabalho:
      case EventKind.telas:
        break;
    }
  }
  // Vários suplementos no mesmo horário: um lembrete só.
  for (final MapEntry(key: m, value: list) in supplements.entries) {
    if (list.length == 1) {
      raw.add((at(m), 'Suplemento: ${list.first.title}', list.first.subtitle));
    } else {
      final names = list.map((e) => e.title).toList();
      final title = '${names.sublist(0, names.length - 1).join(', ')} e ${names.last}';
      raw.add((at(m), 'Suplementos: $title', list.map((e) => '${e.title} ${e.subtitle}').join(' · ')));
    }
  }
  if (prefs.humor) {
    raw.add((at(abs(_humorMinute)), 'Como você se sente hoje?', 'Leva 10 segundos: marque seu humor na aba Mente.'));
  }

  raw.sort((a, b) => a.$1.compareTo(b.$1));
  final base = (day.year * 10000 + day.month * 100 + day.day) * 100;
  final out = <PlannedNotification>[];
  for (var i = 0; i < raw.length && i < 100; i++) {
    final (whenAt, title, body) = raw[i];
    if (!whenAt.isAfter(now)) continue;
    out.add(PlannedNotification(id: base + i, at: whenAt, title: title, body: body));
  }
  return out;
}
