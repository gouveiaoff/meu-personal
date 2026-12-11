import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/attendance.dart';
import '../../domain/workout_plan.dart';
import '../exercise/library_screen.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'workout_screen.dart';

const _weekdayShort = ['Seg', 'Ter', 'Qua', 'Qui', 'Sex', 'Sáb', 'Dom'];

void openWorkout(BuildContext context, SessionPlan s) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WorkoutScreen(session: s)));

/// Aba Treino: treino de hoje, a semana, todos os treinos e a biblioteca.
class TrainingTab extends StatelessWidget {
  const TrainingTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = s.todaySession;
    return ScreenList(children: [
      ScreenHeader(eyebrow: 'Fase ${s.phase.phaseNumber} · ${s.phase.phase.label}', title: 'Treino'),
      if (today != null)
        AppCard(
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow('Hoje · Treino ${today.id}'),
            const SizedBox(height: 8),
            Text(today.title, style: display(24)),
            const SizedBox(height: 6),
            Text('${today.exercises.length} exercícios · ~${estimateMinutes(today)} min',
                style: const TextStyle(color: AppColors.muted2)),
            const SizedBox(height: 16),
            PrimaryButton(
              s.todayStatus == DayStatus.fui ? 'Treinar de novo' : 'Começar treino',
              icon: Icons.play_arrow_rounded,
              onPressed: () => openWorkout(context, today),
            ),
          ]),
        )
      else
        const AppCard(
          child: Text('Hoje é dia de descanso. Se quiser treinar mesmo assim, escolha um treino abaixo.',
              style: TextStyle(color: AppColors.muted2, height: 1.45)),
        ),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Sua semana', style: display(18)),
          const SizedBox(height: 12),
          for (final d in s.thisWeek) _weekRow(s, d),
        ]),
      ),
      Text('Todos os treinos', style: display(18)),
      for (final plan in s.sessions)
        AppCard(
          onTap: () => openWorkout(context, plan),
          child: Row(children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.card2,
              child: Text(plan.id, style: display(16, color: AppColors.accent)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(plan.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 2),
                Text(plan.muscles.map((m) => m.label).join(' · '),
                    style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ]),
        ),
      AppCard(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LibraryScreen())),
        child: const Row(children: [
          Icon(Icons.menu_book_outlined, color: AppColors.accent),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Biblioteca de exercícios', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              SizedBox(height: 2),
              Text('Como usar cada máquina, com fotos', style: TextStyle(color: AppColors.muted, fontSize: 13)),
            ]),
          ),
          Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      ),
    ]);
  }

  Widget _weekRow(AppState s, ScheduledDay d) {
    final isToday = d.date == s.todayDate;
    final session = s.sessionById(d.sessionId);
    final status = s.marks[d.date];
    final (label, color) = switch (status) {
      DayStatus.fui => ('Fui', AppColors.accent),
      DayStatus.faltei => ('Faltei', AppColors.missText),
      null => (session == null ? 'Descanso' : (d.date.isBefore(s.todayDate) ? 'Sem marcar' : ''), AppColors.muted),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(
          width: 44,
          child: Text(_weekdayShort[d.date.weekday - 1],
              style: TextStyle(fontWeight: isToday ? FontWeight.w800 : FontWeight.w500, color: isToday ? AppColors.accent : AppColors.muted2)),
        ),
        Expanded(
          child: Text(session == null ? '—' : '${session.id} · ${session.title}',
              style: TextStyle(color: session == null ? AppColors.muted : AppColors.text)),
        ),
        Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
      ]),
    );
  }
}
