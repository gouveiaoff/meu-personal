import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart' show rootBundle;

class MoodEntry {
  final DateTime at;
  final int level;
  final String? note;

  const MoodEntry({required this.at, required this.level, this.note});
}

/// Os 5 níveis da tela Mente, com as respostas aprovadas no mockup.
enum MoodLevel {
  muitoAnsioso(1, 'Muito ansioso',
      'Respira comigo aqui embaixo. 2 minutos já mudam o corpo. Depois, um treino ou uma caminhada ajudam a soltar essa energia.'),
  ansioso(2, 'Ansioso',
      'Tudo bem sentir isso. Faz a respiração e vai treinar: o exercício é um dos melhores calmantes naturais.'),
  ok(3, 'Ok', 'Dia normal também conta. Faz o seu treino e cuida de você.'),
  calmo(4, 'Calmo', 'Boa, Kaio! Repara no que você fez hoje que te deixou assim.'),
  otimo(5, 'Ótimo', 'Que bom! Anota no diário o que deu certo, para lembrar nos dias difíceis.');

  final int value;
  final String label;
  final String reply;
  const MoodLevel(this.value, this.label, this.reply);

  /// Ansioso ou pior: o app oferece a respiração na hora.
  bool get suggestsBreathing => value <= 2;

  static MoodLevel fromValue(int v) => MoodLevel.values.firstWhere((m) => m.value == v);
}

int _dayIndex(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;

final _orders = <int, List<int>>{};

/// Um item por dia: ordem embaralhada fixa, sem repetir antes de passar por todos.
T pickDaily<T>(List<T> items, DateTime day) {
  if (items.isEmpty) throw ArgumentError('lista vazia');
  final order = _orders.putIfAbsent(items.length, () => List<int>.generate(items.length, (i) => i)..shuffle(Random(1188)));
  return items[order[_dayIndex(day) % items.length]];
}

/// Verdadeiro se hoje, ontem e anteontem tiveram cada um ao menos um "muito ansioso".
bool shouldSuggestPsychologist(List<MoodEntry> entries, DateTime today) {
  final t = _dayIndex(today);
  final hardDays = {for (final e in entries) if (e.level == MoodLevel.muitoAnsioso.value) _dayIndex(e.at)};
  return hardDays.containsAll([t, t - 1, t - 2]);
}

/// Desafio do dia (assets/mente/desafios.json).
class Challenge {
  final String tema;
  final String titulo;
  final String texto;
  const Challenge({required this.tema, required this.titulo, required this.texto});

  factory Challenge.fromJson(Map<String, dynamic> j) =>
      Challenge(tema: j['tema'] as String, titulo: j['titulo'] as String, texto: j['texto'] as String);

  String get temaLabel => switch (tema) {
        'ansiedade' => 'Ansiedade',
        'autonomia' => 'Autonomia',
        'paciencia' => 'Paciência',
        'disciplina' => 'Disciplina',
        _ => tema,
      };
}

/// Textos da aba Mente, embutidos no app.
class MindContent {
  final List<String> frases;
  final List<Challenge> desafios;
  const MindContent({required this.frases, required this.desafios});

  static const empty = MindContent(frases: [], desafios: []);

  factory MindContent.fromJson({required String frases, required String desafios}) => MindContent(
        frases: (jsonDecode(frases) as List).cast<String>(),
        desafios: (jsonDecode(desafios) as List).map((e) => Challenge.fromJson(e as Map<String, dynamic>)).toList(),
      );
}

Future<MindContent> loadMindContent() async => MindContent.fromJson(
      frases: await rootBundle.loadString('assets/mente/frases.json'),
      desafios: await rootBundle.loadString('assets/mente/desafios.json'),
    );
