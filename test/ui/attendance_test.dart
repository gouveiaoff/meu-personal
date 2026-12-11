import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/domain/attendance.dart';
import 'package:meu_personal/ui/progress/progress_screen.dart';
import 'package:meu_personal/ui/theme.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

Color? cellColor(WidgetTester t, String key) =>
    ((t.widget<DecoratedBox>(find.byKey(Key(key)))).decoration as BoxDecoration).color;

void main() {
  testWidgets('Faltei pinta o dia de vermelho e o treino passa para amanhã', (t) async {
    phoneSize(t);
    final thursday = DateTime(2026, 12, 24, 7);
    final state = await pumpState(t, profile: sampleProfile(), now: thursday);
    final session = state.todaySession!.id;
    await t.pumpWidget(wrap(state, const Scaffold(body: ProgressScreen())));
    await t.pumpAndSettle();

    await t.tap(find.byKey(const Key('mark-faltei')));
    await settleDb(t);

    expect(state.marks[DateTime(2026, 12, 24)], DayStatus.faltei);
    expect(cellColor(t, 'cal-2026-12-24'), AppColors.missBg);
    expect(state.dayEntry(DateTime(2026, 12, 25))!.sessionId, session);
    expect(find.textContaining('passa para amanhã'), findsOneWidget);
  });

  testWidgets('Fui treinar pinta o dia de verde e conta no mês', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile(), now: DateTime(2026, 12, 24, 7));
    await t.pumpWidget(wrap(state, const Scaffold(body: ProgressScreen())));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('mark-fui')));
    await settleDb(t);
    expect(cellColor(t, 'cal-2026-12-24'), AppColors.accent);
    expect(find.byKey(const Key('stat-fui')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('stat-fui')), matching: find.text('1')), findsOneWidget);
  });
}
