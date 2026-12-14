import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'motion.dart';

/// Cartão padrão do Estilo A.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final VoidCallback? onTap;
  final BoxBorder? border;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Gaps.cardPad),
    this.color = AppColors.card,
    this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(Gaps.cardRadius);
    final card = Material(
      color: color,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(borderRadius: radius, border: border),
          padding: padding,
          child: child,
        ),
      ),
    );
    return onTap == null ? card : Pressable(child: card);
  }
}

/// Rótulo pequeno em caixa alta (ex.: "FRASE DO DIA").
class Eyebrow extends StatelessWidget {
  final String text;
  final Color color;
  const Eyebrow(this.text, {super.key, this.color = AppColors.accent});

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.2),
  );
}

/// Chip arredondado; selecionado fica com borda verde.
class AppChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;

  const AppChip({super.key, required this.label, this.selected = false, this.onTap, this.leading});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Pop(
        trigger: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(99),
          onTap: onTap,
          child: AnimatedContainer(
            duration: motion(context, const Duration(milliseconds: 180)),
            constraints: const BoxConstraints(minHeight: Gaps.minTouch),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? AppColors.card2 : Colors.transparent,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: selected ? AppColors.accent : AppColors.line, width: 2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 8)],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? AppColors.text : AppColors.muted2,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão principal (verde, largura total).
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const PrimaryButton(this.label, {super.key, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) => Pressable(
    enabled: onPressed != null,
    child: SizedBox(
      width: double.infinity,
      child: icon == null
          ? FilledButton(onPressed: onPressed, child: Text(label))
          : FilledButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label)),
    ),
  );
}

/// Botão com contorno verde, largura total.
class OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  const OutlineButton(this.label, {super.key, this.onPressed, this.icon});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: icon == null
        ? OutlinedButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label)),
  );
}

/// Cabeçalho de tela: rótulo pequeno + título grande.
class ScreenHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final Widget? trailing;
  const ScreenHeader({super.key, required this.eyebrow, required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: const TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(title, style: display(28)),
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

/// Página rolável com as margens padrão. Mantém todos os cartões vivos
/// (respiração, diário e campos não se perdem ao rolar).
class ScreenList extends StatelessWidget {
  final List<Widget> children;
  const ScreenList({super.key, required this.children});

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(Gaps.side, 16, Gaps.side, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(height: Gaps.block),
            Entrance(index: i, child: children[i]),
          ],
        ],
      ),
    ),
  );
}
