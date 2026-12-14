import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/main.dart';
import 'package:meu_personal/ui/theme.dart';
import 'package:meu_personal/ui/widgets/cards.dart';
import 'package:meu_personal/ui/widgets/motion.dart';
import 'package:meu_personal/ui/workout/rest_timer.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

Widget app(Widget child, {bool reduce = false}) => MaterialApp(
      theme: buildTheme(),
      home: Scaffold(body: child),
      builder: reduce ? (c, w) => MediaQuery(data: MediaQuery.of(c).copyWith(disableAnimations: true), child: w!) : null,
    );

double opacityAbove(WidgetTester t, Finder f) => t
    .widgetList<FadeTransition>(find.ancestor(of: f, matching: find.byType(FadeTransition)))
    .fold(1.0, (o, w) => o * w.opacity.value);

void main() {
  testWidgets('cartões entram em sequência: o terceiro ainda está aparecendo quando o primeiro já chegou', (t) async {
    await t.pumpWidget(app(const ScreenList(children: [Text('um'), Text('dois'), Text('três')])));
    await t.pump(const Duration(milliseconds: 300));
    expect(opacityAbove(t, find.text('um')), greaterThan(opacityAbove(t, find.text('três'))));
    expect(opacityAbove(t, find.text('três')), lessThan(1));
    await t.pumpAndSettle();
    expect(opacityAbove(t, find.text('três')), 1);
  });

  testWidgets('com "reduzir movimento" tudo aparece na hora', (t) async {
    await t.pumpWidget(app(const ScreenList(children: [Text('um'), Text('dois'), Text('três')]), reduce: true));
    await t.pump();
    expect(opacityAbove(t, find.text('três')), 1);
  });

  testWidgets('cartão tocável afunda um pouco enquanto o dedo está em cima', (t) async {
    await t.pumpWidget(app(Center(child: AppCard(onTap: () {}, child: const Text('toque')))));
    final g = await t.startGesture(t.getCenter(find.text('toque')));
    await t.pump(const Duration(milliseconds: 200));
    final scale = t.widget<AnimatedScale>(find.ancestor(of: find.text('toque'), matching: find.byType(AnimatedScale)).first);
    expect(scale.scale, lessThan(1));
    await g.up();
    await t.pumpAndSettle();
    expect(t.widget<AnimatedScale>(find.ancestor(of: find.text('toque'), matching: find.byType(AnimatedScale)).first).scale, 1);
  });

  testWidgets('barra de progresso enche aos poucos', (t) async {
    await t.pumpWidget(app(const AnimatedBar(value: 0.5)));
    await t.pump(const Duration(milliseconds: 100));
    final mid = t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value!;
    expect(mid, greaterThan(0));
    expect(mid, lessThan(0.5));
    await t.pumpAndSettle();
    expect(t.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.5);
  });

  testWidgets('número sobe até o valor', (t) async {
    await t.pumpWidget(app(CountUp(94, format: (v) => '$v%')));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.text('94%'), findsNothing);
    await t.pumpAndSettle();
    expect(find.text('94%'), findsOneWidget);
  });

  testWidgets('marcar ("Tomei", "Fui treinar") dá um pulinho', (t) async {
    var on = false;
    late StateSetter set;
    await t.pumpWidget(app(StatefulBuilder(builder: (c, s) {
      set = s;
      return Center(child: Pop(trigger: on, child: const Text('Tomei')));
    })));
    set(() => on = true);
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    final m = t.widget<Transform>(find.ancestor(of: find.text('Tomei'), matching: find.byType(Transform)).first).transform;
    expect(m.getMaxScaleOnAxis(), greaterThan(1.0));
    await t.pumpAndSettle();
  });

  testWidgets('anel do descanso anda sem pulos entre os segundos', (t) async {
    await t.pumpWidget(app(RestTimerBar(seconds: 10, onFinished: () {})));
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 500));
    final v = t.widget<CircularProgressIndicator>(find.byType(CircularProgressIndicator)).value!;
    expect(v, lessThan(1.0));
    expect(v, greaterThan(0.9));
    await t.pumpWidget(const SizedBox());
  });

  test('telas novas entram com o mesmo movimento no Android e no iPhone', () {
    final b = buildTheme().pageTransitionsTheme.builders;
    expect(b[TargetPlatform.android], isA<FadeSlidePageTransitionsBuilder>());
    expect(b[TargetPlatform.iOS], isA<FadeSlidePageTransitionsBuilder>());
  });

  testWidgets('trocar de aba aparece com transição e mantém a aba anterior viva', (t) async {
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(MeuPersonalApp(state: state));
    await t.pumpAndSettle();
    await t.tap(find.text('Dieta'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 60));
    expect(opacityAbove(t, find.text('META DO DIA')), lessThan(1));
    await t.pumpAndSettle();
    expect(opacityAbove(t, find.text('META DO DIA')), 1);
  });
}
