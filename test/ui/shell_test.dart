import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Key;
import 'package:meu_personal/main.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

void main() {
  testWidgets('sem perfil salvo abre o questionário', (tester) async {
    final state = await pumpState(tester);
    await tester.pumpWidget(MeuPersonalApp(state: state));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding')), findsOneWidget);
    expect(find.text('Progresso'), findsNothing);
  });

  testWidgets('com perfil: 5 abas e Dieta mostra "Chega na versão 2"', (tester) async {
    final state = await pumpState(tester, profile: sampleProfile());
    await tester.pumpWidget(MeuPersonalApp(state: state));
    await tester.pumpAndSettle();
    for (final tab in ['Hoje', 'Treino', 'Dieta', 'Mente', 'Progresso']) {
      expect(find.text(tab), findsWidgets, reason: tab);
    }
    await tester.tap(find.text('Dieta'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chega na versão 2'), findsOneWidget);
  });
}
