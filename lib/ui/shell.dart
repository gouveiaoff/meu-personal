import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import 'onboarding/onboarding_screen.dart';
import 'progress/progress_screen.dart';
import 'today/today_screen.dart';
import 'workout/training_tab.dart';
import 'theme.dart';
import 'widgets/cards.dart';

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
        Shell.dieta => const DietComingSoon(),
        Shell.progresso => const ProgressScreen(),
        _ => _Placeholder(_tabs[i].label),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: [for (var i = 0; i < _tabs.length; i++) _page(i)]),
      bottomNavigationBar: _BottomBar(index: _index, onTap: select),
    );
  }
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
                          Icon(i == index ? _tabs[i].activeIcon : _tabs[i].icon,
                              color: i == index ? AppColors.accent : AppColors.muted, size: 24),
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

/// Dieta e suplementos entram na v2.
class DietComingSoon extends StatelessWidget {
  const DietComingSoon({super.key});

  @override
  Widget build(BuildContext context) => ScreenList(children: [
        const ScreenHeader(eyebrow: 'Dieta e suplementos', title: 'Dieta'),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Eyebrow('Em breve'),
              const SizedBox(height: 8),
              Text('Chega na versão 2', style: display(22)),
              const SizedBox(height: 8),
              const Text(
                'Cardápio por refeição, lista de compras e suplementos com dose e horário. '
                'Enquanto isso: proteína em todas as refeições, 2,5 L de água e creatina 3–5 g todo dia.',
                style: TextStyle(color: AppColors.muted2, height: 1.45),
              ),
            ],
          ),
        ),
      ]);
}

class _Placeholder extends StatelessWidget {
  final String title;
  const _Placeholder(this.title);

  @override
  Widget build(BuildContext context) => ScreenList(children: [ScreenHeader(eyebrow: 'Meu Personal', title: title)]);
}
