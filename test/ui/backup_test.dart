import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:meu_personal/ui/day/my_day_screen.dart';
import 'package:meu_personal/ui/settings/backup_screen.dart';
import 'package:meu_personal/ui/settings/settings_screen.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

void main() {
  String? clipboard;
  setUp(() {
    clipboard = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'Clipboard.setData') clipboard = (call.arguments as Map)['text'] as String;
      if (call.method == 'Clipboard.getData') return {'text': clipboard};
      return null;
    });
  });

  testWidgets('Ajustes leva ao Backup', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const SettingsScreen()));
    await t.pumpAndSettle();
    await t.tap(find.text('Backup e trocar de celular'));
    await t.pumpAndSettle();
    expect(find.byType(BackupScreen), findsOneWidget);
  });

  testWidgets('copiar backup põe o texto MP1: na área de transferência', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const BackupScreen()));
    await t.pumpAndSettle();
    await t.tap(find.text('Copiar backup'));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(clipboard, startsWith('MP1:'));
    expect(find.textContaining('Copiado'), findsOneWidget);
  });

  testWidgets('colar backup e confirmar traz os dados do outro celular', (t) async {
    phoneSize(t);
    final android = await pumpState(t, profile: sampleProfile());
    await t.runAsync(() => android.markAttendance(DateTime(2026, 12, 22), DayStatus.fui));
    final text = (await t.runAsync(android.backupText))!;

    final iphone = await pumpState(t);
    await t.pumpWidget(wrap(iphone, const BackupScreen()));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('backup-input')), text);
    await t.tap(find.text('Restaurar'));
    await t.pumpAndSettle();
    expect(find.textContaining('troca tudo'), findsOneWidget);
    await t.tap(find.text('Trocar tudo'));
    await settleDb(t, rounds: 20);
    expect(iphone.profile?.name, 'Kaio');
    expect(iphone.marks[DateTime(2026, 12, 22)], DayStatus.fui);
  });

  testWidgets('texto errado mostra aviso e não troca nada', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, const BackupScreen()));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('backup-input')), 'oi');
    await t.tap(find.text('Restaurar'));
    await t.pumpAndSettle();
    await t.tap(find.text('Trocar tudo'));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(find.text('Isso não parece um backup do Meu Personal.'), findsOneWidget);
    expect(state.profile?.name, 'Kaio');
  });

  testWidgets('no iPhone o Meu dia oferece o Calendário no lugar das notificações', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), calendarReminders: true);
    await t.pumpWidget(wrap(state, const MyDayScreen()));
    await t.pumpAndSettle();
    final cal = find.text('Adicionar ao Calendário', skipOffstage: false);
    expect(cal, findsOneWidget);
    expect(find.text('Permitir notificações', skipOffstage: false), findsNothing);
  });
}
