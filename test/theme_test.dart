import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meu_personal/ui/theme.dart';

void main() {
  test('fundo escuro do Estilo A', () {
    expect(buildTheme().scaffoldBackgroundColor, const Color(0xFF0E0F12));
  });

  test('cor de destaque verde-limão', () {
    expect(buildTheme().colorScheme.primary, const Color(0xFFC6F432));
  });

  test('títulos usam Space Grotesk', () {
    expect(display(28).fontFamily, 'SpaceGrotesk');
    expect(display(28).fontSize, 28);
  });

  test('texto padrão usa Inter', () {
    expect(buildTheme().textTheme.bodyMedium?.fontFamily, 'Inter');
  });

  test('fontes só com as letras latinas: cada uma com menos de 120 KB', () {
    for (final f in Directory('assets/fonts').listSync().whereType<File>()) {
      expect(f.lengthSync(), lessThan(120 * 1024), reason: f.path);
    }
  });
}
