import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../../domain/supplements.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'info_sheet.dart';

/// Os suplementos do Kaio, sugestões "só se quiser" e criar o próprio.
class SupplementsScreen extends StatelessWidget {
  const SupplementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final others = s.otherCatalogSupplements;
    final suggestions = s.supplementSuggestions;

    return Scaffold(
      appBar: AppBar(title: const Text('Suplementos'), backgroundColor: AppColors.bg),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        children: [
          const Eyebrow('Os meus'),
          const SizedBox(height: 4),
          const Text('Toque para ver para que serve.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
          const SizedBox(height: 8),
          if (s.mySupplements.isEmpty)
            const Text('Nenhum ainda. Adicione abaixo.', style: TextStyle(color: AppColors.muted2)),
          for (final x in s.mySupplements)
            _SupplementCard(
              supplement: x,
              action: IconButton(
                key: Key('remove-${x.id}'),
                tooltip: 'Tirar da lista',
                icon: const Icon(Icons.remove_circle_outline, color: AppColors.muted),
                onPressed: () => context.read<AppState>().removeSupplement(x.id),
              ),
            ),
          const SizedBox(height: 8),
          OutlineButton('Criar o meu', icon: Icons.add, onPressed: () => _create(context)),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Eyebrow('Voltar para a lista'),
            const SizedBox(height: 8),
            for (final x in others) _SupplementCard(supplement: x, action: _AddButton(x)),
          ],
          if (suggestions.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Eyebrow('Só se quiser'),
            const SizedBox(height: 4),
            const Text(
              'Bons e com pesquisa, mas não obrigatórios. Adicione só se fizer sentido para você.',
              style: TextStyle(color: AppColors.muted2, height: 1.45),
            ),
            const SizedBox(height: 8),
            for (final x in suggestions) _SupplementCard(supplement: x, action: _AddButton(x), showPurpose: true),
          ],
          const SizedBox(height: 16),
          const AppCard(
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.savings_outlined, color: AppColors.accent),
              SizedBox(width: 12),
              Expanded(child: Text(skipNote, style: TextStyle(color: AppColors.muted2, height: 1.45))),
            ]),
          ),
          const SizedBox(height: 12),
          const Text(
            'Antes de começar qualquer suplemento, converse com um médico ou nutricionista, '
            'principalmente se tiver pressão alta, problema no coração ou nos rins.',
            style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.45),
          ),
        ],
      ),
    );
  }

  Future<void> _create(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppColors.card,
        builder: (_) => ChangeNotifierProvider<AppState>.value(value: context.read<AppState>(), child: const _CreateForm()),
      );
}

class _AddButton extends StatelessWidget {
  final Supplement supplement;
  const _AddButton(this.supplement);

  @override
  Widget build(BuildContext context) => TextButton.icon(
        key: Key('add-${supplement.id}'),
        onPressed: () => context.read<AppState>().addSupplement(supplement.id),
        icon: const Icon(Icons.add, size: 18),
        label: const Text('Adicionar'),
      );
}

class _SupplementCard extends StatelessWidget {
  final Supplement supplement;
  final Widget action;
  final bool showPurpose;
  const _SupplementCard({required this.supplement, required this.action, this.showPurpose = false});

  @override
  Widget build(BuildContext context) {
    final x = supplement;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        onTap: () => showSupplementInfo(context, x),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(x.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${x.slot.label} · ${x.dose}', style: const TextStyle(color: AppColors.muted2, fontSize: 13)),
              if (x.frequency == SupplementFrequency.diaDeTreino)
                Text(x.frequency.label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              if (showPurpose) ...[
                const SizedBox(height: 6),
                Text(x.purpose,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.muted2, height: 1.4, fontSize: 14)),
              ],
              if (x.evidence != null) ...[const SizedBox(height: 8), EvidenceBadge(x.evidence!)],
            ]),
          ),
          action,
        ]),
      ),
    );
  }
}

class _CreateForm extends StatefulWidget {
  const _CreateForm();

  @override
  State<_CreateForm> createState() => _CreateFormState();
}

class _CreateFormState extends State<_CreateForm> {
  final _name = TextEditingController();
  final _dose = TextEditingController();
  var _slot = SupplementSlot.cafe;
  var _frequency = SupplementFrequency.todoDia;

  @override
  void dispose() {
    _name.dispose();
    _dose.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final nav = Navigator.of(context);
    await context.read<AppState>().addCustomSupplement(
          name: _name.text,
          dose: _dose.text.trim().isEmpty ? 'Conforme o rótulo' : _dose.text,
          slot: _slot,
          frequency: _frequency,
        );
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gaps.side, 20, Gaps.side, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text('Criar o meu suplemento', style: display(22)),
            const SizedBox(height: 16),
            TextField(
              key: const Key('custom-name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Nome', hintText: 'Ex.: Colágeno'),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('custom-dose'),
              controller: _dose,
              decoration: const InputDecoration(labelText: 'Dose', hintText: 'Ex.: 10 g, 1 cápsula'),
            ),
            const SizedBox(height: 16),
            const Eyebrow('Quando'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final slot in SupplementSlot.values)
                AppChip(label: slot.label, selected: slot == _slot, onTap: () => setState(() => _slot = slot)),
            ]),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final f in SupplementFrequency.values)
                AppChip(label: f.label, selected: f == _frequency, onTap: () => setState(() => _frequency = f)),
            ]),
            const SizedBox(height: 20),
            PrimaryButton('Salvar', onPressed: _name.text.trim().isEmpty ? null : _save),
          ]),
        ),
      ),
    );
  }
}
