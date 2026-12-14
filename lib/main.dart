import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'data/repository.dart';
import 'domain/diet.dart';
import 'domain/exercise.dart';
import 'domain/mood.dart';
import 'domain/supplements.dart';
import 'platform/web_bridge.dart';
import 'services/notification_service.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // No iPhone (site) não há notificação agendada: os lembretes vão pelo Calendário.
  NotificationService? notifications;
  if (!kIsWeb) {
    notifications = NotificationService();
    try {
      await notifications.init();
    } catch (e) {
      debugPrint('notificações indisponíveis: $e');
    }
  }
  final state = await AppState.load(
    repo: await AppRepository.open(factory: webDatabaseFactory()),
    catalog: await loadCatalog(),
    notifications: notifications,
    mind: await loadMindContent(),
    foods: await loadFoods(),
    supplements: await loadSupplements(),
    calendarReminders: kIsWeb,
  );
  runApp(MeuPersonalApp(state: state));
  // Sempre que o app abre, os lembretes dos próximos 7 dias são refeitos.
  state.rescheduleNotifications();
}

class MeuPersonalApp extends StatelessWidget {
  final AppState state;
  const MeuPersonalApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AppState>.value(
      value: state,
      child: MaterialApp(
        title: 'Meu Personal',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const RootGate(),
      ),
    );
  }
}
