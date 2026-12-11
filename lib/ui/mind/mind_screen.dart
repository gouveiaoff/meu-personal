import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app_state.dart';
import '../../domain/mood.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'breathing.dart';

const _moodDots = {
  MoodLevel.muitoAnsioso: Color(0xFFF87171),
  MoodLevel.ansioso: Color(0xFFFB923C),
  MoodLevel.ok: Color(0xFFA1A1AA),
  MoodLevel.calmo: Color(0xFF86EFAC),
  MoodLevel.otimo: AppColors.accent,
};

/// Aba Mente: humor, respiração, frase e desafio do dia, diário e ajuda.
class MindScreen extends StatelessWidget {
  const MindScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final name = s.profile?.name.split(' ').first ?? '';
    final mood = s.todayMood;
    final frase = s.mind.frases.isEmpty ? null : pickDaily(s.mind.frases, s.todayDate);
    final desafio = s.mind.desafios.isEmpty ? null : pickDaily(s.mind.desafios, s.todayDate);
    return ScreenList(children: [
      const ScreenHeader(eyebrow: 'Meu Personal · Mente', title: 'Corpo forte, mente calma'),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Como você está agora, $name?', style: display(20)),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in MoodLevel.values)
              AppChip(
                label: m.label,
                selected: mood == m,
                leading: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: _moodDots[m], shape: BoxShape.circle),
                ),
                onTap: () => s.addMood(m),
              ),
          ]),
          const SizedBox(height: 14),
          Text(
            mood?.reply ?? 'Marque como está. O app guarda e mostra como o treino mexe com o seu humor.',
            style: const TextStyle(color: AppColors.muted2, height: 1.45, fontSize: 15),
          ),
        ]),
      ),
      if (s.suggestPsychologist) const _PsychologistCard(),
      BreathingCard(highlight: mood != null && mood.suggestsBreathing),
      if (frase != null)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Eyebrow('Frase do dia'),
            const SizedBox(height: 10),
            Text(frase, style: display(20, weight: FontWeight.w500)),
          ]),
        ),
      if (desafio != null)
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Eyebrow('Desafio de hoje · ${desafio.temaLabel}'),
            const SizedBox(height: 10),
            Text(desafio.titulo, style: display(18)),
            const SizedBox(height: 6),
            Text(desafio.texto, style: const TextStyle(color: AppColors.muted2, height: 1.45)),
          ]),
        ),
      const _Journal(),
      const _HelpCard(),
    ]);
  }
}

class _Journal extends StatefulWidget {
  const _Journal();

  @override
  State<_Journal> createState() => _JournalState();
}

class _JournalState extends State<_Journal> {
  late final TextEditingController _c = TextEditingController(text: context.read<AppState>().journalToday ?? '');
  bool _saved = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    await context.read<AppState>().saveJournal(_c.text.trim());
    if (mounted) setState(() => _saved = true);
  }

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Diário rápido', style: display(18)),
          const SizedBox(height: 4),
          const Text('Como foi hoje? O que te deixou ansioso ou calmo? Fica só no seu celular.',
              style: TextStyle(color: AppColors.muted, fontSize: 13, height: 1.4)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('journal'),
            controller: _c,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) {
              if (_saved) setState(() => _saved = false);
            },
            decoration: const InputDecoration(hintText: 'Escreva aqui…'),
          ),
          const SizedBox(height: 12),
          OutlineButton(_saved ? 'Salvo ✓' : 'Salvar no diário', onPressed: _save),
        ]),
      );
}

class _PsychologistCard extends StatelessWidget {
  const _PsychologistCard();

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.card2,
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Eyebrow('Um cuidado a mais'),
          SizedBox(height: 8),
          Text(
            'Você marcou "muito ansioso" três dias seguidos. Isso é pesado para carregar sozinho, e pedir ajuda é '
            'sinal de força. Que tal procurar um psicólogo esta semana? Clínicas-escola de psicologia costumam '
            'atender de graça ou por um valor baixo.',
            style: TextStyle(height: 1.5),
          ),
        ]),
      );
}

class _HelpCard extends StatelessWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Precisa conversar com alguém?', style: display(18)),
          const SizedBox(height: 8),
          const Text.rich(
            TextSpan(children: [
              TextSpan(
                  text: 'Treino ajuda muito, mas um psicólogo ajuda ainda mais. Clínicas-escola de faculdades de '
                      'psicologia costumam atender de graça ou por um valor baixo. Em momentos difíceis, o CVV atende pelo '),
              TextSpan(text: '188', style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
              TextSpan(text: ', grátis, 24 horas.'),
            ]),
            style: TextStyle(color: AppColors.muted2, height: 1.5),
          ),
          const SizedBox(height: 12),
          OutlineButton('Ligar para o CVV (188)', icon: Icons.phone_outlined, onPressed: () async {
            await launchUrl(Uri(scheme: 'tel', path: '188'));
          }),
        ]),
      );
}
