import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/domain/profile.dart';
import 'package:meu_personal/main.dart';

import 'test_app.dart';

FilledButton continueButton(WidgetTester t) =>
    t.widget<FilledButton>(find.ancestor(of: find.text('Continuar'), matching: find.byWidgetPredicate((w) => w is FilledButton)));

Future<void> next(WidgetTester t) async {
  await t.tap(find.text('Continuar'));
  await t.pumpAndSettle();
}

Future<void> fillUntilFocus(WidgetTester t) async {
  await t.enterText(find.byKey(const Key('name')), 'Kaio');
  await t.pump();
  await next(t);
  await t.enterText(find.byKey(const Key('age')), '25');
  await t.enterText(find.byKey(const Key('height')), '178');
  await t.enterText(find.byKey(const Key('weight')), '72,4');
  await t.pump();
  await next(t); // corpo
  await next(t); // experiência (padrão iniciante)
  await next(t); // dias (padrão seg–sex)
  await t.tap(find.text('90 min'));
  await t.pumpAndSettle();
  await next(t); // tempo
}

void main() {
  testWidgets('sem nome, Continuar fica desativado', (t) async {
    final state = await pumpState(t);
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    expect(continueButton(t).onPressed, isNull);
    await t.enterText(find.byKey(const Key('name')), 'Kaio');
    await t.pump();
    expect(continueButton(t).onPressed, isNotNull);
  });

  testWidgets('um 4º foco não entra e aparece "Máximo de 3 focos"', (t) async {
    final state = await pumpState(t);
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    await fillUntilFocus(t);
    for (final m in ['Glúteos', 'Abdômen', 'Peitoral', 'Costas']) {
      await t.tap(find.text(m));
      await t.pump();
    }
    expect(find.text('Máximo de 3 focos'), findsOneWidget);
    expect(find.textContaining('3 de 3'), findsOneWidget);
    expect(find.textContaining('fase de definição'), findsOneWidget); // aviso do abdômen
  });

  testWidgets('academia 07:30 com 90 min e trabalho 09:00 é recusada', (t) async {
    final state = await pumpState(t);
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    await fillUntilFocus(t);
    await t.tap(find.text('Glúteos'));
    await t.pump();
    await next(t);
    expect(find.text('06:00'), findsOneWidget);
    for (var i = 0; i < 6; i++) {
      await t.tap(find.byKey(const Key('gym-plus')));
      await t.pump();
    }
    expect(find.text('07:30'), findsOneWidget);
    expect(find.textContaining('você não chega ao trabalho às 09:00'), findsOneWidget);
    expect(continueButton(t).onPressed, isNull);
  });

  testWidgets('ao terminar, o perfil salvo tem os valores escolhidos', (t) async {
    final state = await pumpState(t);
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    await fillUntilFocus(t);
    for (final m in ['Glúteos', 'Abdômen', 'Peitoral']) {
      await t.tap(find.text(m));
      await t.pump();
    }
    await next(t); // focos
    for (var i = 0; i < 4; i++) {
      await t.tap(find.byKey(const Key('gym-minus')));
      await t.pump();
    }
    expect(find.text('05:00'), findsOneWidget);
    await next(t); // horários
    await t.tap(find.text('Peixe'));
    await t.pump();
    await next(t); // comida
    expect(find.text('Montar meu plano'), findsOneWidget);
    await t.tap(find.text('Montar meu plano'));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pumpAndSettle();

    final p = state.profile!;
    expect(p.name, 'Kaio');
    expect(p.age, 25);
    expect(p.heightCm, 178);
    expect(p.weightKg, 72.4);
    expect(p.experience, Experience.iniciante);
    expect(p.trainingWeekdays, {1, 2, 3, 4, 5});
    expect(p.sessionMinutes, 90);
    expect(p.focuses, [Muscle.gluteos, Muscle.abdomen, Muscle.peitoral]);
    expect(p.gymMinute, 300);
    expect(p.workMinute, 540);
    expect(p.mealsPerDay, 5);
    expect(p.excludedFoods, ['peixe']);
    expect(find.text('Progresso'), findsWidgets);
  });
}
