import 'profile.dart';

enum EventKind { acordar, preTreino, treino, refeicao, suplemento, trabalho, telas, dormir }

class DayEvent {
  final int minute;
  final EventKind kind;
  final String title;
  final String subtitle;

  const DayEvent({required this.minute, required this.kind, required this.title, required this.subtitle});
}

String formatMinute(int minute) {
  final m = ((minute % 1440) + 1440) % 1440;
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

int wakeMinute(Profile p) => (p.gymMinute - 45 + 1440) % 1440;
int sleepMinute(Profile p) => (wakeMinute(p) - 480 + 1440) % 1440;

/// A academia precisa terminar 15 min antes do trabalho.
String? validateSchedule({required int gymMinute, required int sessionMinutes, required int workMinute}) {
  final end = gymMinute + sessionMinutes + 15;
  if (end > workMinute) {
    return 'Com treino de $sessionMinutes min às ${formatMinute(gymMinute)}, você não chega ao trabalho às '
        '${formatMinute(workMinute)}. Escolha um horário mais cedo ou um treino mais curto.';
  }
  return null;
}

int _round15(num m) => ((m / 15).round() * 15);

/// Linha do tempo do dia (spec §10.9), em ordem a partir do acordar.
List<DayEvent> buildDay({required Profile profile, required bool isTrainingDay, String? sessionTitle}) {
  final wake = wakeMinute(profile);
  final sleep = sleepMinute(profile);
  final sleepAbs = sleep < wake ? sleep + 1440 : sleep;
  final events = <DayEvent>[
    DayEvent(minute: wake, kind: EventKind.acordar, title: 'Acordar', subtitle: 'Copo de água + luz do dia'),
  ];

  int breakfast;
  if (isTrainingDay) {
    events.add(DayEvent(
        minute: wake + 15, kind: EventKind.preTreino, title: 'Lanche pré-treino', subtitle: 'Banana + pasta de amendoim'));
    events.add(DayEvent(
        minute: profile.gymMinute,
        kind: EventKind.treino,
        title: sessionTitle == null ? 'Treino' : 'Treino · $sessionTitle',
        subtitle: '${profile.sessionMinutes} min na academia'));
    breakfast = profile.gymMinute + profile.sessionMinutes + 15;
    events.add(DayEvent(minute: breakfast, kind: EventKind.refeicao, title: 'Café da manhã + whey', subtitle: 'Logo depois do treino'));
  } else {
    breakfast = wake + 30;
    events.add(DayEvent(minute: breakfast, kind: EventKind.refeicao, title: 'Café da manhã', subtitle: 'Sem pressa, dia de descanso'));
  }
  events.add(DayEvent(minute: breakfast + 5, kind: EventKind.suplemento, title: 'Creatina', subtitle: '5 g com água'));
  events.add(DayEvent(
      minute: profile.workMinute, kind: EventKind.trabalho, title: 'Trabalho', subtitle: 'Começa às ${formatMinute(profile.workMinute)}'));

  final others = profile.mealsPerDay - 1;
  final first = profile.workMinute + 90;
  final last = sleepAbs - 75;
  final mealTimes = <int>[
    for (var i = 0; i < others; i++) _round15(others == 1 ? last : first + (last - first) * i / (others - 1)),
  ];
  // O almoço é a refeição mais perto de 12:30.
  var lunch = -1;
  if (others >= 2) {
    var best = 1 << 30;
    for (var i = 0; i < others - 1; i++) {
      final d = (mealTimes[i] - 750).abs();
      if (d < best) {
        best = d;
        lunch = i;
      }
    }
  }
  for (var i = 0; i < others; i++) {
    final title = i == others - 1 ? 'Jantar' : (i == lunch ? 'Almoço' : (i < lunch ? 'Lanche da manhã' : 'Lanche da tarde'));
    events.add(DayEvent(minute: mealTimes[i] % 1440, kind: EventKind.refeicao, title: title, subtitle: 'Proteína + carboidrato + salada'));
  }

  events.add(DayEvent(minute: (sleep - 30 + 1440) % 1440, kind: EventKind.telas, title: 'Desligar telas', subtitle: 'Luz baixa, preparar para dormir'));
  events.add(DayEvent(minute: sleep, kind: EventKind.dormir, title: 'Dormir', subtitle: '8 horas até ${formatMinute(wake)}'));

  int rel(DayEvent e) => (e.minute - wake + 1440) % 1440;
  events.sort((a, b) => rel(a).compareTo(rel(b)));
  return events;
}
