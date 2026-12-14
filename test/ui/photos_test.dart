import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/domain/progress_photos.dart';
import 'package:meu_personal/ui/photos/new_photo_screen.dart';
import 'package:meu_personal/ui/photos/photo_timeline_screen.dart';
import 'package:meu_personal/ui/photos/photos_screen.dart';
import 'package:meu_personal/ui/progress/progress_screen.dart';
import 'package:meu_personal/ui/widgets/before_after.dart';

import '../domain/profile_test.dart' show sampleProfile;
import 'test_app.dart';

/// PNG 1×1 de verdade, para a imagem decodificar.
final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==');

/// Põe fotos direto no banco, em datas escolhidas.
Future<void> seed(WidgetTester t, AppState s, List<(DateTime, Pose)> photos) async {
  await t.runAsync(() async {
    for (final (d, p) in photos) {
      await s.repo.addPhoto(d, p, png);
    }
    // recarrega a lista pelo caminho normal
    await s.deletePhoto(-1);
  });
}

void main() {
  testWidgets('Progresso tem o Antes e depois; sem fotos convida a tirar a primeira', (t) async {
    phoneSize(t);
    final s = await pumpState(t, profile: sampleProfile());
    await t.pumpWidget(wrap(s, const ProgressScreen()));
    await t.pumpAndSettle();
    expect(find.text('Antes e depois'), findsOneWidget);
    expect(find.textContaining('primeira foto'), findsOneWidget);
    await t.tap(find.text('Antes e depois'));
    await t.pumpAndSettle();
    expect(find.byType(PhotosScreen), findsOneWidget);
  });

  testWidgets('duas fotos de frente: comparação com datas, semanas e linha arrastável', (t) async {
    phoneSize(t);
    final s = await pumpState(t, profile: sampleProfile());
    await seed(t, s, [(DateTime(2026, 12, 14), Pose.frente), (DateTime(2027, 6, 14), Pose.frente)]);
    await t.pumpWidget(wrap(s, const PhotosScreen()));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(find.text('ANTES · 14 dez 2026'), findsOneWidget);
    expect(find.text('DEPOIS · 14 jun 2027'), findsOneWidget);
    expect(find.text('26'), findsOneWidget); // semanas
    final slider = find.byType(BeforeAfter);
    expect(t.widget<BeforeAfter>(slider), isNotNull);
    expect(t.state<BeforeAfterState>(slider).position, 0.5);
    await t.drag(slider, const Offset(-100, 0));
    await t.pumpAndSettle();
    expect(t.state<BeforeAfterState>(slider).position, lessThan(0.4));
  });

  testWidgets('pose sem fotos mostra o convite; com uma só pede a próxima', (t) async {
    phoneSize(t);
    final s = await pumpState(t, profile: sampleProfile());
    await seed(t, s, [(DateTime(2026, 12, 14), Pose.lado)]);
    await t.pumpWidget(wrap(s, const PhotosScreen()));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(find.textContaining('Nenhuma foto de frente'), findsOneWidget);
    await t.tap(find.text('Lado'));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(find.textContaining('tire a próxima'), findsOneWidget);
    expect(find.byType(BeforeAfter), findsNothing);
  });

  testWidgets('foto de hoje: escolhe a pose, pega da galeria, vê a prévia e salva', (t) async {
    phoneSize(t);
    final s = await pumpState(t, profile: sampleProfile());
    bool? usedCamera;
    await t.pumpWidget(wrap(
        s,
        NewPhotoScreen(pick: (camera) async {
          usedCamera = camera;
          return Uint8List.fromList(png);
        })));
    await t.pumpAndSettle();
    expect(find.textContaining('Mesma luz'), findsOneWidget);
    await t.tap(find.text('Costas'));
    await t.pump();
    await t.ensureVisible(find.text('Escolher da galeria'));
    await t.tap(find.text('Escolher da galeria'));
    await t.pumpAndSettle();
    expect(usedCamera, isFalse);
    await t.ensureVisible(find.text('Salvar foto'));
    await t.tap(find.text('Salvar foto'));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(s.photos.single.pose, Pose.costas);
    expect(s.photos.single.date, DateTime(2026, 12, 24));
  });

  testWidgets('linha do tempo: um por mês, toca em duas e compara', (t) async {
    phoneSize(t);
    final s = await pumpState(t, profile: sampleProfile());
    await seed(t, s, [
      (DateTime(2026, 12, 14), Pose.frente),
      (DateTime(2027, 1, 14), Pose.frente),
      (DateTime(2027, 2, 14), Pose.frente),
    ]);
    (PhotoMeta, PhotoMeta)? result;
    await t.pumpWidget(wrap(
        s,
        Builder(
            builder: (c) => TextButton(
                onPressed: () async => result = await Navigator.of(c).push<(PhotoMeta, PhotoMeta)>(
                    MaterialPageRoute(builder: (_) => const PhotoTimelineScreen(pose: Pose.frente))),
                child: const Text('abrir')))));
    await t.tap(find.text('abrir'));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(find.text('dez 26'), findsOneWidget);
    expect(find.text('jan 27'), findsOneWidget);
    expect(find.text('fev 27'), findsOneWidget);
    await t.tap(find.text('fev 27'));
    await t.tap(find.text('dez 26'));
    await t.pump();
    await t.tap(find.text('Comparar dez → fev'));
    await t.pumpAndSettle();
    expect(result!.$1.date, DateTime(2026, 12, 14));
    expect(result!.$2.date, DateTime(2027, 2, 14));
  });

  testWidgets('segurar a foto na linha do tempo pergunta e apaga', (t) async {
    phoneSize(t);
    final s = await pumpState(t, profile: sampleProfile());
    await seed(t, s, [(DateTime(2026, 12, 14), Pose.frente)]);
    await t.pumpWidget(wrap(s, const PhotoTimelineScreen(pose: Pose.frente)));
    await settleDb(t);
    await t.pumpAndSettle();
    await t.longPress(find.text('dez 26'));
    await t.pumpAndSettle();
    await t.tap(find.text('Apagar'));
    await settleDb(t);
    await t.pumpAndSettle();
    expect(s.photos, isEmpty);
  });

  testWidgets('com animação ligada, a linha desliza sozinha e volta ao meio', (t) async {
    phoneSize(t);
    await t.pumpWidget(MaterialApp(
        home: Center(
            child: SizedBox(
                width: 300,
                height: 400,
                child: BeforeAfter(before: MemoryImage(png), after: MemoryImage(png), autoSweep: true)))));
    final st = t.state<BeforeAfterState>(find.byType(BeforeAfter));
    await t.pump(const Duration(milliseconds: 400)); // pequena pausa antes de deslizar
    await t.pump(const Duration(milliseconds: 600));
    expect(st.position, isNot(0.5));
    await t.pumpAndSettle();
    expect(st.position, closeTo(0.5, 1e-6));
  });
}
