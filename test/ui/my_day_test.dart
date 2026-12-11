import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/ui/day/my_day_screen.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

void main() {
  testWidgets('academia 05:30 → acordar 04:45 e salva no perfil', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const MyDayScreen()));
    await t.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const Key('wake-time')), matching: find.text('05:15')), findsOneWidget);
    await t.tap(find.byKey(const Key('gym-330')));
    await settleDb(t);
    expect(find.descendant(of: find.byKey(const Key('wake-time')), matching: find.text('04:45')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('sleep-time')), matching: find.text('20:45')), findsOneWidget);
    expect(state.profile!.gymMinute, 330);
  });

  testWidgets('academia que não termina antes do trabalho é recusada', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const MyDayScreen()));
    await t.pumpAndSettle();
    await t.drag(find.byKey(const Key('gym-options')), const Offset(-2000, 0));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('gym-480')));
    await settleDb(t);
    expect(find.textContaining('você não chega ao trabalho'), findsOneWidget);
    expect(state.profile!.gymMinute, 360);
  });

  testWidgets('desligar Refeições salva a preferência', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const MyDayScreen()));
    await t.pumpAndSettle();
    Scrollable.ensureVisible(t.element(find.byKey(const Key('notif-refeicoes'))), alignment: 0.5);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('notif-refeicoes')));
    await settleDb(t);
    expect(state.notificationPrefs.refeicoes, isFalse);
    expect(state.notificationPrefs.treino, isTrue);
    final saved = (await t.runAsync(() => state.repo.getSetting('notification_prefs')))!;
    expect(saved, contains('"refeicoes":false'));
  });
}
