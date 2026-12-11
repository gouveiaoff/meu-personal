import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/domain/mood.dart';
import 'package:meu_personal/ui/mind/mind_screen.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

Future<void> scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
}

void main() {
  testWidgets('tocar "Ansioso" grava nível 2 e mostra a resposta', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const Scaffold(body: MindScreen())));
    await t.pumpAndSettle();
    expect(find.text('Como você está agora, Kaio?'), findsOneWidget);
    await t.tap(find.text('Ansioso'));
    await settleDb(t);
    expect(find.text(MoodLevel.ansioso.reply), findsOneWidget);
    final moods = (await t.runAsync(() => state.repo.moodsSince(DateTime(2026))))!;
    expect(moods.single.level, 2);
  });

  testWidgets('respiração: "Puxe o ar" e depois de 4 s "Segure"', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const Scaffold(body: MindScreen())));
    await t.pumpAndSettle();
    Scrollable.ensureVisible(t.element(find.text('Começar')), alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(find.text('Começar'));
    await t.pump();
    expect(find.text('Puxe o ar'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    expect(find.text('Segure'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    expect(find.text('Solte'), findsOneWidget);
    await t.tap(find.text('Parar'));
    await t.pump();
  });

  testWidgets('frase do dia, desafio e o CVV 188 sempre aparecem', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const Scaffold(body: MindScreen())));
    await t.pumpAndSettle();
    await scrollTo(t, find.text('FRASE DO DIA'));
    expect(find.text(pickDaily(state.mind.frases, state.todayDate)), findsOneWidget);
    await scrollTo(t, find.text(pickDaily(state.mind.desafios, state.todayDate).titulo));
    await scrollTo(t, find.text('Precisa conversar com alguém?'));
    expect(find.textContaining('188'), findsWidgets);
    expect(find.textContaining('psicólogo esta semana'), findsNothing);
  });

  testWidgets('3 dias de "muito ansioso" sugerem psicólogo', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: DateTime(2026, 12, 24, 21));
    await t.runAsync(() async {
      for (final d in [22, 23, 24]) {
        await state.repo.addMood(DateTime(2026, 12, d, 9), 1, null);
      }
      await state.refreshMind();
    });
    await t.pumpWidget(wrap(state, const Scaffold(body: MindScreen())));
    await t.pumpAndSettle();
    await scrollTo(t, find.textContaining('psicólogo esta semana'));
    expect(find.textContaining('psicólogo esta semana'), findsOneWidget);
  });

  testWidgets('diário do dia é salvo', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const Scaffold(body: MindScreen())));
    await t.pumpAndSettle();
    await scrollTo(t, find.byKey(const Key('journal')));
    await t.enterText(find.byKey(const Key('journal')), 'Treinei e fiquei mais calmo.');
    await t.tap(find.text('Salvar no diário'));
    await settleDb(t);
    final saved = await t.runAsync(() => state.repo.journal(state.todayDate));
    expect(saved, 'Treinei e fiquei mais calmo.');
  });
}
