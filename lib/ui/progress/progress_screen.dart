import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../exercise/exercise_detail_screen.dart' show fmtKg;
import '../settings/settings_screen.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import '../photos/photos_card.dart';
import 'attendance_view.dart';

/// Aba Progresso: presença e pesagens.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenList(children: [
        ScreenHeader(
          eyebrow: 'Fotos, presença e pesagens',
          title: 'Progresso',
          trailing: IconButton(
            tooltip: 'Ajustes',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen())),
          ),
        ),
        const PhotosCard(),
        const AttendanceView(),
        const _WeighIns(),
      ]);
}

class _WeighIns extends StatefulWidget {
  const _WeighIns();

  @override
  State<_WeighIns> createState() => _WeighInsState();
}

class _WeighInsState extends State<_WeighIns> {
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
    _c.clear();
    FocusScope.of(context).unfocus();
    await context.read<AppState>().addWeighIn(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final list = s.weighIns.reversed.take(8).toList();
    final first = s.weighIns.isEmpty ? null : s.weighIns.first.$2;
    final last = s.weighIns.isEmpty ? null : s.weighIns.last.$2;
    final diff = first == null || last == null ? null : last - first;
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Pesagens', style: display(18))),
          if (diff != null && s.weighIns.length > 1)
            Text('${diff >= 0 ? '+' : '−'}${fmtKg(diff.abs())} kg desde o início',
                style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600, fontSize: 13)),
        ]),
        const SizedBox(height: 6),
        const Text('Toda segunda, em jejum. O que importa é a tendência, não um dia.',
            style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              key: const Key('weigh-in-progress'),
              controller: _c,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
              decoration: InputDecoration(labelText: 'Peso de hoje', suffixText: 'kg', errorText: _error),
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(onPressed: _save, child: const Text('Salvar')),
        ]),
        if (list.isNotEmpty) const SizedBox(height: 12),
        for (final (date, kg) in list)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.line))),
            child: Row(children: [
              Expanded(
                child: Text('${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}',
                    style: const TextStyle(color: AppColors.muted2)),
              ),
              Text('${fmtKg(kg)} kg', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
      ]),
    );
  }
}
