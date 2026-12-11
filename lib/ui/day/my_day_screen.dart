import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/day_plan.dart';
import '../theme.dart';
import '../widgets/cards.dart';

IconData eventIcon(EventKind k) => switch (k) {
      EventKind.acordar => Icons.wb_twilight,
      EventKind.preTreino => Icons.bolt_outlined,
      EventKind.treino => Icons.fitness_center,
      EventKind.refeicao => Icons.restaurant_outlined,
      EventKind.suplemento => Icons.medication_outlined,
      EventKind.trabalho => Icons.work_outline,
      EventKind.telas => Icons.phonelink_off_outlined,
      EventKind.dormir => Icons.bedtime_outlined,
    };

/// Linha do tempo do dia (detalhada na Task 13).
class MyDayScreen extends StatelessWidget {
  const MyDayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final events = context.watch<AppState>().today;
    return Scaffold(
      appBar: AppBar(title: const Text('Meu dia'), backgroundColor: AppColors.bg),
      body: ScreenList(children: [
        for (final e in events)
          AppCard(
            child: Row(children: [
              Icon(eventIcon(e.kind), color: AppColors.accent),
              const SizedBox(width: 12),
              Text(formatMinute(e.minute), style: display(18)),
              const SizedBox(width: 12),
              Expanded(child: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          ),
      ]),
    );
  }
}
