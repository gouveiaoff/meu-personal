import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:meu_personal/domain/progress_photos.dart';

void main() {
  test('poses têm nome em português', () {
    expect(Pose.values.map((p) => p.label), ['Frente', 'Lado', 'Costas']);
  });

  test('dia da foto do mês segue o início do plano, no máximo dia 28', () {
    expect(photoDayOfMonth(DateTime(2026, 12, 14)), 14);
    expect(photoDayOfMonth(DateTime(2026, 12, 31)), 28);
    expect(isPhotoDay(DateTime(2027, 2, 14, 9), DateTime(2026, 12, 14)), isTrue);
    expect(isPhotoDay(DateTime(2027, 2, 13), DateTime(2026, 12, 14)), isFalse);
  });

  test('comparação: kg da pesagem mais perto de cada foto, semanas e % de treinos feitos', () {
    final s = compareStats(
      before: DateTime(2026, 12, 14),
      after: DateTime(2027, 6, 14),
      weighIns: [
        (DateTime(2026, 12, 14), 72.4),
        (DateTime(2027, 3, 1), 75.0),
        (DateTime(2027, 6, 12), 78.1),
      ],
      marks: {
        DateTime(2026, 12, 15): DayStatus.fui,
        DateTime(2027, 1, 5): DayStatus.fui,
        DateTime(2027, 2, 5): DayStatus.fui,
        DateTime(2027, 3, 5): DayStatus.faltei,
        DateTime(2027, 7, 1): DayStatus.faltei, // depois da foto: não conta
      },
    );
    expect(s.kgBefore, 72.4);
    expect(s.kgAfter, 78.1);
    expect(s.kgDiff, closeTo(5.7, 1e-9));
    expect(s.weeks, 26);
    expect(s.trainedPercent, 75);
  });

  test('sem pesagem perto (mais de 10 dias) ou sem presença: fica vazio', () {
    final s = compareStats(
      before: DateTime(2026, 12, 14),
      after: DateTime(2027, 1, 14),
      weighIns: [(DateTime(2026, 11, 1), 70.0)],
      marks: const {},
    );
    expect(s.kgDiff, isNull);
    expect(s.trainedPercent, isNull);
    expect(s.weeks, 4);
  });

  test('par padrão: a primeira e a última foto da pose', () {
    final photos = [
      PhotoMeta(id: 1, date: DateTime(2026, 12, 14), pose: Pose.frente),
      PhotoMeta(id: 2, date: DateTime(2026, 12, 14), pose: Pose.lado),
      PhotoMeta(id: 3, date: DateTime(2027, 1, 14), pose: Pose.frente),
      PhotoMeta(id: 4, date: DateTime(2027, 2, 14), pose: Pose.frente),
    ];
    final (a, b) = defaultPair(photos, Pose.frente)!;
    expect((a.id, b.id), (1, 4));
    expect(defaultPair(photos, Pose.lado), isNull);
    expect(defaultPair(photos, Pose.costas), isNull);
  });

  test('uma foto por mês na linha do tempo: a mais recente do mês', () {
    final photos = [
      PhotoMeta(id: 1, date: DateTime(2026, 12, 1), pose: Pose.frente),
      PhotoMeta(id: 2, date: DateTime(2026, 12, 20), pose: Pose.frente),
      PhotoMeta(id: 3, date: DateTime(2027, 1, 14), pose: Pose.frente),
      PhotoMeta(id: 4, date: DateTime(2027, 1, 14), pose: Pose.costas),
    ];
    expect([for (final p in monthlyTimeline(photos, Pose.frente)) p.id], [2, 3]);
  });
}
