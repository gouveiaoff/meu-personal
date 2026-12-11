import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/domain/profile.dart';
import 'package:meu_personal/ui/exercise/library_screen.dart';
import 'package:meu_personal/ui/workout/rest_timer.dart';
import 'package:meu_personal/ui/workout/workout_screen.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

void main() {
  testWidgets('marcar uma série inicia o descanso do plano', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    final session = state.todaySession!;
    await t.pumpWidget(wrap(state, WorkoutScreen(session: session)));
    await settleDb(t);
    await t.enterText(find.byKey(const Key('load-0')), '40');
    await t.tap(find.byKey(const Key('set-0-0')));
    await t.pump();
    expect(find.byKey(const Key('rest-timer')), findsOneWidget);
    expect(find.text(formatRest(session.exercises.first.restSeconds)), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    expect(find.text(formatRest(session.exercises.first.restSeconds - 1)), findsOneWidget);
    await t.tap(find.text('Pular'));
    await t.pump();
    expect(find.byKey(const Key('rest-timer')), findsNothing);
  });

  testWidgets('carga -5 na edição mostra erro e não marca a série', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, WorkoutScreen(session: state.todaySession!)));
    await settleDb(t);
    await t.longPress(find.byKey(const Key('set-0-0')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('edit-reps')), '8');
    await t.enterText(find.byKey(const Key('edit-load')), '-5');
    await t.tap(find.text('Salvar'));
    await t.pump();
    expect(find.text('A carga deve ficar entre 0 e 500 kg.'), findsOneWidget);
    expect(find.byKey(const Key('rest-timer')), findsNothing);
  });

  testWidgets('sem carga salva pede para escolher uma carga', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    final first = state.todaySession!.exercises.first;
    await t.pumpWidget(wrap(state, WorkoutScreen(session: state.todaySession!)));
    await settleDb(t);
    expect(find.text('Escolha uma carga em que faça ${first.repMax} com 2 sobrando'), findsOneWidget);
  });

  testWidgets('todas as séries no topo: grava e avisa que sobe', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    final session = state.todaySession!;
    final first = session.exercises.first;
    await t.pumpWidget(wrap(state, WorkoutScreen(session: session)));
    await settleDb(t);
    await t.enterText(find.byKey(const Key('load-0')), '100');
    for (var i = 0; i < first.sets; i++) {
      Scrollable.ensureVisible(t.element(find.byKey(Key('set-0-$i'))), alignment: 0.5);
      await t.pump();
      await t.tap(find.byKey(Key('set-0-$i')));
      await t.pump();
    }
    await settleDb(t, rounds: 20);
    expect(find.textContaining('Na próxima eu subo para'), findsOneWidget);
    final logs = (await t.runAsync(() => state.repo.lastSessionLogs(first.exerciseId)))!;
    expect(logs.length, first.sets);
    expect(logs.every((l) => l.reps == first.repMax && l.loadKg == 100), isTrue);
    final saved = (await t.runAsync(() => state.loadFor(first.exerciseId)))!;
    expect(saved.$1, greaterThan(100));
  });

  testWidgets('Biblioteca filtrada por Glúteos mostra só glúteos', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const LibraryScreen()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('muscle-gluteos')));
    await t.pumpAndSettle();
    final tiles = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key as ValueKey<String>).value.startsWith('lib-'));
    expect(tiles, findsWidgets);
    for (final el in tiles.evaluate()) {
      final id = (el.widget.key as ValueKey<String>).value.substring(4);
      expect(state.catalog.byId(id).primary, Muscle.gluteos, reason: id);
    }
  });
}
