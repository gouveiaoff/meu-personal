import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/data/repository.dart';
import 'package:meu_personal/domain/exercise.dart';
import 'package:meu_personal/domain/profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

ExerciseCatalog? _catalog;
ExerciseCatalog testCatalog() =>
    _catalog ??= ExerciseCatalog.fromJson(File('assets/exercises/catalog.json').readAsStringSync());

/// Estado do app com banco em memória e relógio fixo. Chame dentro de `tester.runAsync`.
Future<AppState> makeState({Profile? profile, DateTime? now}) async {
  sqfliteFfiInit();
  final repo = await AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  if (profile != null) await repo.saveProfile(profile);
  final clock = now ?? DateTime(2026, 12, 24, 7);
  return AppState.load(repo: repo, catalog: testCatalog(), clock: () => clock);
}

Future<AppState> pumpState(WidgetTester tester, {Profile? profile, DateTime? now}) async =>
    (await tester.runAsync(() => makeState(profile: profile, now: now)))!;
