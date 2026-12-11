import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/attendance.dart';
import '../../domain/exercise.dart';
import '../../domain/mood.dart';
import '../../domain/progression.dart';
import '../../domain/workout_plan.dart';
import '../exercise/exercise_detail_screen.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'rest_timer.dart';

class _SetDone {
  final int reps;
  final double load;
  const _SetDone(this.reps, this.load);
}

/// Treino em andamento: séries, cargas, descanso e progressão.
class WorkoutScreen extends StatefulWidget {
  final SessionPlan session;
  const WorkoutScreen({super.key, required this.session});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  late final AppState _app = context.read<AppState>();
  late final List<PlannedExercise> _plans = [...widget.session.exercises];
  late final List<TextEditingController> _loads = [for (final _ in _plans) TextEditingController()];
  late final List<bool> _hasSavedLoad = [for (final _ in _plans) false];
  late final List<List<_SetDone?>> _done = [for (final p in _plans) List<_SetDone?>.filled(p.sets, null)];
  late final List<String?> _messages = [for (final _ in _plans) null];
  late final List<bool> _completed = [for (final _ in _plans) false];
  int? _rest;
  int _restRun = 0;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    for (var i = 0; i < _plans.length; i++) {
      _loadSaved(i);
    }
  }

  @override
  void dispose() {
    for (final c in _loads) {
      c.dispose();
    }
    super.dispose();
  }

  Exercise _ex(int i) => _app.catalog.byId(_plans[i].exerciseId);

  bool _bodyweight(int i) => _ex(i).equipment == Equipment.pesoCorporal;

  Future<void> _loadSaved(int i) async {
    final id = _plans[i].exerciseId;
    final saved = await _app.repo.loadState(id);
    if (!mounted || _plans[i].exerciseId != id) return;
    setState(() {
      _hasSavedLoad[i] = saved != null;
      _loads[i].text = saved == null ? (_bodyweight(i) ? '0' : '') : fmtKg(saved.$1);
    });
  }

  void _snack(String text) =>
      ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(text)));

  void _startRest(int e, int s) {
    final lastSetOfWorkout = e == _plans.length - 1 && s == _plans[e].sets - 1;
    setState(() {
      _rest = lastSetOfWorkout ? null : _plans[e].restSeconds;
      _restRun++;
    });
  }

  void _tapSet(int e, int s) {
    if (_completed[e] || _done[e][s] != null) return;
    final text = _loads[e].text.trim();
    final load = text.isEmpty && _bodyweight(e) ? 0.0 : parseLoad(text);
    if (load == null) {
      _snack('Digite a carga do ${_ex(e).name} primeiro.');
      return;
    }
    final err = validateSetInput(reps: '${_plans[e].repMax}', load: text.isEmpty ? '0' : text);
    if (err != null) {
      _snack(err);
      return;
    }
    _mark(e, s, _SetDone(_plans[e].repMax, load));
  }

  void _mark(int e, int s, _SetDone value) {
    final wasDone = _done[e][s] != null;
    setState(() => _done[e][s] = value);
    if (!wasDone) _startRest(e, s);
    if (_done[e].every((d) => d != null)) _complete(e);
  }

  Future<void> _editSet(int e, int s) async {
    if (_completed[e]) {
      _snack('Este exercício já foi salvo.');
      return;
    }
    final current = _done[e][s];
    final result = await showDialog<_SetDone>(
      context: context,
      builder: (_) => _EditSetDialog(
        title: 'Série ${s + 1} · ${_ex(e).name}',
        reps: '${current?.reps ?? _plans[e].repMax}',
        load: current != null ? fmtKg(current.load) : _loads[e].text,
      ),
    );
    if (result != null && mounted) _mark(e, s, result);
  }

  Future<void> _complete(int e) async {
    if (_completed[e]) return;
    _completed[e] = true;
    final plan = _plans[e];
    final sets = _done[e].cast<_SetDone>();
    for (var i = 0; i < sets.length; i++) {
      await _app.finishSet(exerciseId: plan.exerciseId, setIndex: i, loadKg: sets[i].load, reps: sets[i].reps);
    }
    final d = await _app.finishExercise(plan);
    if (!mounted) return;
    final bw = _bodyweight(e) && d.loadKg == 0;
    setState(() {
      _messages[e] = d.increased
          ? 'Na próxima eu subo para ${fmtKg(d.loadKg)} kg. Mandou bem!'
          : d.decreased
              ? 'Na próxima eu baixo para ${fmtKg(d.loadKg)} kg para você pegar o ritmo de novo.'
              : bw
                  ? 'Na próxima, tente ${plan.repMax} repetições em todas as séries.'
                  : 'Na próxima fica em ${fmtKg(d.loadKg)} kg. Tente ${plan.repMax} em todas as séries.';
    });
  }

  Future<void> _swap(int e) async {
    if (_done[e].any((d) => d != null)) {
      _snack('Troque antes de começar as séries.');
      return;
    }
    final options = [for (final id in _ex(e).equivalents) _app.catalog.byId(id)];
    if (options.isEmpty) {
      _snack('Sem troca disponível para este exercício.');
      return;
    }
    final pick = await showModalBottomSheet<Exercise>(
      context: context,
      backgroundColor: AppColors.card,
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.symmetric(vertical: 16), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(Gaps.side, 0, Gaps.side, 8),
            child: Text('Trocar ${_ex(e).name} por', style: display(18)),
          ),
          for (final o in options)
            ListTile(
              minTileHeight: 56,
              title: Text(o.name),
              subtitle: Text('${o.primary.label} · ${o.equipment.label}', style: const TextStyle(color: AppColors.muted)),
              onTap: () => Navigator.of(c).pop(o),
            ),
        ]),
      ),
    );
    if (pick == null || !mounted) return;
    final p = _plans[e];
    setState(() {
      _plans[e] = PlannedExercise(exerciseId: pick.id, sets: p.sets, repMin: p.repMin, repMax: p.repMax, restSeconds: p.restSeconds);
      _loads[e].text = '';
    });
    _loadSaved(e);
  }

  Future<void> _finishWorkout() async {
    setState(() => _finishing = true);
    await _app.markAttendance(_app.todayDate, DayStatus.fui);
    if (!mounted) return;
    final mood = await showModalBottomSheet<MoodLevel>(
      context: context,
      backgroundColor: AppColors.card,
      builder: (c) => const _MoodSheet(),
    );
    if (mood != null) await _app.addMood(mood);
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final doneCount = _completed.where((c) => c).length;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: Text('Treino ${s.id} · ${s.title}'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 24),
        children: [
          Text('$doneCount de ${_plans.length} exercícios', style: const TextStyle(color: AppColors.muted2)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _plans.isEmpty ? 0 : doneCount / _plans.length,
              minHeight: 6,
              backgroundColor: AppColors.card2,
              color: AppColors.accent,
            ),
          ),
          for (var e = 0; e < _plans.length; e++) ...[
            const SizedBox(height: Gaps.block),
            _exerciseCard(e),
          ],
          const SizedBox(height: 24),
          PrimaryButton('Terminar treino', icon: Icons.flag_rounded, onPressed: _finishing ? null : _finishWorkout),
        ],
      ),
      bottomNavigationBar: _rest == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 12),
                child: RestTimerBar(
                  key: ValueKey(_restRun),
                  seconds: _rest!,
                  onFinished: () => setState(() => _rest = null),
                ),
              ),
            ),
    );
  }

  Widget _exerciseCard(int e) {
    final plan = _plans[e];
    final ex = _ex(e);
    final noLoad = !_hasSavedLoad[e] && !_bodyweight(e);
    return AppCard(
      border: _completed[e] ? Border.all(color: AppColors.accent, width: 2) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 56,
              height: 56,
              color: Colors.white,
              child: ex.images.isEmpty ? null : ExerciseImage(ex.images.last, height: 56),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(ex.name, style: display(18)),
              const SizedBox(height: 4),
              Text('${plan.sets} × ${plan.repMin}–${plan.repMax} · descanso ${formatRest(plan.restSeconds)}',
                  style: const TextStyle(color: AppColors.muted2, fontSize: 13)),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 4, children: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => ExerciseDetailScreen(exercise: ex, plan: plan, loadKg: parseLoad(_loads[e].text)))),
            icon: const Icon(Icons.menu_book_outlined, size: 18),
            label: const Text('Como usar'),
          ),
          TextButton.icon(
            onPressed: _completed[e] ? null : () => _swap(e),
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: const Text('Trocar exercício'),
          ),
        ]),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          SizedBox(
            width: 130,
            child: TextField(
              key: Key('load-$e'),
              controller: _loads[e],
              enabled: !_completed[e],
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Carga', suffixText: 'kg', isDense: true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              noLoad
                  ? 'Escolha uma carga em que faça ${plan.repMax} com 2 sobrando'
                  : _bodyweight(e)
                      ? 'Peso do corpo. Pode somar carga se ficar fácil.'
                      : 'Toque na série ao terminar. Segure para corrigir.',
              style: TextStyle(color: noLoad ? AppColors.accent : AppColors.muted, fontSize: 13, height: 1.35),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        for (var s = 0; s < plan.sets; s++) _setRow(e, s),
        if (_messages[e] != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.card2, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              const Icon(Icons.trending_up, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(child: Text(_messages[e]!, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4))),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _setRow(int e, int s) {
    final d = _done[e][s];
    final plan = _plans[e];
    final loadText = d != null ? fmtKg(d.load) : (_loads[e].text.isEmpty ? '—' : _loads[e].text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: d != null ? AppColors.card2 : AppColors.bg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: Key('set-$e-$s'),
          borderRadius: BorderRadius.circular(12),
          onTap: () => _tapSet(e, s),
          onLongPress: () => _editSet(e, s),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: d != null ? AppColors.accent : AppColors.line),
            ),
            child: Row(children: [
              SizedBox(width: 64, child: Text('Série ${s + 1}', style: const TextStyle(color: AppColors.muted))),
              Expanded(
                child: Text(
                  '${d?.reps ?? plan.repMax} reps × $loadText kg',
                  style: TextStyle(fontWeight: FontWeight.w600, color: d != null ? AppColors.text : AppColors.muted2),
                ),
              ),
              Icon(d != null ? Icons.check_circle : Icons.radio_button_unchecked,
                  color: d != null ? AppColors.accent : AppColors.line),
            ]),
          ),
        ),
      ),
    );
  }
}

class _EditSetDialog extends StatefulWidget {
  final String title;
  final String reps;
  final String load;
  const _EditSetDialog({required this.title, required this.reps, required this.load});

  @override
  State<_EditSetDialog> createState() => _EditSetDialogState();
}

class _EditSetDialogState extends State<_EditSetDialog> {
  late final _reps = TextEditingController(text: widget.reps);
  late final _load = TextEditingController(text: widget.load);
  String? _error;

  @override
  void dispose() {
    _reps.dispose();
    _load.dispose();
    super.dispose();
  }

  void _save() {
    final err = validateSetInput(reps: _reps.text, load: _load.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.of(context).pop(_SetDone(int.parse(_reps.text.trim()), parseLoad(_load.text)!));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: AppColors.card,
        title: Text(widget.title, style: display(18)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            key: const Key('edit-reps'),
            controller: _reps,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Repetições'),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('edit-load'),
            controller: _load,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            decoration: const InputDecoration(labelText: 'Carga', suffixText: 'kg'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.errorTitle)),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
          FilledButton(onPressed: _save, child: const Text('Salvar')),
        ],
      );
}

class _MoodSheet extends StatelessWidget {
  const _MoodSheet();

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gaps.side, 20, Gaps.side, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Treino feito! 💪', style: display(22)),
            const SizedBox(height: 6),
            const Text('Como você está agora?', style: TextStyle(color: AppColors.muted2, fontSize: 15)),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final m in MoodLevel.values) AppChip(label: m.label, onTap: () => Navigator.of(context).pop(m)),
            ]),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Agora não')),
            ),
          ]),
        ),
      );
}
