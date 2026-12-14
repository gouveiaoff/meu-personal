import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/exercise.dart';
import '../../domain/workout_plan.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../workout/rest_timer.dart';

String fmtKg(double kg) => (kg == kg.roundToDouble() ? kg.toInt().toString() : kg.toStringAsFixed(1)).replaceAll('.', ',');

/// Foto do exercício com fallback se a imagem não carregar.
class ExerciseImage extends StatelessWidget {
  final String path;
  final double? height;
  const ExerciseImage(this.path, {super.key, this.height});

  @override
  Widget build(BuildContext context) => Image.asset(
        path,
        height: height,
        // Miniatura: decodifica só o tamanho que aparece (menos memória, lista mais lisa).
        cacheHeight: height == null ? null : (height! * MediaQuery.devicePixelRatioOf(context)).round(),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          height: height,
          color: AppColors.card2,
          alignment: Alignment.center,
          child: const Icon(Icons.fitness_center, color: AppColors.muted),
        ),
      );
}

/// "Como usar": fotos, séries, ajuste, passo a passo e erros comuns.
class ExerciseDetailScreen extends StatefulWidget {
  final Exercise exercise;
  final PlannedExercise? plan;
  final double? loadKg;
  const ExerciseDetailScreen({super.key, required this.exercise, this.plan, this.loadKg});

  @override
  State<ExerciseDetailScreen> createState() => _ExerciseDetailScreenState();
}

class _ExerciseDetailScreenState extends State<ExerciseDetailScreen> {
  int _photo = 0;

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final plan = widget.plan;
    final catalog = context.read<AppState>().catalog;
    final equivalents = [for (final id in e.equivalents) catalog.byId(id)];
    return Scaffold(
      appBar: AppBar(title: Text(e.name), backgroundColor: AppColors.bg),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Gaps.cardRadius),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Container(
                color: Colors.white,
                child: e.images.isEmpty ? const SizedBox() : ExerciseImage(e.images[_photo.clamp(0, e.images.length - 1)]),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: AppChip(label: 'Embaixo', selected: _photo == 0, onTap: () => setState(() => _photo = 0))),
            const SizedBox(width: 8),
            Expanded(child: AppChip(label: 'Em cima', selected: _photo == 1, onTap: () => setState(() => _photo = 1))),
          ]),
          const SizedBox(height: Gaps.block),
          Text(e.name, style: display(26)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            _tag(e.primary.label, strong: true),
            for (final m in e.secondary) _tag(m.label),
            _tag(e.equipment.label),
          ]),
          if (plan != null) ...[
            const SizedBox(height: Gaps.block),
            AppCard(
              child: Row(children: [
                _stat('Séries', '${plan.sets} × ${plan.repMin}–${plan.repMax}'),
                _stat('Descanso', formatRest(plan.restSeconds)),
                if (widget.loadKg != null && widget.loadKg! > 0) _stat('Carga', '${fmtKg(widget.loadKg!)} kg'),
              ]),
            ),
          ],
          _section('Ajuste da máquina e posição'),
          Text(e.setup, style: const TextStyle(color: AppColors.muted2, height: 1.5, fontSize: 15)),
          _section('Passo a passo'),
          for (var i = 0; i < e.steps.length; i++)
            Padding(
              key: Key('step-$i'),
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: AppColors.accent,
                  child: Text('${i + 1}', style: const TextStyle(color: AppColors.bg, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(e.steps[i], style: const TextStyle(height: 1.5, fontSize: 15))),
              ]),
            ),
          _section('Erros comuns'),
          for (final m in e.mistakes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.close_rounded, color: AppColors.errorTitle, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(m, style: const TextStyle(color: AppColors.muted2, height: 1.5, fontSize: 15))),
              ]),
            ),
          if (equivalents.isNotEmpty) ...[
            _section('Pode trocar por'),
            Text(equivalents.map((x) => x.name).join(' · '), style: const TextStyle(color: AppColors.muted2, height: 1.5)),
          ],
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(title, style: display(18)),
      );

  Widget _tag(String label, {bool strong = false}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: strong ? AppColors.accent : AppColors.card2,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(label,
            style: TextStyle(
                color: strong ? AppColors.bg : AppColors.muted2, fontWeight: FontWeight.w600, fontSize: 13)),
      );

  Widget _stat(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: display(18)),
        ]),
      );
}
