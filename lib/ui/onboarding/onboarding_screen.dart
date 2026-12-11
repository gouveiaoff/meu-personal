import 'package:material_ui/material_ui.dart';

import '../widgets/cards.dart';

/// Questionário inicial (completado na Task 10).
class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        key: Key('onboarding'),
        body: ScreenList(children: [ScreenHeader(eyebrow: 'Meu Personal', title: 'Vamos montar seu plano')]),
      );
}
