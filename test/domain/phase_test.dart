import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/phase.dart';
import 'package:meu_personal/domain/profile.dart';

PhaseInfo at(int days, {Experience exp = Experience.intermediario, CutChoice cut = CutChoice.undecided}) =>
    phaseFor(
      start: DateTime(2026, 12, 10),
      today: DateTime(2026, 12, 10).add(Duration(days: days)),
      experience: exp,
      cutChoice: cut,
    );

void main() {
  test('primeiro dia: ano 1, semana 1, base, semana de técnica', () {
    final p = at(0);
    expect(p.year, 1);
    expect(p.week, 1);
    expect(p.phase, Phase.base);
    expect(p.isTechniqueWeek, isTrue);
  });

  test('84 dias depois: semana 13, crescimento', () {
    final p = at(84);
    expect(p.week, 13);
    expect(p.phase, Phase.crescimento);
  });

  test('semana 8 é leve (deload), semana 9 não', () {
    expect(at(49).week, 8);
    expect(at(49).isDeload, isTrue);
    expect(at(56).isDeload, isFalse);
  });

  test('364 dias depois começa o ano 2 em crescimento', () {
    final p = at(364);
    expect(p.year, 2);
    expect(p.week, 1);
    expect(p.phase, Phase.crescimento);
    expect(p.isTechniqueWeek, isFalse);
  });

  test('semana 40 depende da escolha de definir', () {
    expect(at(39 * 7, cut: CutChoice.definir).phase, Phase.definicao);
    expect(at(39 * 7, cut: CutChoice.undecided).phase, Phase.crescimento);
    expect(at(39 * 7, cut: CutChoice.crescer).phase, Phase.crescimento);
  });

  test('iniciante tem 4 semanas de técnica, intermediário 2', () {
    expect(at(14, exp: Experience.iniciante).isTechniqueWeek, isTrue);
    expect(at(14, exp: Experience.intermediario).isTechniqueWeek, isFalse);
    expect(at(28, exp: Experience.iniciante).isTechniqueWeek, isFalse);
  });

  test('conta semanas por data, ignorando a hora', () {
    final p = phaseFor(
      start: DateTime(2026, 12, 10, 23, 50),
      today: DateTime(2026, 12, 17, 0, 5),
      experience: Experience.intermediario,
      cutChoice: CutChoice.undecided,
    );
    expect(p.week, 2);
  });

  test('daysBetweenDates ignora horas', () {
    expect(daysBetweenDates(DateTime(2026, 1, 1, 23), DateTime(2026, 1, 2, 1)), 1);
  });
}
