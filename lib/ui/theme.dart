import 'package:material_ui/material_ui.dart';

import 'widgets/motion.dart';

/// Cores do Estilo A ("Energia"), aprovado pelo Kaio.
class AppColors {
  static const bg = Color(0xFF0E0F12);
  static const card = Color(0xFF17181D);
  static const card2 = Color(0xFF26272D);
  static const line = Color(0xFF2A2B31);
  static const accent = Color(0xFFC6F432);
  static const text = Color(0xFFF4F4F5);
  static const muted = Color(0xFFA1A1AA);
  static const muted2 = Color(0xFFD4D4D8);
  static const missBg = Color(0xFF7F1D1D);
  static const missText = Color(0xFFFECACA);
  static const errorBg = Color(0xFF2A1414);
  static const errorTitle = Color(0xFFFCA5A5);
}

/// Espaçamentos e cantos padronizados.
class Gaps {
  static const side = 20.0;
  static const block = 16.0;
  static const cardPad = 16.0;
  static const cardRadius = 20.0;
  static const buttonRadius = 14.0;
  static const minTouch = 44.0;
}

const _body = 'Inter';
const _display = 'SpaceGrotesk';

/// Estilo para títulos e números grandes.
TextStyle display(double size, {FontWeight weight = FontWeight.w700, Color color = AppColors.text}) =>
    TextStyle(fontFamily: _display, fontSize: size, fontWeight: weight, color: color, height: 1.15);

ThemeData buildTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: AppColors.bg,
    surface: AppColors.card,
    onSurface: AppColors.text,
    error: AppColors.errorTitle,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme, fontFamily: _body);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeSlidePageTransitionsBuilder(),
      TargetPlatform.iOS: FadeSlidePageTransitionsBuilder(),
      TargetPlatform.macOS: FadeSlidePageTransitionsBuilder(),
      TargetPlatform.linux: FadeSlidePageTransitionsBuilder(),
      TargetPlatform.windows: FadeSlidePageTransitionsBuilder(),
      TargetPlatform.fuchsia: FadeSlidePageTransitionsBuilder(),
    }),
    textTheme: base.textTheme.apply(fontFamily: _body, bodyColor: AppColors.text, displayColor: AppColors.text),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.bg,
        minimumSize: const Size(Gaps.minTouch, 52),
        textStyle: const TextStyle(fontFamily: _body, fontWeight: FontWeight.w700, fontSize: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gaps.buttonRadius)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size(Gaps.minTouch, 48),
        side: const BorderSide(color: AppColors.accent, width: 2),
        textStyle: const TextStyle(fontFamily: _body, fontWeight: FontWeight.w600, fontSize: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Gaps.buttonRadius)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bg,
      labelStyle: const TextStyle(color: AppColors.muted2),
      hintStyle: const TextStyle(color: AppColors.muted),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.accent, width: 2)),
    ),
    snackBarTheme: const SnackBarThemeData(backgroundColor: AppColors.card2, contentTextStyle: TextStyle(color: AppColors.text)),
  );
}
