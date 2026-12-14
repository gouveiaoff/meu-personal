import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/attendance.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../widgets/motion.dart';

const monthNames = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', //
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];
const weekdayNames = ['Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado', 'Domingo'];

String _key(DateTime d) => 'cal-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "E hoje?" + calendário do mês + totais.
class AttendanceView extends StatefulWidget {
  const AttendanceView({super.key});

  @override
  State<AttendanceView> createState() => _AttendanceViewState();
}

class _AttendanceViewState extends State<AttendanceView> {
  late DateTime _month;
  String? _feedback;

  @override
  void initState() {
    super.initState();
    final t = context.read<AppState>().todayDate;
    _month = DateTime(t.year, t.month);
  }

  Future<void> _markToday(DayStatus status) async {
    final s = context.read<AppState>();
    final session = s.todaySession;
    final current = s.todayStatus;
    final next = current == status ? null : status;
    await s.markAttendance(s.todayDate, next);
    if (!mounted) return;
    final first = s.profile!.name.split(' ').first;
    setState(() {
      _feedback = switch (next) {
        DayStatus.faltei =>
          session == null
              ? 'Tudo bem, acontece. Amanhã é um novo dia.'
              : 'Tudo bem, acontece. O Treino ${session.id} passa para amanhã e a semana se ajusta sozinha.',
        DayStatus.fui => 'Boa, $first! Sequência agora em ${s.streak} ${s.streak == 1 ? 'dia' : 'dias'}.',
        null => null,
      };
    });
  }

  Future<void> _editDay(DateTime day) async {
    final s = context.read<AppState>();
    final result = await showModalBottomSheet<(DayStatus?,)>(
      context: context,
      backgroundColor: AppColors.card,
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gaps.side, 20, Gaps.side, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${weekdayNames[day.weekday - 1]}, ${day.day} de ${monthNames[day.month - 1].toLowerCase()}',
                style: display(20),
              ),
              const SizedBox(height: 16),
              PrimaryButton('Fui treinar', onPressed: () => Navigator.of(c).pop((DayStatus.fui,))),
              const SizedBox(height: 8),
              OutlineButton('Faltei', onPressed: () => Navigator.of(c).pop((DayStatus.faltei,))),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(onPressed: () => Navigator.of(c).pop((null,)), child: const Text('Limpar marcação')),
              ),
            ],
          ),
        ),
      ),
    );
    if (result != null) await s.markAttendance(day, result.$1);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = s.todayDate;
    final session = s.todaySession;
    final status = s.todayStatus;
    final stats = monthStats(s.marks, _month.year, _month.month);
    final start = s.profile?.startDate;
    final firstMonth = DateTime(today.year, today.month - 3);
    final canBack = _month.isAfter(firstMonth) && (start == null || _month.isAfter(DateTime(start.year, start.month)));
    final canForward = _month.isBefore(DateTime(today.year, today.month));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('E hoje, ${s.profile!.name.split(' ').first}?', style: display(22)),
              const SizedBox(height: 4),
              Text(
                '${weekdayNames[today.weekday - 1]}, ${today.day} de ${monthNames[today.month - 1].toLowerCase()}'
                '${session == null ? ' · descanso' : ' · Treino ${session.id} · ${session.title}'}',
                style: const TextStyle(color: AppColors.muted2, fontSize: 14),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MarkButton(
                      key: const Key('mark-fui'),
                      label: 'Fui treinar',
                      icon: Icons.check_rounded,
                      selected: status == DayStatus.fui,
                      bg: AppColors.accent,
                      fg: AppColors.bg,
                      onTap: () => _markToday(DayStatus.fui),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _MarkButton(
                      key: const Key('mark-faltei'),
                      label: 'Faltei',
                      icon: Icons.close_rounded,
                      selected: status == DayStatus.faltei,
                      bg: AppColors.missBg,
                      fg: AppColors.missText,
                      onTap: () => _markToday(DayStatus.faltei),
                    ),
                  ),
                ],
              ),
              if (_feedback != null) ...[
                const SizedBox(height: 12),
                Text(_feedback!, style: const TextStyle(color: AppColors.muted2, height: 1.45)),
              ],
            ],
          ),
        ),
        const SizedBox(height: Gaps.block),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Mês anterior',
                    onPressed: canBack ? () => setState(() => _month = DateTime(_month.year, _month.month - 1)) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text('${monthNames[_month.month - 1]} ${_month.year}', style: display(18)),
                        const Text(
                          'toque num dia para corrigir',
                          style: TextStyle(color: AppColors.muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Próximo mês',
                    onPressed: canForward
                        ? () => setState(() => _month = DateTime(_month.year, _month.month + 1))
                        : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _MonthGrid(month: _month, onTapDay: _editDay),
              const SizedBox(height: 12),
              const Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _Legend(color: AppColors.accent, label: 'Fui'),
                  _Legend(color: AppColors.missBg, label: 'Faltei'),
                  _Legend(color: AppColors.card2, label: 'Descanso'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: Gaps.block),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _Stat(key: const Key('stat-fui'), value: '${stats.fui}', label: 'treinos'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(key: const Key('stat-faltei'), value: '${stats.faltei}', label: 'faltas'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(key: const Key('stat-freq'), value: '${stats.frequencyPercent}%', label: 'frequência'),
            ),
          ],
        ),
      ],
    );
  }
}

class _MarkButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
  const _MarkButton({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Pop(
    trigger: selected,
    child: Material(
      color: selected ? bg : AppColors.card2,
      borderRadius: BorderRadius.circular(Gaps.buttonRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(Gaps.buttonRadius),
        onTap: onTap,
        child: Container(
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Gaps.buttonRadius),
            border: Border.all(color: selected ? bg : AppColors.line, width: 2),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: selected ? fg : AppColors.muted2, size: 20),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(color: selected ? fg : AppColors.text, fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final ValueChanged<DateTime> onTapDay;
  const _MonthGrid({required this.month, required this.onTapDay});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final today = s.todayDate;
    final start = s.profile?.startDate;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = DateTime(month.year, month.month, 1).weekday % 7; // domingo primeiro
    final cells = <Widget>[
      for (final l in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
        Center(
          child: Text(
            l,
            style: const TextStyle(color: AppColors.muted, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
      for (var i = 0; i < lead; i++) const SizedBox(),
      for (var d = 1; d <= days; d++) _cell(s, DateTime(month.year, month.month, d), today, start),
    ];
    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      children: cells,
    );
  }

  Widget _cell(AppState s, DateTime date, DateTime today, DateTime? start) {
    final status = s.marks[date];
    final future = date.isAfter(today);
    final beforeStart = start != null && date.isBefore(DateTime(start.year, start.month, start.day));
    final isRest = !future && !beforeStart && status == null && s.dayEntry(date)?.sessionId == null;
    var bg = const Color(0xFF1C1D22);
    var fg = const Color(0xFF71717A);
    if (status == DayStatus.fui) {
      bg = AppColors.accent;
      fg = AppColors.bg;
    } else if (status == DayStatus.faltei) {
      bg = AppColors.missBg;
      fg = AppColors.missText;
    } else if (isRest) {
      bg = AppColors.card2;
      fg = AppColors.muted;
    }
    final isToday = date == today;
    return Semantics(
      button: !future,
      label: '${date.day}',
      child: GestureDetector(
        onTap: future ? null : () => onTapDay(date),
        child: DecoratedBox(
          key: Key(_key(date)),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: isToday && status == null ? Border.all(color: AppColors.accent, width: 2) : null,
          ),
          child: Center(
            child: Text(
              '${date.day}',
              style: TextStyle(
                color: isToday && status == null ? AppColors.text : fg,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: AppColors.muted2, fontSize: 13)),
    ],
  );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({super.key, required this.value, required this.label});

  /// Números sobem até o valor ("94%" conta de 0 a 94).
  static Widget _value(String v) {
    final m = RegExp(r'^(\d+)(.*)$').firstMatch(v);
    final style = display(26, color: AppColors.accent);
    if (m == null) return Text(v, style: style);
    return CountUp(int.parse(m.group(1)!), format: (n) => '$n${m.group(2)}', style: style);
  }

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _value(value),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ],
    ),
  );
}
