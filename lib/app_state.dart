import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'data/repository.dart';
import 'domain/attendance.dart';
import 'domain/attendance.dart' as attendance show streak;
import 'domain/calendar_export.dart';
import 'domain/day_plan.dart';
import 'domain/diet.dart';
import 'domain/exercise.dart';
import 'domain/mood.dart';
import 'domain/notifications_plan.dart';
import 'domain/phase.dart';
import 'domain/profile.dart';
import 'domain/progress_photos.dart';
import 'domain/progression.dart';
import 'domain/supplements.dart';
import 'domain/workout_plan.dart';
import 'services/notification_service.dart';

/// Tudo o que as telas precisam, calculado a partir do banco local.
class AppState extends ChangeNotifier {
  final AppRepository repo;
  final ExerciseCatalog catalog;
  final DateTime Function() clock;
  final NotificationService? notifications;
  final MindContent mind;
  final FoodCatalog foods;
  final SupplementCatalog supplements;

  /// No site (iPhone) os lembretes vão para o Calendário em vez de notificações.
  final bool calendarReminders;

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
  List<String> _pantry = defaultPantry;
  List<String> _supplementIds = defaultSupplements;
  List<Supplement> _customSupplements = const [];
  Set<String> _takenToday = const {};
  List<PhotoMeta> _photos = const [];
  final _photoCache = <int, Future<Uint8List?>>{};

  AppState._(this.repo, this.catalog, this.clock, this.notifications, this.mind, this.foods, this.supplements,
      this.calendarReminders);

  static const historyDays = 120;

  static Future<AppState> load({
    required AppRepository repo,
    required ExerciseCatalog catalog,
    DateTime Function()? clock,
    NotificationService? notifications,
    MindContent mind = MindContent.empty,
    FoodCatalog? foods,
    SupplementCatalog? supplements,
    bool calendarReminders = false,
  }) async {
    final s = AppState._(repo, catalog, clock ?? DateTime.now, notifications, mind, foods ?? FoodCatalog.empty,
        supplements ?? SupplementCatalog.empty, calendarReminders);
    s._profile = await repo.loadProfile();
    final cut = await repo.getSetting('cut_choice');
    if (cut != null) s._cutChoice = CutChoice.values.byName(cut);
    final prefs = await repo.getSetting('notification_prefs');
    if (prefs != null) s._prefs = NotificationPrefs.fromJson(jsonDecode(prefs) as Map<String, dynamic>);
    s._batteryGuidePending = await repo.getSetting('battery_guide_pending') == '1';
    await s._loadDiet();
    await s._recompute();
    await s._loadMind();
    s._photos = await repo.photos();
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
  bool get batteryGuidePending => _batteryGuidePending && !calendarReminders;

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

  /// O dia sem suplementos e com as refeições genéricas.
  (List<DayEvent>, bool)? _baseDay(DateTime day) {
    final p = _profile;
    if (p == null) return null;
    final s = sessionById(dayEntry(day)?.sessionId);
    return (buildDay(profile: p, isTrainingDay: s != null, sessionTitle: s?.title), s != null);
  }

  /// Linha do tempo do dia: refeições com o cardápio e os suplementos do Kaio.
  List<DayEvent> eventsFor(DateTime day) {
    final base = _baseDay(day);
    if (base == null) return const [];
    final (events, training) = base;
    final menu = {for (final m in _menu(day, events, training)) m.minute: m};
    final out = [
      for (final e in events)
        if ((e.kind == EventKind.refeicao || e.kind == EventKind.preTreino) && menu[e.minute] != null)
          DayEvent(minute: e.minute, kind: e.kind, title: e.title, subtitle: menu[e.minute]!.summary)
        else
          e,
      ...supplementEvents(mine: mySupplements, day: events, isTrainingDay: training),
    ];
    final wake = events.first.minute;
    int rel(DayEvent e) => (e.minute - wake + 1440) % 1440;
    // Estável: o suplemento fica logo depois da refeição do mesmo horário.
    final indexed = out.indexed.toList()
      ..sort((a, b) {
        final c = rel(a.$2).compareTo(rel(b.$2));
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });
    return [for (final (_, e) in indexed) e];
  }

  List<DayEvent> get today => eventsFor(todayDate);

  // ---------- dieta ----------
  /// Ids dos alimentos marcados em "Meus alimentos".
  List<String> get pantry => _pantry;
  List<Food> get pantryFoods => [for (final id in _pantry) if (foods.maybe(id) != null) foods.maybe(id)!];

  MacroTargets? get targets {
    final p = _profile;
    return p == null ? null : targetsFor(p, phase);
  }

  List<MealPlan> _menu(DateTime day, List<DayEvent> events, bool training) {
    final p = _profile;
    final t = targets;
    if (p == null || t == null || foods.all.isEmpty) return const [];
    return buildMenu(
      targets: t,
      pantry: pantryFoods,
      meals: mealSlotsFrom(events),
      isTrainingDay: training,
      dayIndex: dateOnly(day).difference(dateOnly(p.startDate)).inDays.abs(),
      excluded: p.excludedFoods.toSet(),
    );
  }

  List<MealPlan> menuFor(DateTime day) {
    final base = _baseDay(day);
    return base == null ? const [] : _menu(day, base.$1, base.$2);
  }

  List<MealPlan> get todayMenu => menuFor(todayDate);

  List<Supplement> get mySupplements => [
        for (final id in _supplementIds)
          if (supplements.byId(id) case final s?) s else ...[for (final c in _customSupplements) if (c.id == id) c],
      ];

  List<Supplement> get supplementSuggestions =>
      [for (final s in supplements.suggestions) if (!_supplementIds.contains(s.id)) s];

  /// Suplementos que o Kaio do catálogo ainda não tem (nem sugestões).
  List<Supplement> get otherCatalogSupplements =>
      [for (final s in supplements.all) if (!s.suggestion && !_supplementIds.contains(s.id)) s];

  /// Suplementos que entram hoje, em ordem de horário.
  List<ScheduledSupplement> get todaySupplements {
    final base = _baseDay(todayDate);
    if (base == null) return const [];
    return scheduleSupplements(mine: mySupplements, day: base.$1, isTrainingDay: base.$2);
  }

  Set<String> get takenToday => _takenToday;

  String get _takenKey => 'taken_${todayDate.toIso8601String().substring(0, 10)}';

  Future<void> _loadDiet() async {
    final pantry = await repo.getSetting('pantry');
    if (pantry != null) _pantry = (jsonDecode(pantry) as List).cast<String>();
    final ids = await repo.getSetting('my_supplements');
    if (ids != null) _supplementIds = (jsonDecode(ids) as List).cast<String>();
    final custom = await repo.getSetting('custom_supplements');
    if (custom != null) {
      _customSupplements = [
        for (final j in jsonDecode(custom) as List) Supplement.fromJson(j as Map<String, dynamic>),
      ];
    }
    final taken = await repo.getSetting(_takenKey);
    _takenToday = taken == null ? {} : (jsonDecode(taken) as List).cast<String>().toSet();
  }

  Future<void> togglePantry(String foodId) async {
    _pantry = _pantry.contains(foodId) ? [..._pantry.where((x) => x != foodId)] : [..._pantry, foodId];
    await repo.setSetting('pantry', jsonEncode(_pantry));
    await _changed();
  }

  Future<void> _saveSupplements() async {
    await repo.setSetting('my_supplements', jsonEncode(_supplementIds));
    await repo.setSetting('custom_supplements', jsonEncode([for (final c in _customSupplements) c.toJson()]));
    await _changed();
  }

  Future<void> addSupplement(String id) async {
    if (_supplementIds.contains(id)) return;
    _supplementIds = [..._supplementIds, id];
    await _saveSupplements();
  }

  /// Tira da lista. Um suplemento próprio é apagado de vez.
  Future<void> removeSupplement(String id) async {
    _supplementIds = [..._supplementIds.where((x) => x != id)];
    _customSupplements = [..._customSupplements.where((c) => c.id != id)];
    await _saveSupplements();
  }

  Future<String> addCustomSupplement({
    required String name,
    required String dose,
    required SupplementSlot slot,
    SupplementFrequency frequency = SupplementFrequency.todoDia,
    String purpose = '',
  }) async {
    final id = 'custom-${now.microsecondsSinceEpoch}-${_customSupplements.length}';
    _customSupplements = [
      ..._customSupplements,
      Supplement(id: id, name: name.trim(), purpose: purpose.trim(), dose: dose.trim(), slot: slot, frequency: frequency, custom: true),
    ];
    _supplementIds = [..._supplementIds, id];
    await _saveSupplements();
    return id;
  }

  Future<void> toggleTaken(String id) async {
    _takenToday = _takenToday.contains(id) ? ({..._takenToday}..remove(id)) : {..._takenToday, id};
    await repo.setSetting(_takenKey, jsonEncode(_takenToday.toList()));
    notifyListeners();
  }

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

  // ---------- fotos de evolução ----------
  /// Fotos salvas, da mais antiga para a mais nova.
  List<PhotoMeta> get photos => _photos;

  Future<Uint8List?> photoBytes(int id) => _photoCache[id] ??= repo.photoBytes(id);

  /// Foto de hoje na pose; tirar de novo no mesmo dia troca a anterior.
  Future<void> addPhoto(Pose pose, Uint8List bytes) async {
    await repo.addPhoto(todayDate, pose, bytes);
    _photoCache.clear();
    _photos = await repo.photos();
    notifyListeners();
  }

  Future<void> deletePhoto(int id) async {
    await repo.deletePhoto(id);
    _photoCache.remove(id);
    _photos = await repo.photos();
    notifyListeners();
  }

  /// O peso do questionário conta como a primeira pesagem (início do plano), se não houver outra nesse dia.
  Future<CompareStats> compareStatsFor(PhotoMeta before, PhotoMeta after) async {
    final p = _profile;
    final start = p == null ? null : dateOnly(p.startDate);
    final weighIns = [
      if (p != null && !_weighIns.any((w) => dateOnly(w.$1) == start)) (start!, p.weightKg),
      ..._weighIns,
    ];
    return compareStats(
      before: before.date,
      after: after.date,
      weighIns: weighIns,
      marks: await repo.attendanceBetween(before.date, after.date),
    );
  }

  /// Dia do mês do lembrete "Foto do mês".
  int? get photoDay => _profile == null ? null : photoDayOfMonth(_profile!.startDate);

  /// Lembretes da semana como arquivo do Calendário (.ics).
  String calendarIcs() {
    final p = _profile;
    if (p == null) return '';
    final week = <int, List<DayEvent>>{
      for (var i = 0; i < 7; i++)
        DateTime(todayDate.year, todayDate.month, todayDate.day + i).weekday:
            eventsFor(DateTime(todayDate.year, todayDate.month, todayDate.day + i)),
    };
    return buildIcs(week: week, from: todayDate, prefs: _prefs, name: p.name.split(' ').first, photoDayOfMonth: photoDay);
  }

  // ---------- backup ----------
  static const _backupPrefix = 'MP1:';

  /// Texto para copiar e colar no outro celular.
  Future<String> backupText() async =>
      _backupPrefix + base64Url.encode(utf8.encode(jsonEncode(await repo.exportAll())));

  /// Troca tudo pelo backup colado. Texto inválido lança FormatException e não muda nada.
  Future<void> restoreBackup(String text) async {
    final t = text.trim();
    if (!t.startsWith(_backupPrefix)) throw const FormatException('Isso não parece um backup do Meu Personal.');
    final Map<String, dynamic> data;
    try {
      data = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(t.substring(_backupPrefix.length))))) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('O backup veio incompleto. Copie de novo, inteiro.');
    }
    await repo.importAll(data);
    _profile = await repo.loadProfile();
    final cut = await repo.getSetting('cut_choice');
    _cutChoice = cut == null ? CutChoice.undecided : CutChoice.values.byName(cut);
    final prefs = await repo.getSetting('notification_prefs');
    _prefs = prefs == null ? const NotificationPrefs() : NotificationPrefs.fromJson(jsonDecode(prefs) as Map<String, dynamic>);
    _batteryGuidePending = await repo.getSetting('battery_guide_pending') == '1';
    _pantry = defaultPantry;
    _supplementIds = defaultSupplements;
    _customSupplements = const [];
    await _loadDiet();
    await _loadMind();
    _photos = await repo.photos();
    await _changed();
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
      days.add(planNotifications(
          date: day, now: now, events: events, prefs: _prefs, name: p.name, sessionTitle: title, photoDay: isPhotoDay(day, p.startDate)));
    }
    try {
      await service.rescheduleWeek(days);
    } catch (e) {
      debugPrint('notificações não reagendadas: $e');
    }
  }
}
