import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/ui/exercise/exercise_detail_screen.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

void main() {
  testWidgets('detalhe do leg press: nome, fotos e passo a passo', (t) async {
    phoneSize(t);
    final state = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(state, ExerciseDetailScreen(exercise: state.catalog.byId('leg_press_45'))));
    await t.pumpAndSettle();
    expect(find.text('Leg press 45°'), findsWidgets);
    expect(find.text('Embaixo'), findsOneWidget);
    expect(find.text('Em cima'), findsOneWidget);
    await t.tap(find.text('Em cima'));
    await t.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await t.scrollUntilVisible(find.byKey(Key('step-$i')), 200);
      expect(find.byKey(Key('step-$i')), findsOneWidget);
    }
    await t.scrollUntilVisible(find.text('Erros comuns'), 200);
    expect(find.text('Erros comuns'), findsOneWidget);
  });

  testWidgets('miniatura decodifica no tamanho em que aparece', (t) async {
    await t.pumpWidget(const MaterialApp(home: ExerciseImage('assets/exercises/img/prancha/0.webp', height: 56)));
    final img = t.widget<Image>(find.byType(Image));
    expect(img.image, isA<ResizeImage>());
    expect((img.image as ResizeImage).height, (56 * t.view.devicePixelRatio).round());
  });
}
