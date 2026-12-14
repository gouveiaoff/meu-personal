import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../platform/web_bridge.dart';
import '../../domain/day_plan.dart';
import '../../domain/notifications_plan.dart';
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

/// Horários de academia oferecidos: 05:00 a 08:00, de 15 em 15 min.
final gymOptions = [for (var m = 300; m <= 480; m += 15) m];

/// Meu dia: horário da academia, sono, linha do tempo e lembretes.
class MyDayScreen extends StatefulWidget {
  const MyDayScreen({super.key});

  @override
  State<MyDayScreen> createState() => _MyDayScreenState();
}

class _MyDayScreenState extends State<MyDayScreen> {
  String? _error;
  late final ScrollController _chips;

  @override
  void initState() {
    super.initState();
    // Abre a lista de horários já mostrando o escolhido (cada chip tem ~90 px).
    final gym = context.read<AppState>().profile!.gymMinute;
    final index = ({...gymOptions, gym}.toList()..sort()).indexOf(gym);
    _chips = ScrollController(initialScrollOffset: (index * 90.0 - 120).clamp(0, double.infinity));
  }

  @override
  void dispose() {
    _chips.dispose();
    super.dispose();
  }

  Future<void> _pickGym(int minute) async {
    final s = context.read<AppState>();
    final p = s.profile!;
    final err = validateSchedule(gymMinute: minute, sessionMinutes: p.sessionMinutes, workMinute: p.workMinute);
    setState(() => _error = err);
    if (err != null) return;
    await s.saveProfile(p.copyWith(gymMinute: minute));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final p = s.profile!;
    final wake = wakeMinute(p);
    final sleep = sleepMinute(p);
    final options = {...gymOptions, p.gymMinute}.toList()..sort();
    final prefs = s.notificationPrefs;
    return Scaffold(
      appBar: AppBar(title: const Text('Meu dia'), backgroundColor: AppColors.bg),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gaps.side),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Seu dia, ${p.name.split(' ').first}', style: display(26)),
              const SizedBox(height: 16),
              Row(children: [
                const Expanded(child: Text('Que horas vai à academia?', style: TextStyle(fontWeight: FontWeight.w600))),
                Text('trabalho às ${formatMinute(p.workMinute)}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              ]),
              const SizedBox(height: 10),
            ]),
          ),
          SizedBox(
            height: Gaps.minTouch,
            child: ListView.separated(
              key: const Key('gym-options'),
              controller: _chips,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: Gaps.side),
              itemCount: options.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => AppChip(
                key: Key('gym-${options[i]}'),
                label: formatMinute(options[i]),
                selected: options[i] == p.gymMinute,
                onTap: () => _pickGym(options[i]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(Gaps.side, Gaps.block, Gaps.side, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_error != null) ...[
                AppCard(color: AppColors.errorBg, child: Text(_error!, style: const TextStyle(color: AppColors.errorTitle, height: 1.45))),
                const SizedBox(height: Gaps.block),
              ],
              Row(children: [
                Expanded(child: _BigTime(key: const Key('wake-time'), label: 'Acordar', time: formatMinute(wake), icon: Icons.wb_twilight)),
                const SizedBox(width: 12),
                Expanded(child: _BigTime(key: const Key('sleep-time'), label: 'Dormir', time: formatMinute(sleep), icon: Icons.bedtime_outlined)),
              ]),
              const SizedBox(height: 10),
              const Text('8 horas de sono. É no sono que o músculo cresce, então o app protege esse horário.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
              const SizedBox(height: 24),
              Text('Linha do tempo de hoje', style: display(18)),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: Gaps.cardPad, vertical: 8),
                child: Column(children: [
                  for (final e in s.today) _timelineRow(e),
                ]),
              ),
              const SizedBox(height: 24),
              Text(s.calendarReminders ? 'Lembretes' : 'Notificações', style: display(18)),
              const SizedBox(height: 4),
              Text(
                  s.calendarReminders
                      ? 'No iPhone os avisos vão pelo Calendário. Escolha quais quer e toque em "Adicionar ao Calendário".'
                      : 'Funcionam sem internet e você escolhe quais quer receber.',
                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 12),
              AppCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  _toggle('acordar', 'Acordar', 'No horário de acordar', prefs.acordar, (v) => prefs.copyWith(acordar: v)),
                  _toggle('treino', 'Treino', '15 min antes', prefs.treino, (v) => prefs.copyWith(treino: v)),
                  _toggle('refeicoes', 'Refeições', 'Na hora de cada refeição', prefs.refeicoes, (v) => prefs.copyWith(refeicoes: v)),
                  _toggle('suplementos', 'Suplementos', 'Os que você marcou na Dieta', prefs.suplementos, (v) => prefs.copyWith(suplementos: v)),
                  _toggle('dormir', 'Dormir', '30 min antes, para largar o celular', prefs.dormir, (v) => prefs.copyWith(dormir: v)),
                  _toggle('humor', 'Como você está', 'Todo dia às 20:00', prefs.humor, (v) => prefs.copyWith(humor: v)),
                  _toggle('pesagem', 'Pesagem', 'Segunda, ao acordar', prefs.pesagem, (v) => prefs.copyWith(pesagem: v)),
                  _toggle('foto', 'Foto do mês', 'Dia ${s.photoDay ?? 1} de cada mês, ao acordar', prefs.foto, (v) => prefs.copyWith(foto: v)),
                ]),
              ),
              if (s.calendarReminders) ...[
                const SizedBox(height: 12),
                PrimaryButton('Adicionar ao Calendário', icon: Icons.event_available_outlined, onPressed: () {
                  openFile(name: 'meu-personal.ics', mime: 'text/calendar', content: s.calendarIcs(), download: false);
                }),
                const SizedBox(height: 8),
                const Text(
                  'O iPhone mostra os lembretes e pergunta se quer adicionar: toque em "Adicionar Todos". '
                  'Mudou um horário? Apague os eventos antigos do Meu Personal no Calendário e toque de novo.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4),
                ),
              ],
              if (s.notifications != null) ...[
                const SizedBox(height: 12),
                OutlineButton('Permitir notificações', icon: Icons.notifications_active_outlined, onPressed: () async {
                  await s.notifications!.requestPermissions();
                  await s.notifications!.requestExactAlarms();
                  await s.rescheduleNotifications();
                }),
              ],
            ]),
          ),
        ],
      ),
    );
  }

  Widget _toggle(String id, String title, String subtitle, bool value, NotificationPrefs Function(bool) change) =>
      SwitchListTile(
        key: Key('notif-$id'),
        value: value,
        onChanged: (v) => context.read<AppState>().setNotificationPrefs(change(v)),
        activeThumbColor: AppColors.bg,
        activeTrackColor: AppColors.accent,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
      );

  Widget _timelineRow(DayEvent e) {
    final strong = e.kind == EventKind.acordar || e.kind == EventKind.treino || e.kind == EventKind.dormir;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 56,
          child: Text(formatMinute(e.minute),
              style: display(15, color: strong ? AppColors.accent : AppColors.muted2, weight: FontWeight.w700)),
        ),
        Icon(eventIcon(e.kind), size: 20, color: strong ? AppColors.accent : AppColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.title, style: TextStyle(fontWeight: strong ? FontWeight.w700 : FontWeight.w600)),
            if (e.subtitle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(e.subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13, height: 1.35)),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _BigTime extends StatelessWidget {
  final String label;
  final String time;
  final IconData icon;
  const _BigTime({super.key, required this.label, required this.time, required this.icon});

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, size: 18, color: AppColors.accent),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(color: AppColors.muted2, fontSize: 13)),
          ]),
          const SizedBox(height: 6),
          Text(time, style: display(30)),
        ]),
      );
}
