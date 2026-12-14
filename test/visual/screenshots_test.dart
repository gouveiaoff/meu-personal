// Gera capturas das telas para revisão visual (não roda por padrão).
// Uso: SCREENSHOTS=<pasta> flutter test test/visual/screenshots_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:meu_personal/domain/mood.dart';
import 'package:meu_personal/main.dart';
import 'package:meu_personal/ui/day/my_day_screen.dart';
import 'package:meu_personal/ui/diet/pantry_screen.dart';
import 'package:meu_personal/ui/diet/supplements_screen.dart';
import 'package:meu_personal/ui/exercise/exercise_detail_screen.dart';
import 'package:meu_personal/ui/exercise/library_screen.dart';
import 'package:meu_personal/ui/shell.dart';
import 'package:meu_personal/ui/theme.dart';
import 'package:meu_personal/ui/workout/workout_screen.dart';
import 'package:provider/provider.dart';

import '../domain/profile_test.dart' show sampleProfile;
import '../ui/test_app.dart';

final outDir = Platform.environment['SCREENSHOTS'];

Future<void> loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final loader = FontLoader(name);
    for (final f in files) {
      loader.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await loader.load();
  }

  await family('Inter', ['Regular', 'Medium', 'SemiBold', 'Bold'].map((w) => 'assets/fonts/Inter-$w.ttf').toList());
  await family('SpaceGrotesk', ['Medium', 'Bold'].map((w) => 'assets/fonts/SpaceGrotesk-$w.ttf').toList());
  await family('MaterialIcons', ['/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

Future<void> shoot(WidgetTester t, String name, {double height = 844}) async {
  t.view.physicalSize = Size(390 * 2, height * 2);
  t.view.devicePixelRatio = 2;
  await t.pump();
  await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await t.pump(const Duration(milliseconds: 500));
  final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')));
  await t.runAsync(() async {
    final ui.Image img = await boundary.toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Widget framed(AppState s, Widget child) => RepaintBoundary(
      key: const Key('shot'),
      child: ChangeNotifierProvider<AppState>.value(
        value: s,
        child: MaterialApp(debugShowCheckedModeBanner: false, theme: buildTheme(), home: child),
      ),
    );

void main() {
  if (outDir == null) {
    test('capturas desligadas (defina SCREENSHOTS)', () {});
    return;
  }
  setUpAll(loadFonts);
  tearDown(() => TestWidgetsFlutterBinding.instance.platformDispatcher.views.first.reset());

  Future<AppState> state(WidgetTester t) async {
    final s = await pumpState(t, profile: sampleProfile(), now: DateTime(2026, 12, 24, 7, 40));
    await t.runAsync(() async {
      for (final (d, st) in [(14, DayStatus.fui), (15, DayStatus.fui), (16, DayStatus.faltei), (17, DayStatus.fui), (18, DayStatus.fui), (21, DayStatus.fui), (22, DayStatus.fui), (23, DayStatus.fui)]) {
        await s.markAttendance(DateTime(2026, 12, d), st);
      }
      await s.repo.addWeighIn(DateTime(2026, 12, 14), 72.4);
      await s.repo.addWeighIn(DateTime(2026, 12, 21), 72.9);
      await s.addMood(MoodLevel.calmo);
    });
    return s;
  }

  testWidgets('telas', (t) async {
    final s = await state(t);
    await t.pumpWidget(framed(s, const Shell()));
    await shoot(t, '01-hoje', height: 1100);
    await t.tap(find.text('Treino').last);
    await shoot(t, '02-treino', height: 1400);
    await t.tap(find.text('Mente').last);
    await shoot(t, '03-mente', height: 2000);
    await t.tap(find.text('Progresso').last);
    await shoot(t, '04-progresso', height: 1500);
    await t.tap(find.text('Dieta').last);
    await shoot(t, '05-dieta', height: 3400);

    await t.pumpWidget(framed(s, WorkoutScreen(session: s.todaySession!)));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump();
    await t.enterText(find.byKey(const Key('load-0')), '40');
    await t.tap(find.byKey(const Key('set-0-0')));
    await shoot(t, '06-treino-em-andamento', height: 1400);

    await t.pumpWidget(framed(s, ExerciseDetailScreen(exercise: s.catalog.byId('leg_press_45'), plan: s.todaySession!.exercises.first, loadKg: 120)));
    await shoot(t, '07-como-usar', height: 1500);

    await t.pumpWidget(framed(s, const LibraryScreen()));
    await shoot(t, '08-biblioteca');

    await t.pumpWidget(framed(s, const MyDayScreen()));
    await shoot(t, '09-meu-dia', height: 2000);

    await t.pumpWidget(framed(s, const PantryScreen()));
    await shoot(t, '10-meus-alimentos', height: 2200);

    await t.pumpWidget(framed(s, const SupplementsScreen()));
    await shoot(t, '11-suplementos', height: 2600);

    await t.tap(find.text('Pré-treino'));
    await t.pumpAndSettle();
    await shoot(t, '12-info-pre-treino');
  });

  testWidgets('questionário', (t) async {
    final s = await pumpState(t);
    await t.pumpWidget(RepaintBoundary(key: const Key('shot'), child: MeuPersonalApp(state: s)));
    await shoot(t, '10-questionario-nome');
    await t.enterText(find.byKey(const Key('name')), 'Kaio');
    await t.pump();
    for (final step in ['corpo', 'exp', 'dias', 'tempo']) {
      if (step == 'corpo') {
        await t.tap(find.text('Continuar'));
        await t.pumpAndSettle();
        await t.enterText(find.byKey(const Key('age')), '25');
        await t.enterText(find.byKey(const Key('height')), '178');
        await t.enterText(find.byKey(const Key('weight')), '72,4');
        await shoot(t, '11-questionario-corpo');
        continue;
      }
      await t.tap(find.text('Continuar'));
      await t.pumpAndSettle();
    }
    await t.tap(find.text('Continuar'));
    await t.pumpAndSettle();
    for (final m in ['Glúteos', 'Abdômen', 'Peitoral']) {
      await t.tap(find.text(m));
    }
    await shoot(t, '12-questionario-focos');
    await t.tap(find.text('Continuar'));
    await t.pumpAndSettle();
    await shoot(t, '13-questionario-horarios');
  });
}
