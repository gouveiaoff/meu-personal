import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/ui/diet/diet_screen.dart';
import 'package:meu_personal/ui/diet/pantry_screen.dart';
import 'package:meu_personal/ui/diet/supplements_screen.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

/// Segunda, 07:00: dia de treino.
final monday = DateTime(2026, 12, 14, 7);

Future<void> show(WidgetTester t, Finder f) async {
  Scrollable.ensureVisible(t.element(f.first), alignment: 0.5);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('Dieta mostra a meta do dia e as refeições do cardápio', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: DietScreen())));
    await t.pumpAndSettle();
    expect(find.text('META DO DIA'), findsOneWidget);
    expect(find.text('${fmtInt(state.targets!.kcal)} kcal'), findsOneWidget);
    for (final m in state.todayMenu) {
      await show(t, find.text(m.title));
      expect(find.text(m.title), findsWidgets, reason: m.title);
    }
  });

  testWidgets('tocar num alimento explica para que serve', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: DietScreen())));
    await t.pumpAndSettle();
    final arroz = find.byKey(const Key('meal-item-arroz'));
    await show(t, arroz);
    await t.tap(arroz.first);
    await t.pumpAndSettle();
    expect(find.text(state.foods.byId('arroz').purpose), findsOneWidget);
  });

  testWidgets('marcar "Tomei" na creatina fica salvo no dia', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: DietScreen())));
    await t.pumpAndSettle();
    final tomei = find.byKey(const Key('taken-creatina'));
    await show(t, tomei);
    await t.tap(tomei);
    await settleDb(t);
    expect(state.takenToday, contains('creatina'));
  });

  testWidgets('tocar no tribulus mostra que a evidência é fraca', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: SupplementsScreen())));
    await t.pumpAndSettle();
    await t.tap(find.text('Tribulus'));
    await t.pumpAndSettle();
    expect(find.text('Evidência fraca'), findsWidgets);
    expect(find.text(state.supplements.byId('tribulus')!.purpose), findsOneWidget);
  });

  testWidgets('adicionar uma sugestão "só se quiser"', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: SupplementsScreen())));
    await t.pumpAndSettle();
    expect(find.text('SÓ SE QUISER'), findsOneWidget);
    final add = find.byKey(const Key('add-omega3'));
    await show(t, add);
    await t.tap(add);
    await settleDb(t);
    expect(state.mySupplements.map((s) => s.id), contains('omega3'));
  });

  testWidgets('criar o meu suplemento com nome, dose e horário', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: SupplementsScreen())));
    await t.pumpAndSettle();
    final create = find.text('Criar o meu');
    await show(t, create);
    await t.tap(create);
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('custom-name')), 'Colágeno');
    await t.enterText(find.byKey(const Key('custom-dose')), '10 g');
    await t.tap(find.text('Antes de dormir'));
    await t.pump();
    await t.tap(find.text('Salvar'));
    await settleDb(t);
    final mine = state.mySupplements.last;
    expect(mine.name, 'Colágeno');
    expect(mine.dose, '10 g');
    expect(mine.slot.label, 'Antes de dormir');
    await t.pumpAndSettle();
    expect(find.text('Colágeno'), findsOneWidget);
  });

  testWidgets('Meus alimentos: marcar banana entra na despensa', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: PantryScreen())));
    await t.pumpAndSettle();
    final banana = find.byKey(const Key('food-banana'));
    await show(t, banana);
    await t.tap(banana);
    await settleDb(t);
    expect(state.pantry, contains('banana'));
  });

  testWidgets('Meus alimentos esconde o que o Kaio não come', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: monday);
    await t.pumpWidget(wrap(state, const Scaffold(body: PantryScreen())));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('food-frango'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('food-atum'), skipOffstage: false), findsNothing);
  });
}
