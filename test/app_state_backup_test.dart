import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/data/repository.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'domain/profile_test.dart' show sampleProfile;
import 'ui/test_app.dart' show testCatalog, testFoods, testMind, testSupplements;

Future<AppState> fresh({bool calendarReminders = false}) async {
  sqfliteFfiInit();
  final repo = await AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  return AppState.load(
    repo: repo,
    catalog: testCatalog(),
    clock: () => DateTime(2026, 12, 14, 7),
    mind: testMind(),
    foods: testFoods(),
    supplements: testSupplements(),
    calendarReminders: calendarReminders,
  );
}

void main() {
  test('backup do Android abre no iPhone com tudo: perfil, presença, despensa, suplementos', () async {
    final android = await fresh();
    await android.saveProfile(sampleProfile());
    await android.markAttendance(DateTime(2026, 12, 14), DayStatus.fui);
    await android.togglePantry('banana');
    await android.addSupplement('omega3');
    final text = await android.backupText();
    expect(text, startsWith('MP1:'));

    final iphone = await fresh();
    expect(iphone.profile, isNull);
    await iphone.restoreBackup('  $text\n');
    expect(iphone.profile!.name, 'Kaio');
    expect(iphone.marks[DateTime(2026, 12, 14)], DayStatus.fui);
    expect(iphone.pantry, contains('banana'));
    expect(iphone.mySupplements.map((s) => s.id), contains('omega3'));
  });

  test('texto que não é backup avisa e não mexe em nada', () async {
    final s = await fresh();
    await s.saveProfile(sampleProfile());
    await expectLater(s.restoreBackup('oi tudo bem'), throwsFormatException);
    await expectLater(s.restoreBackup('MP1:@@@'), throwsFormatException);
    expect(s.profile!.name, 'Kaio');
  });

  test('no iPhone o guia da bateria do Samsung não aparece', () async {
    final s = await fresh(calendarReminders: true);
    await s.saveProfile(sampleProfile());
    expect(s.batteryGuidePending, isFalse);
  });
}
