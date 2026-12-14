import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/data/repository.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:meu_personal/domain/progress_photos.dart';
import 'package:meu_personal/domain/progression.dart';
import 'dart:typed_data';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../domain/profile_test.dart' show sampleProfile;

void main() {
  sqfliteFfiInit();
  late AppRepository repo;

  setUp(() async {
    repo = await AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  });

  test('sem perfil no começo', () async {
    expect(await repo.loadProfile(), isNull);
  });

  test('refazer o perfil mantém a data de início, presenças e séries', () async {
    await repo.saveProfile(sampleProfile());
    await repo.setAttendance(DateTime(2026, 12, 11), DayStatus.fui);
    await repo.addSetLogs([SetLog(exerciseId: 'leg_press_45', date: DateTime(2026, 12, 11), setIndex: 0, loadKg: 160, reps: 10)]);

    await repo.saveProfile(sampleProfile().copyWith(weightKg: 75, startDate: DateTime(2027, 1, 1)));

    final p = (await repo.loadProfile())!;
    expect(p.weightKg, 75);
    expect(p.startDate, DateTime(2026, 12, 10));
    expect((await repo.attendanceBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31)))[DateTime(2026, 12, 11)], DayStatus.fui);
    expect(await repo.lastSessionLogs('leg_press_45'), hasLength(1));
  });

  test('presença: ida e volta, e null apaga', () async {
    final d = DateTime(2026, 12, 9, 18, 30);
    await repo.setAttendance(d, DayStatus.faltei);
    expect((await repo.attendanceBetween(DateTime(2026, 12, 9), DateTime(2026, 12, 9)))[DateTime(2026, 12, 9)], DayStatus.faltei);
    await repo.setAttendance(d, null);
    expect(await repo.attendanceBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 31)), isEmpty);
  });

  test('últimas séries: só a data mais recente daquele exercício', () async {
    SetLog log(int day, int i, int reps, [String id = 'leg_press_45']) =>
        SetLog(exerciseId: id, date: DateTime(2026, 12, day), setIndex: i, loadKg: 160, reps: reps);
    await repo.addSetLogs([log(1, 0, 8), log(1, 1, 8), log(4, 0, 10), log(4, 1, 9), log(5, 0, 12, 'supino_reto_barra')]);
    final last = await repo.lastSessionLogs('leg_press_45');
    expect(last.map((l) => l.reps), [10, 9]);
  });

  test('pesagem no mesmo dia substitui a anterior', () async {
    await repo.addWeighIn(DateTime(2026, 12, 7, 6), 72.0);
    await repo.addWeighIn(DateTime(2026, 12, 7, 20), 72.4);
    await repo.addWeighIn(DateTime(2026, 12, 14), 72.8);
    expect((await repo.weighIns()).map((w) => w.$2), [72.4, 72.8]);
  });

  test('estado da carga por exercício', () async {
    expect(await repo.loadState('leg_press_45'), isNull);
    await repo.putLoadState('leg_press_45', 165, 0);
    expect(await repo.loadState('leg_press_45'), (165.0, 0));
  });

  test('humor e diário', () async {
    await repo.addMood(DateTime(2026, 12, 11, 7), 2, null);
    await repo.addMood(DateTime(2026, 12, 12, 7), 4, 'treinei');
    final moods = await repo.moodsSince(DateTime(2026, 12, 12));
    expect(moods.map((m) => m.level), [4]);
    await repo.saveJournal(DateTime(2026, 12, 11), 'hoje foi bom');
    expect(await repo.journal(DateTime(2026, 12, 11, 22)), 'hoje foi bom');
  });

  test('configurações', () async {
    expect(await repo.getSetting('x'), isNull);
    await repo.setSetting('x', '1');
    await repo.setSetting('x', '2');
    expect(await repo.getSetting('x'), '2');
  });

  test('backup leva tudo para outro banco, que fica igual', () async {
    await repo.saveProfile(sampleProfile());
    await repo.setAttendance(DateTime(2026, 12, 11), DayStatus.fui);
    await repo.addSetLogs([SetLog(exerciseId: 'leg_press_45', date: DateTime(2026, 12, 11), setIndex: 0, loadKg: 160, reps: 10)]);
    await repo.putLoadState('leg_press_45', 165, 0);
    await repo.addWeighIn(DateTime(2026, 12, 14), 72.4);
    await repo.addMood(DateTime(2026, 12, 14, 20), 4, 'treino bom');
    await repo.saveJournal(DateTime(2026, 12, 14), 'Dia 1');
    await repo.setSetting('pantry', '["frango"]');

    final other = await AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
    await other.setAttendance(DateTime(2026, 1, 1), DayStatus.faltei);
    await other.importAll(await repo.exportAll());

    expect(await other.exportAll(), await repo.exportAll());
    expect((await other.loadProfile())!.name, 'Kaio');
    expect(await other.attendanceBetween(DateTime(2026), DateTime(2027)), {DateTime(2026, 12, 11): DayStatus.fui});
    expect((await other.lastSessionLogs('leg_press_45')).single.loadKg, 160);
    expect(await other.journal(DateTime(2026, 12, 14)), 'Dia 1');
  });

  test('backup com tabela estranha é recusado e não apaga nada', () async {
    await repo.setSetting('pantry', '["frango"]');
    final bad = {'version': 1, 'tables': {'hacker': []}};
    await expectLater(repo.importAll(bad), throwsFormatException);
    expect(await repo.getSetting('pantry'), '["frango"]');
  });

  group('fotos', () {
    final jpg = Uint8List.fromList([0xFF, 0xD8, 1, 2, 3, 0xFF, 0xD9]);

    test('salva, lista sem os bytes e lê os bytes depois', () async {
      final id = await repo.addPhoto(DateTime(2026, 12, 14, 9), Pose.frente, jpg);
      await repo.addPhoto(DateTime(2026, 12, 14), Pose.costas, jpg);
      final list = await repo.photos();
      expect([for (final p in list) (p.date, p.pose)], [(DateTime(2026, 12, 14), Pose.frente), (DateTime(2026, 12, 14), Pose.costas)]);
      expect(await repo.photoBytes(id), jpg);
    });

    test('mesma pose no mesmo dia troca a foto', () async {
      await repo.addPhoto(DateTime(2026, 12, 14), Pose.frente, jpg);
      await repo.addPhoto(DateTime(2026, 12, 14), Pose.frente, Uint8List.fromList([9]));
      final list = await repo.photos();
      expect(list, hasLength(1));
      expect(await repo.photoBytes(list.single.id), [9]);
    });

    test('apagar foto', () async {
      final id = await repo.addPhoto(DateTime(2026, 12, 14), Pose.lado, jpg);
      await repo.deletePhoto(id);
      expect(await repo.photos(), isEmpty);
      expect(await repo.photoBytes(id), isNull);
    });

    test('fotos não entram no backup e continuam depois de restaurar', () async {
      await repo.addPhoto(DateTime(2026, 12, 14), Pose.frente, jpg);
      final backup = await repo.exportAll();
      expect((backup['tables'] as Map).containsKey('photos'), isFalse);
      await repo.importAll(backup);
      expect(await repo.photos(), hasLength(1));
    });

    test('backup feito na versão anterior (1) ainda restaura', () async {
      await repo.addWeighIn(DateTime(2026, 12, 14), 72.4);
      final backup = await repo.exportAll()..['version'] = 1;
      await repo.importAll(backup);
      expect(await repo.weighIns(), hasLength(1));
    });

    test('banco antigo (v1) ganha a tabela de fotos ao abrir', () async {
      final dir = await databaseFactoryFfi.getDatabasesPath();
      final path = '$dir/migracao_${DateTime.now().microsecondsSinceEpoch}.db';
      final old = await databaseFactoryFfi.openDatabase(path,
          options: OpenDatabaseOptions(version: 1, onCreate: (db, _) => db.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)')));
      await old.close();
      final r = await AppRepository.open(path: path, factory: databaseFactoryFfi);
      await r.addPhoto(DateTime(2026, 12, 14), Pose.frente, jpg);
      expect(await r.photos(), hasLength(1));
      await r.close();
      await databaseFactoryFfi.deleteDatabase(path);
    });
  });
}
