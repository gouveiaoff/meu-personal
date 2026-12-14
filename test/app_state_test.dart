import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/app_state.dart';
import 'package:meu_personal/data/repository.dart';
import 'package:meu_personal/domain/notifications_plan.dart';
import 'package:meu_personal/services/notification_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'domain/profile_test.dart' show sampleProfile;
import 'ui/test_app.dart' show testCatalog, testMind;

class FakeNotifications extends NotificationService {
  int permissionRequests = 0;
  final scheduled = <List<List<PlannedNotification>>>[];

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermissions() async {
    permissionRequests++;
    return true;
  }

  @override
  Future<void> rescheduleWeek(List<List<PlannedNotification>> days) async => scheduled.add(days);
}

Future<AppState> open(FakeNotifications n) async {
  sqfliteFfiInit();
  final repo = await AppRepository.open(path: inMemoryDatabasePath, factory: databaseFactoryFfi);
  return AppState.load(
    repo: repo,
    catalog: testCatalog(),
    clock: () => DateTime(2026, 12, 14, 5),
    notifications: n,
    mind: testMind(),
  );
}

void main() {
  test('ao terminar o primeiro questionário, pede permissão de notificação uma vez', () async {
    final n = FakeNotifications();
    final s = await open(n);
    await s.saveProfile(sampleProfile());
    expect(n.permissionRequests, 1);
    await s.saveProfile(sampleProfile().copyWith(gymMinute: 330));
    expect(n.permissionRequests, 1);
  });

  test('salvar o perfil agenda os lembretes dos próximos 7 dias', () async {
    final n = FakeNotifications();
    final s = await open(n);
    await s.saveProfile(sampleProfile());
    expect(n.scheduled.last.length, 7);
    expect(n.scheduled.last.first.any((p) => p.body.contains('Bora, Kaio!')), isTrue);
  });
}
