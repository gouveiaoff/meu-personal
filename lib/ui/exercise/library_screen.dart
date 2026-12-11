import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/exercise.dart';
import '../../domain/profile.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'exercise_detail_screen.dart';

String _plain(String s) {
  const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
  const to = 'aaaaaeeeeiiiiooooouuuuc';
  final lower = s.toLowerCase();
  final b = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    b.write(i < 0 ? ch : to[i]);
  }
  return b.toString();
}

/// Todos os exercícios, com busca e filtros.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _query = '';
  Muscle? _muscle;
  Equipment? _equipment;

  @override
  Widget build(BuildContext context) {
    final all = context.read<AppState>().catalog.all;
    final q = _plain(_query.trim());
    final list = all
        .where((e) =>
            (_muscle == null || e.primary == _muscle) &&
            (_equipment == null || e.equipment == _equipment) &&
            (q.isEmpty || _plain(e.name).contains(q)))
        .toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return Scaffold(
      appBar: AppBar(title: const Text('Biblioteca'), backgroundColor: AppColors.bg),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 12),
          child: TextField(
            key: const Key('library-search'),
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(hintText: 'Buscar exercício', prefixIcon: Icon(Icons.search)),
          ),
        ),
        _chips<Muscle>(Muscle.values, _muscle, (m) => m.label, (m) => 'muscle-${m.name}', (m) => setState(() => _muscle = m)),
        const SizedBox(height: 8),
        _chips<Equipment>(
            Equipment.values, _equipment, (e) => e.label, (e) => 'equip-${e.name}', (e) => setState(() => _equipment = e)),
        const SizedBox(height: 8),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('Nenhum exercício encontrado.', style: TextStyle(color: AppColors.muted)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => _tile(list[i]),
                ),
        ),
      ]),
    );
  }

  Widget _chips<T>(List<T> values, T? selected, String Function(T) label, String Function(T) key, ValueChanged<T?> onPick) =>
      SizedBox(
        height: Gaps.minTouch,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: Gaps.side),
          children: [
            AppChip(label: 'Todos', selected: selected == null, onTap: () => onPick(null)),
            for (final v in values) ...[
              const SizedBox(width: 8),
              AppChip(key: Key(key(v)), label: label(v), selected: selected == v, onTap: () => onPick(selected == v ? null : v)),
            ],
          ],
        ),
      );

  Widget _tile(Exercise e) => AppCard(
        key: ValueKey<String>('lib-${e.id}'),
        padding: const EdgeInsets.all(10),
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ExerciseDetailScreen(exercise: e))),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 64,
              height: 64,
              color: Colors.white,
              child: e.images.isEmpty ? null : ExerciseImage(e.images.last, height: 64),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              Text('${e.primary.label} · ${e.equipment.label}', style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      );
}
