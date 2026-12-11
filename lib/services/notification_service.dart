import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/notifications_plan.dart';

/// Agenda os lembretes do dia no próprio celular (sem internet).
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  NotificationService([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'lembretes',
    'Lembretes do personal',
    channelDescription: 'Treino, refeições, suplementos, sono e humor.',
    importance: Importance.high,
    priority: Priority.high,
    icon: 'ic_notification',
    color: Color(0xFFC6F432),
  );

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (e) {
      // Sem fuso do sistema: usa o de Brasília, o mais provável.
      debugPrint('fuso local indisponível: $e');
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notification')),
    );
    _ready = true;
  }

  /// Pede permissão de notificação (Android 13+). Alarme exato é opcional.
  Future<bool> requestPermissions() async {
    final android = _android;
    if (android == null) return false;
    final granted = await android.requestNotificationsPermission() ?? false;
    return granted;
  }

  Future<bool> canUseExactAlarms() async => await _android?.canScheduleExactNotifications() ?? false;

  Future<void> requestExactAlarms() async => _android?.requestExactAlarmsPermission();

  /// Apaga tudo o que estava agendado e agenda os próximos dias de novo.
  Future<void> rescheduleWeek(List<List<PlannedNotification>> days) async {
    await init();
    await _plugin.cancelAllPendingNotifications();
    final exact = await canUseExactAlarms();
    final mode = exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    for (final day in days) {
      for (final n in day) {
        try {
          await _plugin.zonedSchedule(
            id: n.id,
            scheduledDate: tz.TZDateTime.from(n.at, tz.local),
            notificationDetails: const NotificationDetails(android: _channel),
            androidScheduleMode: mode,
            title: n.title,
            body: n.body,
          );
        } catch (e) {
          // Um lembrete que falha não pode derrubar o app.
          debugPrint('não agendou ${n.id}: $e');
        }
      }
    }
  }
}
