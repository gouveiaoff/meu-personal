import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/mood.dart';

void main() {
  final frases = (jsonDecode(File('assets/mente/frases.json').readAsStringSync()) as List).cast<String>();
  final desafios = (jsonDecode(File('assets/mente/desafios.json').readAsStringSync()) as List)
      .cast<Map<String, dynamic>>();

  test('níveis de humor têm rótulo e resposta aprovados', () {
    expect(MoodLevel.values.map((m) => m.value), [1, 2, 3, 4, 5]);
    expect(MoodLevel.muitoAnsioso.label, 'Muito ansioso');
    expect(MoodLevel.otimo.label, 'Ótimo');
    expect(MoodLevel.ansioso.reply, contains('calmantes naturais'));
    expect(MoodLevel.fromValue(4), MoodLevel.calmo);
  });

  test('pickDaily: 90 dias seguidos dão 90 frases distintas', () {
    final start = DateTime(2026, 12, 11);
    final seen = {for (var i = 0; i < 90; i++) pickDaily(frases, start.add(Duration(days: i)))};
    expect(seen.length, 90);
  });

  test('pickDaily: o mesmo dia devolve o mesmo item, a qualquer hora', () {
    expect(pickDaily(frases, DateTime(2027, 3, 2, 6)), pickDaily(frases, DateTime(2027, 3, 2, 23, 59)));
  });

  test('pickDaily: dias vizinhos mudam o item', () {
    expect(pickDaily(frases, DateTime(2027, 3, 2)), isNot(pickDaily(frases, DateTime(2027, 3, 3))));
  });

  group('sugerir psicólogo', () {
    final today = DateTime(2026, 12, 11, 21);
    MoodEntry e(int daysAgo, int level) =>
        MoodEntry(at: DateTime(2026, 12, 11 - daysAgo, 9), level: level);

    test('nível 1 hoje, ontem e anteontem → sugere', () {
      expect(shouldSuggestPsychologist([e(0, 1), e(1, 1), e(2, 1)], today), isTrue);
    });

    test('um dos dias só com nível 3 → não sugere', () {
      expect(shouldSuggestPsychologist([e(0, 1), e(1, 3), e(2, 1)], today), isFalse);
    });

    test('dia com nível 3 e nível 1 conta como dia difícil', () {
      expect(shouldSuggestPsychologist([e(0, 3), e(0, 1), e(1, 1), e(2, 1)], today), isTrue);
    });

    test('sem registros → não sugere', () {
      expect(shouldSuggestPsychologist([], today), isFalse);
    });
  });

  test('frases: 90, sem vazias nem repetidas', () {
    expect(frases.length, 90);
    expect(frases.every((f) => f.trim().isNotEmpty), isTrue);
    expect(frases.toSet().length, 90);
  });

  test('desafios: 60, 4 temas com 10+ cada, nada vazio', () {
    expect(desafios.length, 60);
    for (final tema in ['ansiedade', 'autonomia', 'paciencia', 'disciplina']) {
      expect(desafios.where((d) => d['tema'] == tema).length, greaterThanOrEqualTo(10), reason: tema);
    }
    expect(desafios.map((d) => d['tema']).toSet(), {'ansiedade', 'autonomia', 'paciencia', 'disciplina'});
    for (final d in desafios) {
      expect((d['titulo'] as String).trim(), isNotEmpty);
      expect((d['texto'] as String).trim(), isNotEmpty);
    }
  });
}
