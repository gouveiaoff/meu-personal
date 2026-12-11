import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

import '../theme.dart';
import '../widgets/cards.dart';

/// Samsung economiza bateria "dormindo" apps; sem isso os lembretes atrasam.
class BatteryGuide extends StatelessWidget {
  final VoidCallback? onDone;
  const BatteryGuide({super.key, this.onDone});

  static const steps = [
    'Abra Configurações › Bateria › Limites de uso em segundo plano.',
    'Em "Apps em suspensão" e "Apps em suspensão profunda", tire o Meu Personal.',
    'Depois: Configurações › Apps › Meu Personal › Bateria › Sem restrições.',
  ];

  @override
  Widget build(BuildContext context) => AppCard(
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.35)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Eyebrow('Para os lembretes chegarem na hora'),
          const SizedBox(height: 8),
          Text('Ajuste a bateria do Galaxy', style: display(20)),
          const SizedBox(height: 8),
          const Text(
            'O Samsung coloca apps para dormir e as notificações podem atrasar. Leva 1 minuto:',
            style: TextStyle(color: AppColors.muted2, height: 1.45),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i + 1}.', style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Expanded(child: Text(steps[i], style: const TextStyle(height: 1.45))),
              ]),
            ),
          const SizedBox(height: 4),
          PrimaryButton('Abrir ajustes do app', icon: Icons.open_in_new, onPressed: () => openAppSettings()),
          if (onDone != null) ...[
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: TextButton(onPressed: onDone, child: const Text('Já fiz isso'))),
          ],
        ]),
      );
}
