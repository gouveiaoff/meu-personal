import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:meu_personal/domain/progress_photos.dart';

import 'app_state_backup_test.dart' show fresh;
import 'domain/profile_test.dart' show sampleProfile;

void main() {
  final jpg = Uint8List.fromList([0xFF, 0xD8, 7, 0xFF, 0xD9]);

  test('tirar foto: aparece na lista com a data de hoje; bytes vêm do banco', () async {
    final s = await fresh();
    await s.saveProfile(sampleProfile());
    var notified = 0;
    s.addListener(() => notified++);
    await s.addPhoto(Pose.lado, jpg);
    expect(notified, greaterThan(0));
    expect(s.photos.single.pose, Pose.lado);
    expect(s.photos.single.date, DateTime(2026, 12, 14));
    expect(await s.photoBytes(s.photos.single.id), jpg);
    await s.deletePhoto(s.photos.single.id);
    expect(s.photos, isEmpty);
  });

  test('números da comparação usam pesagens e presença do banco', () async {
    final s = await fresh();
    await s.saveProfile(sampleProfile());
    await s.addWeighIn(72.4);
    await s.markAttendance(DateTime(2026, 12, 14), DayStatus.fui);
    final st = await s.compareStatsFor(
      PhotoMeta(id: 1, date: DateTime(2026, 12, 14), pose: Pose.frente),
      PhotoMeta(id: 2, date: DateTime(2027, 1, 11), pose: Pose.frente),
    );
    expect(st.kgBefore, 72.4);
    expect(st.weeks, 4);
    expect(st.trainedPercent, 100);
  });

  test('fotos continuam depois de restaurar um backup', () async {
    final s = await fresh();
    await s.saveProfile(sampleProfile());
    await s.addPhoto(Pose.frente, jpg);
    await s.restoreBackup(await s.backupText());
    expect(s.photos, hasLength(1));
  });

  test('sem pesagem no começo, o peso do questionário vale como o "antes"', () async {
    final s = await fresh();
    await s.saveProfile(sampleProfile());
    final start = s.profile!.startDate;
    final st = await s.compareStatsFor(
      PhotoMeta(id: 1, date: start, pose: Pose.frente),
      PhotoMeta(id: 2, date: DateTime(start.year, start.month + 1, start.day), pose: Pose.frente),
    );
    expect(st.kgBefore, s.profile!.weightKg);
  });
}
