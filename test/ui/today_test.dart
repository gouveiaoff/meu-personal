import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/main.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

void main() {
  testWidgets('quinta 07:00: saudação, semana 3 e treino de hoje', (t) async {
    final state = await pumpState(t, profile: sampleProfile(), now: DateTime(2026, 12, 24, 7));
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    expect(find.text('Bom dia, Kaio'), findsOneWidget);
    expect(find.textContaining('Semana 3 de 52'), findsOneWidget);
    expect(find.textContaining('Fase 1 · Base'), findsOneWidget);
    expect(state.todaySession, isNotNull);
    expect(find.text(state.todaySession!.title), findsOneWidget);
    expect(find.text('Começar treino'), findsOneWidget);
  });

  testWidgets('sábado sem treino mostra "Dia de descanso"', (t) async {
    final state = await pumpState(t, profile: sampleProfile(), now: DateTime(2026, 12, 26, 15));
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    expect(find.text('Boa tarde, Kaio'), findsOneWidget);
    expect(find.text('Dia de descanso'), findsOneWidget);
    expect(find.text('Começar treino'), findsNothing);
  });

  testWidgets('na segunda aparece o cartão de pesagem', (t) async {
    final state = await pumpState(t, profile: sampleProfile(), now: DateTime(2026, 12, 28, 20));
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    expect(find.text('Boa noite, Kaio'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Pesagem da semana'), 300);
    expect(find.text('Pesagem da semana'), findsOneWidget);
  });

  testWidgets('semana 39 sem escolha pergunta se vai definir', (t) async {
    // início 2026-12-10 + 38 semanas = 2027-09-02
    final state = await pumpState(t, profile: sampleProfile(), now: DateTime(2027, 9, 2, 7));
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    expect(find.textContaining('Semana 39 de 52'), findsOneWidget);
    await t.scrollUntilVisible(find.text('Definir ou seguir crescendo?'), 300);
    expect(find.text('Definir ou seguir crescendo?'), findsOneWidget);
  });
}
