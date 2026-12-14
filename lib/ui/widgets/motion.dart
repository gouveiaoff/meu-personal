import 'package:material_ui/material_ui.dart';

/// "Reduzir movimento" ligado no celular (ou nos testes): animações viram instantâneas.
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Duração que respeita "reduzir movimento".
Duration motion(BuildContext context, Duration d) => reduceMotion(context) ? Duration.zero : d;

/// Curva padrão das entradas: rápida no começo, suave no fim.
const Curve enterCurve = Curves.easeOutCubic;
