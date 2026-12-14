import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/data/repository.dart';
import 'package:meu_personal/domain/diet.dart';
import 'package:meu_personal/domain/exercise.dart';
import 'package:meu_personal/domain/mood.dart';
import 'package:meu_personal/domain/profile.dart';
import 'package:meu_personal/domain/supplements.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

MindContent? _mind;
MindContent testMind() => _mind ??= MindContent.fromJson(
      frases: File('assets/mente/frases.json').readAsStringSync(),
      desafios: File('assets/mente/desafios.json').readAsStringSync(),
    );

FoodCatalog? _foods;
FoodCatalog testFoods() => _foods ??= FoodCatalog.fromJson(File('assets/dieta/alimentos.json').readAsStringSync());

SupplementCatalog? _supps;
SupplementCatalog testSupplements() =>
    _supps ??= SupplementCatalog.fromJson(File('assets/dieta/suplementos.json').readAsStringSync());

ExerciseCatalog? _catalog;
ExerciseCatalog testCatalog() =>
    _catalog ??= ExerciseCatalog.fromJson(File('assets/exercises/catalog.json').readAsStringSync());

/// Estado do app com banco em memória e relógio fixo. Chame dentro de `tester.runAsync`.
Future<AppState> makeState({Profile? profile, DateTime? now, bool calendarReminders = false}) async {
  sqfliteFfiInit();
  final repo = await AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  if (profile != null) await repo.saveProfile(profile);
  final clock = now ?? DateTime(2026, 12, 24, 7);
  return AppState.load(
      repo: repo,
      catalog: testCatalog(),
      clock: () => clock,
      mind: testMind(),
      foods: testFoods(),
      supplements: testSupplements(),
      calendarReminders: calendarReminders);
}

Future<AppState> pumpState(WidgetTester tester, {Profile? profile, DateTime? now, bool calendarReminders = false}) async =>
    (await tester.runAsync(() => makeState(profile: profile, now: now, calendarReminders: calendarReminders)))!;

/// Monta uma tela solta com o tema e o estado do app.
/// Animações desligadas por padrão ("reduzir movimento"), para os testes verem o estado final.
Widget wrap(AppState state, Widget child, {bool animations = false}) => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        theme: buildTheme(),
        home: child,
        builder: animations
            ? null
            : (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: w!),
      ),
    );

/// Deixa o banco (sqflite ffi) terminar o que começou e redesenha.
/// Cada passo assíncrono do banco precisa de uma volta real + um pump.
Future<void> settleDb(WidgetTester t, {int rounds = 10}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump();
  }
}

/// Tela do Galaxy M23 (1080 × 2408, densidade 2,625).
void phoneSize(WidgetTester t) {
  t.view.physicalSize = const Size(1080, 2408);
  t.view.devicePixelRatio = 2.625;
  addTearDown(t.view.reset);
}
