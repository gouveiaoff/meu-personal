import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import 'diet/diet_screen.dart';
import 'mind/mind_screen.dart';
import 'onboarding/onboarding_screen.dart';
import 'progress/progress_screen.dart';
import 'today/today_screen.dart';
import 'workout/training_tab.dart';
import 'theme.dart';
import 'widgets/motion.dart';

/// Abre o questionário sem perfil; senão, as 5 abas.
class RootGate extends StatelessWidget {
  const RootGate({super.key});

  @override
  Widget build(BuildContext context) {
    final hasProfile = context.select<AppState, bool>((s) => s.profile != null);
    return hasProfile ? const Shell() : const OnboardingScreen();
  }
}

class _Tab {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  const _Tab(this.label, this.icon, this.activeIcon);
}

const _tabs = [
  _Tab('Hoje', Icons.home_outlined, Icons.home_rounded),
  _Tab('Treino', Icons.fitness_center_outlined, Icons.fitness_center),
  _Tab('Dieta', Icons.restaurant_outlined, Icons.restaurant),
  _Tab('Mente', Icons.self_improvement_outlined, Icons.self_improvement),
  _Tab('Progresso', Icons.insights_outlined, Icons.insights),
];

class Shell extends StatefulWidget {
  const Shell({super.key});

  /// Troca de aba a partir de qualquer tela (ex.: atalho "Como você está?").
  static void goTo(BuildContext context, int index) => context.findAncestorStateOfType<_ShellState>()?.select(index);

  static const hoje = 0, treino = 1, dieta = 2, mente = 3, progresso = 4;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  void select(int i) => setState(() => _index = i);

  Widget _page(int i) => switch (i) {
    Shell.hoje => const TodayScreen(),
    Shell.treino => const TrainingTab(),
    Shell.dieta => const DietScreen(),
    Shell.mente => const MindScreen(),
    _ => const ProgressScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [for (var i = 0; i < _tabs.length; i++) _TabFade(active: i == _index, child: _page(i))],
      ),
      bottomNavigationBar: _BottomBar(index: _index, onTap: select),
    );
  }
}

/// A aba que entra aparece com um leve movimento; as escondidas ficam pausadas (sem gastar quadros).
class _TabFade extends StatefulWidget {
  final bool active;
  final Widget child;
  const _TabFade({required this.active, required this.child});

  @override
  State<_TabFade> createState() => _TabFadeState();
}

class _TabFadeState extends State<_TabFade> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: enterCurve);
  late final Animation<Offset> _slide = Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(_curve);

  @override
  void didUpdateWidget(_TabFade old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) {
      if (reduceMotion(context)) {
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(
    enabled: widget.active,
    child: FadeTransition(
      opacity: _curve,
      child: SlideTransition(position: _slide, child: widget.child),
    ),
  );
}

class _BottomBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _BottomBar({required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < _tabs.length; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    child: InkWell(
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedScale(
                            scale: i == index ? 1.12 : 1,
                            duration: motion(context, const Duration(milliseconds: 200)),
                            curve: Curves.easeOutBack,
                            child: Icon(
                              i == index ? _tabs[i].activeIcon : _tabs[i].icon,
                              color: i == index ? AppColors.accent : AppColors.muted,
                              size: 24,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _tabs[i].label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                              color: i == index ? AppColors.accent : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
