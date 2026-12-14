import 'attendance.dart';
import 'phase.dart';

/// Pose da foto de evolução.
enum Pose {
  frente('Frente'),
  lado('Lado'),
  costas('Costas');

  final String label;
  const Pose(this.label);
}

/// Foto salva (sem os bytes, que ficam no banco até a tela pedir).
class PhotoMeta {
  final int id;
  final DateTime date;
  final Pose pose;
  const PhotoMeta({required this.id, required this.date, required this.pose});
}

/// Dia do mês da foto: o mesmo do início do plano (no máximo 28, existe em todo mês).
int photoDayOfMonth(DateTime start) => start.day > 28 ? 28 : start.day;

bool isPhotoDay(DateTime day, DateTime start) => day.day == photoDayOfMonth(start);

class CompareStats {
  final double? kgBefore, kgAfter;
  final int weeks;
  final int? trainedPercent;
  const CompareStats({this.kgBefore, this.kgAfter, required this.weeks, this.trainedPercent});

  double? get kgDiff => kgBefore == null || kgAfter == null ? null : kgAfter! - kgBefore!;
}

const _nearDays = 10;

double? _kgNear(DateTime day, List<(DateTime, double)> weighIns) {
  (int, double)? best;
  for (final (d, kg) in weighIns) {
    final dist = dateOnly(d).difference(day).inDays.abs();
    if (dist <= _nearDays && (best == null || dist < best.$1)) best = (dist, kg);
  }
  return best?.$2;
}

/// Números do "antes e depois": peso de cada foto, semanas entre elas e treinos feitos no período.
CompareStats compareStats({
  required DateTime before,
  required DateTime after,
  required List<(DateTime, double)> weighIns,
  required Map<DateTime, DayStatus> marks,
}) {
  final a = dateOnly(before), b = dateOnly(after);
  var fui = 0, faltei = 0;
  marks.forEach((d, s) {
    final day = dateOnly(d);
    if (day.isBefore(a) || day.isAfter(b)) return;
    if (s == DayStatus.fui) fui++;
    if (s == DayStatus.faltei) faltei++;
  });
  return CompareStats(
    kgBefore: _kgNear(a, weighIns),
    kgAfter: _kgNear(b, weighIns),
    weeks: (b.difference(a).inDays / 7).round(),
    trainedPercent: fui + faltei == 0 ? null : (100 * fui / (fui + faltei)).round(),
  );
}

List<PhotoMeta> _ofPose(List<PhotoMeta> photos, Pose pose) =>
    [for (final p in photos) if (p.pose == pose) p]..sort((x, y) => x.date.compareTo(y.date));

/// Primeira e última foto da pose; null com menos de duas.
(PhotoMeta, PhotoMeta)? defaultPair(List<PhotoMeta> photos, Pose pose) {
  final list = _ofPose(photos, pose);
  return list.length < 2 ? null : (list.first, list.last);
}

/// Uma foto por mês (a mais recente do mês), em ordem.
List<PhotoMeta> monthlyTimeline(List<PhotoMeta> photos, Pose pose) {
  final byMonth = <int, PhotoMeta>{};
  for (final p in _ofPose(photos, pose)) {
    byMonth[p.date.year * 12 + p.date.month] = p;
  }
  return byMonth.values.toList();
}
