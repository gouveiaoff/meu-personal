import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'data/repository.dart';
import 'domain/attendance.dart';
import 'domain/attendance.dart' as attendance show streak;
import 'domain/day_plan.dart';
import 'domain/exercise.dart';
import 'domain/mood.dart';
import 'domain/notifications_plan.dart';
import 'domain/phase.dart';
import 'domain/profile.dart';
import 'domain/progression.dart';
import 'domain/workout_plan.dart';
import 'services/notification_service.dart';

/// Tudo o que as telas precisam, calculado a partir do banco local.
class AppState extends ChangeNotifier {
  final AppRepository repo;
  final ExerciseCatalog catalog;
  final DateTime Function() clock;
  final NotificationService? notifications;
  final MindContent mind;

  Profile? _profile;
  CutChoice _cutChoice = CutChoice.undecided;
  NotificationPrefs _prefs = const NotificationPrefs();
  List<SessionPlan> _sessions = const [];
  List<ScheduledDay> _thisWeek = const [];
  int _streak = 0;
  Map<DateTime, DayStatus> _marks = const {};
  List<(DateTime, double)> _weighIns = const [];
  bool _batteryGuidePending = false;
  List<MoodEntry> _recentMoods = const [];
  String? _journalToday;

  AppState._(this.repo, this.catalog, this.clock, this.notifications, this.mind);

  static const historyDays = 120;

  static Future<AppState> load({
    required AppRepository repo,
    required ExerciseCatalog catalog,
    DateTime Function()? clock,
    NotificationService? notifications,
    MindContent mind = MindContent.empty,
  }) async {
    final s = AppState._(repo, catalog, clock ?? DateTime.now, notifications, mind);
    s._profile = await repo.loadProfile();
    final cut = await repo.getSetting('cut_choice');
    if (cut != null) s._cutChoice = CutChoice.values.byName(cut);
    final prefs = await repo.getSetting('notification_prefs');
    if (prefs != null) s._prefs = NotificationPrefs.fromJson(jsonDecode(prefs) as Map<String, dynamic>);
    s._batteryGuidePending = await repo.getSetting('battery_guide_pending') == '1';
    await s._recompute();
    await s._loadMind();
    return s;
  }

  // ---------- leitura ----------
  DateTime get now => clock();
  DateTime get todayDate => dateOnly(now);
  Profile? get profile => _profile;
  CutChoice get cutChoice => _cutChoice;
  NotificationPrefs get notificationPrefs => _prefs;
  List<SessionPlan> get sessions => _sessions;
  List<ScheduledDay> get thisWeek => _thisWeek;
  int get streak => _streak;
  Map<DateTime, DayStatus> get marks => _marks;
  List<(DateTime, double)> get weighIns => _weighIns;

  /// O guia da bateria Samsung aparece uma vez, depois do primeiro questionário.
  bool get batteryGuidePending => _batteryGuidePending;

  /// Pesou hoje?
  bool get weighedToday => _weighIns.isNotEmpty && _weighIns.last.$1 == todayDate;

  PhaseInfo get phase => phaseFor(
        start: _profile?.startDate ?? todayDate,
        today: todayDate,
        experience: _profile?.experience ?? Experience.iniciante,
        cutChoice: _cutChoice,
      );

  /// O dia na agenda (semana atual ou futura, seguindo a fila de treinos).
  ScheduledDay? dayEntry(DateTime day) {
    final d = dateOnly(day);
    final p = _profile;
    if (p == null) return null;
    final monday = _mondayOf(d);
    final week = monday == _mondayOf(todayDate)
        ? _thisWeek
        : scheduleWeek(
            monday: monday,
            sessionIds: [for (final s in _sessions) s.id],
            trainingWeekdays: p.trainingWeekdays,
            marks: _marks,
          );
    for (final e in week) {
      if (e.date == d) return e;
    }
    return null;
  }

  SessionPlan? sessionById(String? id) {
    for (final s in _sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  SessionPlan? get todaySession => sessionById(dayEntry(todayDate)?.sessionId);

  DayStatus? get todayStatus => _marks[todayDate];

  List<DayEvent> eventsFor(DateTime day) {
    final p = _profile;
    if (p == null) return const [];
    final s = sessionById(dayEntry(day)?.sessionId);
    return buildDay(profile: p, isTrainingDay: s != null, sessionTitle: s?.title);
  }

  List<DayEvent> get today => eventsFor(todayDate);

  // ---------- escrita ----------
  Future<void> saveProfile(Profile profile) async {
    final first = _profile == null;
    if (first) {
      _batteryGuidePending = true;
      await repo.setSetting('battery_guide_pending', '1');
    }
    await repo.saveProfile(profile);
    _profile = await repo.loadProfile();
    // Android 13+ só mostra notificações depois que o usuário permite.
    if (first) await _askNotificationPermission();
    await _changed();
  }

  Future<void> _askNotificationPermission() async {
    try {
      await notifications?.requestPermissions();
    } catch (e) {
      debugPrint('permissão de notificação não pedida: $e');
    }
  }

  Future<void> dismissBatteryGuide() async {
    _batteryGuidePending = false;
    await repo.setSetting('battery_guide_pending', '0');
    notifyListeners();
  }

  Future<void> setCutChoice(CutChoice c) async {
    _cutChoice = c;
    await repo.setSetting('cut_choice', c.name);
    await _changed();
  }

  Future<void> setNotificationPrefs(NotificationPrefs p) async {
    _prefs = p;
    await repo.setSetting('notification_prefs', jsonEncode(p.toJson()));
    await _changed();
  }

  Future<void> markAttendance(DateTime day, DayStatus? status) async {
    await repo.setAttendance(dateOnly(day), status);
    await _changed();
  }

  /// Carga atual do exercício (0 se nunca feito) e quantas vezes seguidas ficou abaixo.
  Future<(double, int)> loadFor(String exerciseId) async => await repo.loadState(exerciseId) ?? (0.0, 0);

  /// Salva uma série na hora, para não perder nada se o app fechar.
  Future<void> finishSet({required String exerciseId, required int setIndex, required double loadKg, required int reps}) =>
      repo.addSetLogs([SetLog(exerciseId: exerciseId, date: todayDate, setIndex: setIndex, loadKg: loadKg, reps: reps)]);

  /// Ao terminar todas as séries: decide a carga da próxima vez (progressão dupla).
  Future<LoadDecision> finishExercise(PlannedExercise plan) async {
    final logs = await repo.lastSessionLogs(plan.exerciseId);
    final (current, miss) = await loadFor(plan.exerciseId);
    final used = logs.isEmpty ? current : logs.map((l) => l.loadKg).reduce((a, b) => a > b ? a : b);
    final decision = nextLoad(
      lastSession: logs,
      plan: plan,
      exercise: catalog.byId(plan.exerciseId),
      currentLoad: used,
      missStreak: miss,
    );
    await repo.putLoadState(plan.exerciseId, decision.loadKg, decision.missStreak);
    return decision;
  }

  Future<void> addWeighIn(double kg) async {
    await repo.addWeighIn(todayDate, kg);
    _weighIns = await repo.weighIns();
    notifyListeners();
  }

  Future<void> addMood(MoodLevel level, {String? note}) async {
    await repo.addMood(now, level.value, note);
    await refreshMind();
  }

  // ---------- mente ----------
  List<MoodEntry> get recentMoods => _recentMoods;

  /// Último humor marcado hoje.
  MoodLevel? get todayMood {
    final today = _recentMoods.where((m) => dateOnly(m.at) == todayDate);
    return today.isEmpty ? null : MoodLevel.fromValue(today.last.level);
  }

  bool get suggestPsychologist => shouldSuggestPsychologist(_recentMoods, now);

  String? get journalToday => _journalToday;

  Future<void> saveJournal(String text) async {
    await repo.saveJournal(todayDate, text);
    _journalToday = text;
    notifyListeners();
  }

  Future<void> _loadMind() async {
    _recentMoods = await repo.moodsSince(DateTime(todayDate.year, todayDate.month, todayDate.day - 7));
    _journalToday = await repo.journal(todayDate);
  }

  Future<void> refreshMind() async {
    await _loadMind();
    notifyListeners();
  }

  // ---------- cálculo ----------
  Future<void> _changed() async {
    await _recompute();
    notifyListeners();
    await rescheduleNotifications();
  }

  DateTime _mondayOf(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

  Future<void> _recompute() async {
    _weighIns = await repo.weighIns();
    final p = _profile;
    if (p == null) {
      _sessions = const [];
      _thisWeek = const [];
      _streak = 0;
      _marks = const {};
      return;
    }
    _sessions = buildSessions(profile: p, phase: phase, catalog: catalog);
    final ids = [for (final s in _sessions) s.id];
    final today = todayDate;
    final monday = _mondayOf(today);
    final from = DateTime(monday.year, monday.month, monday.day - historyDays);
    _marks = await repo.attendanceBetween(from, DateTime(monday.year, monday.month, monday.day + 6));
    _thisWeek = scheduleWeek(monday: monday, sessionIds: ids, trainingWeekdays: p.trainingWeekdays, marks: _marks);

    // Histórico para a sequência: semanas inteiras desde o início do plano.
    final start = dateOnly(p.startDate);
    final history = <ScheduledDay>[];
    for (var m = monday; !m.isBefore(from); m = DateTime(m.year, m.month, m.day - 7)) {
      final week = scheduleWeek(monday: m, sessionIds: ids, trainingWeekdays: p.trainingWeekdays, marks: _marks);
      history.addAll(week.where((d) => !d.date.isBefore(start) && !d.date.isAfter(today)));
      if (m.isBefore(start)) break;
    }
    _streak = attendance.streak(today: today, history: history);
  }

  /// Reagenda os lembretes dos próximos 7 dias.
  Future<void> rescheduleNotifications() async {
    final service = notifications;
    final p = _profile;
    if (service == null || p == null) return;
    final days = <List<PlannedNotification>>[];
    for (var i = 0; i < 7; i++) {
      final day = DateTime(todayDate.year, todayDate.month, todayDate.day + i);
      final events = eventsFor(day);
      final title = events.where((e) => e.kind == EventKind.treino).map((e) => e.title.replaceFirst('Treino · ', '')).firstOrNull;
      days.add(planNotifications(date: day, now: now, events: events, prefs: _prefs, name: p.name, sessionTitle: title));
    }
    try {
      await service.rescheduleWeek(days);
    } catch (e) {
      debugPrint('notificações não reagendadas: $e');
    }
  }
}
