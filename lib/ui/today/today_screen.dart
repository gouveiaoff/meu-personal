import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/attendance.dart';
import '../../domain/day_plan.dart';
import '../../domain/phase.dart';
import '../../domain/workout_plan.dart';
import '../day/my_day_screen.dart';
import '../settings/battery_guide.dart';
import '../settings/settings_screen.dart';
import '../shell.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../workout/training_tab.dart';

String greeting(DateTime now) => now.hour < 12
    ? 'Bom dia'
    : now.hour < 18
        ? 'Boa tarde'
        : 'Boa noite';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile!;
    final ph = s.phase;
    final now = s.now;
    return ScreenList(children: [
      Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Meu Personal', style: TextStyle(color: AppColors.muted, fontSize: 13, fontWeight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text('${greeting(now)}, ${p.name.split(' ').first}', style: display(28)),
          ]),
        ),
        Semantics(
          button: true,
          label: 'Ajustes',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
            child: CircleAvatar(
              radius: 22,
              backgroundColor: AppColors.accent,
              child: Text(p.name.isEmpty ? '?' : p.name[0].toUpperCase(), style: display(18, color: AppColors.bg)),
            ),
          ),
        ),
      ]),
      if (s.batteryGuidePending) BatteryGuide(onDone: s.dismissBatteryGuide),
      _PhaseCard(phase: ph, streak: s.streak),
      if (ph.week == 39 && ph.year == 1 && s.cutChoice == CutChoice.undecided) const _CutQuestion(),
      _WorkoutCard(session: s.todaySession, status: s.todayStatus, phase: ph),
      _NextEvent(events: s.today, now: now),
      if (now.weekday == DateTime.monday && !s.weighedToday) const _WeighInCard(),
      AppCard(
        onTap: () => Shell.goTo(context, Shell.mente),
        child: const Row(children: [
          Icon(Icons.self_improvement, color: AppColors.accent),
          SizedBox(width: 12),
          Expanded(child: Text('Como você está agora?', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
          Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      ),
      Row(children: [
        Expanded(
          child: _Shortcut(
            icon: Icons.event_available_outlined,
            label: 'Presença',
            onTap: () => Shell.goTo(context, Shell.progresso),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Shortcut(
            icon: Icons.schedule,
            label: 'Meu dia',
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyDayScreen())),
          ),
        ),
      ]),
    ]);
  }
}

class _PhaseCard extends StatelessWidget {
  final PhaseInfo phase;
  final int streak;
  const _PhaseCard({required this.phase, required this.streak});

  @override
  Widget build(BuildContext context) {
    final yearLabel = phase.year > 1 ? ' · Ano ${phase.year}' : '';
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text('Fase ${phase.phaseNumber} · ${phase.phase.label}$yearLabel',
                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
          ),
          Text('Semana ${phase.week} de 52', style: const TextStyle(color: AppColors.muted2, fontSize: 13)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: phase.week / 52,
            minHeight: 8,
            backgroundColor: AppColors.card2,
            color: AppColors.accent,
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Icon(Icons.local_fire_department, color: AppColors.accent, size: 18),
          const SizedBox(width: 6),
          Text(
            streak == 1 ? 'Sequência: 1 dia sem falhar' : 'Sequência: $streak dias sem falhar',
            style: const TextStyle(color: AppColors.muted2, fontSize: 14),
          ),
        ]),
        if (phase.isDeload || phase.isTechniqueWeek) ...[
          const SizedBox(height: 8),
          Text(
            phase.isDeload
                ? 'Semana leve: cargas menores para o corpo se recuperar e voltar mais forte.'
                : 'Semana de técnica: foco em aprender os movimentos com carga leve.',
            style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
          ),
        ],
      ]),
    );
  }
}

class _WorkoutCard extends StatelessWidget {
  final SessionPlan? session;
  final DayStatus? status;
  final PhaseInfo phase;
  const _WorkoutCard({required this.session, required this.status, required this.phase});

  @override
  Widget build(BuildContext context) {
    final s = session;
    final state = context.read<AppState>();
    if (s == null) {
      return AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Eyebrow('Hoje'),
          const SizedBox(height: 8),
          Text('Dia de descanso', style: display(24)),
          const SizedBox(height: 8),
          const Text(
            'Músculo cresce no descanso. Coma bem, beba água e durma no horário.',
            style: TextStyle(color: AppColors.muted2, height: 1.45),
          ),
        ]),
      );
    }
    final first = s.exercises.isEmpty ? null : s.exercises.first;
    final firstName = first == null ? '' : state.catalog.byId(first.exerciseId).name;
    return AppCard(
      border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Eyebrow('Treino de hoje · ${s.id}'),
        const SizedBox(height: 8),
        Text(s.title, style: display(26)),
        const SizedBox(height: 6),
        Text(
          '${s.exercises.length} exercícios · ~${estimateMinutes(s)} min'
          '${first == null ? '' : ' · $firstName ${first.sets}×${first.repMin}–${first.repMax}'}',
          style: const TextStyle(color: AppColors.muted2, fontSize: 14, height: 1.4),
        ),
        const SizedBox(height: 16),
        if (status == DayStatus.fui)
          const Row(children: [
            Icon(Icons.check_circle, color: AppColors.accent),
            SizedBox(width: 8),
            Text('Treino feito. Mandou bem!', style: TextStyle(fontWeight: FontWeight.w700)),
          ])
        else ...[
          PrimaryButton('Começar treino', icon: Icons.play_arrow_rounded, onPressed: () => openWorkout(context, s)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: TextButton(
                onPressed: () => state.markAttendance(state.todayDate, DayStatus.fui),
                child: const Text('Já fui hoje'),
              ),
            ),
            Expanded(
              child: TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.missText),
                onPressed: () => state.markAttendance(
                    state.todayDate, status == DayStatus.faltei ? null : DayStatus.faltei),
                child: Text(status == DayStatus.faltei ? 'Desfazer falta' : 'Faltei hoje'),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}

class _NextEvent extends StatelessWidget {
  final List<DayEvent> events;
  final DateTime now;
  const _NextEvent({required this.events, required this.now});

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();
    final wake = events.first.minute;
    int rel(int m) => (m - wake + 1440) % 1440;
    final nowRel = rel(now.hour * 60 + now.minute);
    final next = events.where((e) => rel(e.minute) > nowRel).firstOrNull;
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyDayScreen())),
      child: Row(children: [
        Icon(next == null ? Icons.bedtime_outlined : eventIcon(next.kind), color: AppColors.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(next == null ? 'Dia encerrado' : 'Próximo · ${formatMinute(next.minute)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            const SizedBox(height: 2),
            Text(next == null ? 'Boa noite. Amanhã tem mais.' : next.title,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            if (next != null && next.subtitle.isNotEmpty)
              Text(next.subtitle, style: const TextStyle(color: AppColors.muted2, fontSize: 13)),
          ]),
        ),
        const Icon(Icons.chevron_right, color: AppColors.muted),
      ]),
    );
  }
}

class _WeighInCard extends StatefulWidget {
  const _WeighInCard();

  @override
  State<_WeighInCard> createState() => _WeighInCardState();
}

class _WeighInCardState extends State<_WeighInCard> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final v = double.tryParse(_c.text.trim().replaceAll(',', '.'));
    if (v == null || v < 30 || v > 250) {
      setState(() => _error = 'Digite um peso entre 30 e 250 kg.');
      return;
    }
    setState(() => _error = null);
    await context.read<AppState>().addWeighIn(v);
  }

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Pesagem da semana', style: display(20)),
          const SizedBox(height: 6),
          const Text('Em jejum, depois do banheiro. Toda segunda, para ver a tendência.',
              style: TextStyle(color: AppColors.muted2, fontSize: 14, height: 1.4)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextField(
                key: const Key('weigh-in'),
                controller: _c,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                decoration: InputDecoration(labelText: 'Peso', suffixText: 'kg', errorText: _error),
              ),
            ),
            const SizedBox(width: 12),
            FilledButton(onPressed: _save, child: const Text('Salvar')),
          ]),
        ]),
      );
}

class _CutQuestion extends StatelessWidget {
  const _CutQuestion();

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    return AppCard(
      color: AppColors.card2,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Eyebrow('Decisão da semana 39'),
        const SizedBox(height: 8),
        Text('Definir ou seguir crescendo?', style: display(22)),
        const SizedBox(height: 8),
        const Text(
          'Definir: 13 semanas com menos calorias para a barriga trincar e o músculo aparecer. '
          'Crescer: continua ganhando massa até o fim do ano.',
          style: TextStyle(color: AppColors.muted2, height: 1.45),
        ),
        const SizedBox(height: 16),
        PrimaryButton('Quero definir', onPressed: () => s.setCutChoice(CutChoice.definir)),
        const SizedBox(height: 8),
        OutlineButton('Seguir crescendo', onPressed: () => s.setCutChoice(CutChoice.crescer)),
      ]),
    );
  }
}

class _Shortcut extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Shortcut({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );
}
