import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app_state.dart';
import '../day/my_day_screen.dart';
import 'backup_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../theme.dart';
import '../widgets/cards.dart';
import 'battery_guide.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes'), backgroundColor: AppColors.bg),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gaps.side, 8, Gaps.side, 32),
        children: [
          _item(context, Icons.edit_note, 'Refazer questionário', 'Muda dias, focos, horários. O ano não recomeça.',
              () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OnboardingScreen(initial: s.profile)))),
          const SizedBox(height: 12),
          _item(context, Icons.schedule, 'Meu dia e notificações', 'Horário da academia, sono e lembretes',
              () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const MyDayScreen()))),
          const SizedBox(height: 12),
          _item(context, Icons.sync_alt_rounded, 'Backup e trocar de celular', 'Leve seus dados do Android para o iPhone',
              () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BackupScreen()))),
          if (!s.calendarReminders) ...[
            const SizedBox(height: Gaps.block),
            const BatteryGuide(),
          ],
          const SizedBox(height: Gaps.block),
          const AppCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Eyebrow('Aviso de saúde', color: AppColors.muted2),
              SizedBox(height: 8),
              Text(
                'O Meu Personal dá orientações gerais de treino e rotina. Não substitui médico, nutricionista ou '
                'profissional de educação física. Se sentir dor forte, tontura ou falta de ar, pare e procure ajuda. '
                'Antes de começar suplementos, converse com um profissional de saúde.',
                style: TextStyle(color: AppColors.muted2, height: 1.5),
              ),
            ]),
          ),
          const SizedBox(height: Gaps.block),
          const Center(
            child: Text('Meu Personal · v1.1 · tudo salvo só neste aparelho',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _item(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) => AppCard(
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.muted),
        ]),
      );
}
