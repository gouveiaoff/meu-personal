import 'dart:convert';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/attendance.dart';
import '../domain/mood.dart';
import '../domain/profile.dart';
import '../domain/progress_photos.dart';
import '../domain/progression.dart';

String _d(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _parse(String s) => DateTime.parse(s);

/// Tudo fica salvo só no celular (spec §12).
class AppRepository {
  final Database _db;
  AppRepository._(this._db);

  static const _schemaVersion = 2;

  static const _photosTable = 'CREATE TABLE photos (id INTEGER PRIMARY KEY AUTOINCREMENT, date TEXT NOT NULL, '
      'pose TEXT NOT NULL, bytes BLOB NOT NULL, UNIQUE (date, pose))';

  static Future<AppRepository> open({String? path, DatabaseFactory? factory}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), 'meu_personal.db');
    final db = await f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: _schemaVersion,
        // Bancos em memória separados (testes); no site o sqlite web exige instância única.
        singleInstance: dbPath != inMemoryDatabasePath,
        onCreate: (db, _) async {
          final b = db.batch();
          b.execute('CREATE TABLE profile (id INTEGER PRIMARY KEY CHECK (id = 1), json TEXT NOT NULL)');
          b.execute('CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
          b.execute('CREATE TABLE set_logs (id INTEGER PRIMARY KEY AUTOINCREMENT, exercise_id TEXT NOT NULL, '
              'date TEXT NOT NULL, set_index INTEGER NOT NULL, load_kg REAL NOT NULL, reps INTEGER NOT NULL)');
          b.execute('CREATE INDEX set_logs_ex ON set_logs (exercise_id, date)');
          b.execute('CREATE TABLE load_states (exercise_id TEXT PRIMARY KEY, load_kg REAL NOT NULL, miss_streak INTEGER NOT NULL)');
          b.execute('CREATE TABLE attendance (date TEXT PRIMARY KEY, status TEXT NOT NULL)');
          b.execute('CREATE TABLE weigh_ins (date TEXT PRIMARY KEY, kg REAL NOT NULL)');
          b.execute('CREATE TABLE moods (id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT NOT NULL, level INTEGER NOT NULL, note TEXT)');
          b.execute('CREATE TABLE journal (date TEXT PRIMARY KEY, text TEXT NOT NULL)');
          b.execute(_photosTable);
          await b.commit(noResult: true);
        },
        onUpgrade: (db, from, to) async {
          if (from < 2) await db.execute(_photosTable);
        },
      ),
    );
    return AppRepository._(db);
  }

  Future<void> close() => _db.close();

  // ---------- perfil ----------
  Future<Profile?> loadProfile() async {
    final rows = await _db.query('profile', where: 'id = 1');
    if (rows.isEmpty) return null;
    return Profile.fromJson(jsonDecode(rows.first['json'] as String) as Map<String, dynamic>);
  }

  /// Refazer o questionário não reinicia o ano: a data de início antiga fica.
  Future<void> saveProfile(Profile profile) async {
    final existing = await loadProfile();
    final toSave = existing == null ? profile : profile.copyWith(startDate: existing.startDate);
    await _db.insert('profile', {'id': 1, 'json': jsonEncode(toSave.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ---------- presença ----------
  Future<void> setAttendance(DateTime day, DayStatus? status) async {
    if (status == null) {
      await _db.delete('attendance', where: 'date = ?', whereArgs: [_d(day)]);
    } else {
      await _db.insert('attendance', {'date': _d(day), 'status': status.name}, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<Map<DateTime, DayStatus>> attendanceBetween(DateTime from, DateTime to) async {
    final rows = await _db.query('attendance', where: 'date >= ? AND date <= ?', whereArgs: [_d(from), _d(to)]);
    return {for (final r in rows) _parse(r['date'] as String): DayStatus.values.byName(r['status'] as String)};
  }

  // ---------- séries e cargas ----------
  Future<void> addSetLogs(List<SetLog> logs) async {
    final b = _db.batch();
    for (final l in logs) {
      b.insert('set_logs', {
        'exercise_id': l.exerciseId,
        'date': _d(l.date),
        'set_index': l.setIndex,
        'load_kg': l.loadKg,
        'reps': l.reps,
      });
    }
    await b.commit(noResult: true);
  }

  Future<List<SetLog>> lastSessionLogs(String exerciseId) async {
    final last = await _db.rawQuery('SELECT MAX(date) AS d FROM set_logs WHERE exercise_id = ?', [exerciseId]);
    final date = last.first['d'] as String?;
    if (date == null) return [];
    final rows = await _db.query('set_logs',
        where: 'exercise_id = ? AND date = ?', whereArgs: [exerciseId, date], orderBy: 'set_index');
    return [
      for (final r in rows)
        SetLog(
          exerciseId: exerciseId,
          date: _parse(r['date'] as String),
          setIndex: r['set_index'] as int,
          loadKg: (r['load_kg'] as num).toDouble(),
          reps: r['reps'] as int,
        ),
    ];
  }

  Future<(double, int)?> loadState(String exerciseId) async {
    final rows = await _db.query('load_states', where: 'exercise_id = ?', whereArgs: [exerciseId]);
    if (rows.isEmpty) return null;
    return ((rows.first['load_kg'] as num).toDouble(), rows.first['miss_streak'] as int);
  }

  Future<void> putLoadState(String exerciseId, double load, int missStreak) => _db.insert(
        'load_states',
        {'exercise_id': exerciseId, 'load_kg': load, 'miss_streak': missStreak},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  // ---------- pesagem ----------
  Future<void> addWeighIn(DateTime day, double kg) =>
      _db.insert('weigh_ins', {'date': _d(day), 'kg': kg}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<(DateTime, double)>> weighIns() async {
    final rows = await _db.query('weigh_ins', orderBy: 'date');
    return [for (final r in rows) (_parse(r['date'] as String), (r['kg'] as num).toDouble())];
  }

  // ---------- mente ----------
  Future<void> addMood(DateTime at, int level, String? note) =>
      _db.insert('moods', {'at': at.toIso8601String(), 'level': level, 'note': note});

  Future<List<MoodEntry>> moodsSince(DateTime from) async {
    final rows = await _db.query('moods', where: 'at >= ?', whereArgs: [from.toIso8601String()], orderBy: 'at');
    return [
      for (final r in rows)
        MoodEntry(at: DateTime.parse(r['at'] as String), level: r['level'] as int, note: r['note'] as String?),
    ];
  }

  Future<void> saveJournal(DateTime day, String text) =>
      _db.insert('journal', {'date': _d(day), 'text': text}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> journal(DateTime day) async {
    final rows = await _db.query('journal', where: 'date = ?', whereArgs: [_d(day)]);
    return rows.isEmpty ? null : rows.first['text'] as String;
  }

  // ---------- fotos de evolução ----------
  /// Salva a foto do dia; a mesma pose no mesmo dia troca a anterior.
  Future<int> addPhoto(DateTime day, Pose pose, Uint8List bytes) =>
      _db.insert('photos', {'date': _d(day), 'pose': pose.name, 'bytes': bytes}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<List<PhotoMeta>> photos() async {
    final rows = await _db.query('photos', columns: ['id', 'date', 'pose'], orderBy: 'date, id');
    return [
      for (final r in rows)
        PhotoMeta(id: r['id'] as int, date: _parse(r['date'] as String), pose: Pose.values.byName(r['pose'] as String)),
    ];
  }

  Future<Uint8List?> photoBytes(int id) async {
    final rows = await _db.query('photos', columns: ['bytes'], where: 'id = ?', whereArgs: [id]);
    if (rows.isEmpty) return null;
    final b = rows.first['bytes'];
    return b is Uint8List ? b : Uint8List.fromList((b as List).cast<int>());
  }

  Future<void> deletePhoto(int id) => _db.delete('photos', where: 'id = ?', whereArgs: [id]);

  // ---------- configurações ----------
  Future<String?> getSetting(String key) async {
    final rows = await _db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) =>
      _db.insert('settings', {'key': key, 'value': value}, conflictAlgorithm: ConflictAlgorithm.replace);

  // ---------- backup ----------
  static const _tables = ['profile', 'settings', 'set_logs', 'load_states', 'attendance', 'weigh_ins', 'moods', 'journal'];

  /// Tudo o que está salvo, para levar a outro celular. As fotos ficam de fora (são grandes).
  Future<Map<String, dynamic>> exportAll() async => {
        'version': _schemaVersion,
        'tables': {for (final t in _tables) t: await _db.query(t)},
      };

  /// Troca tudo pelo backup. Confere antes; se algo estiver errado, nada muda.
  Future<void> importAll(Map<String, dynamic> backup) async {
    final tables = backup['tables'];
    final version = backup['version'];
    if (version is! int || version < 1 || version > _schemaVersion || tables is! Map) throw const FormatException('backup inválido');
    final rows = <String, List<Map<String, Object?>>>{};
    for (final MapEntry(:key, :value) in tables.entries) {
      if (!_tables.contains(key) || value is! List || value.any((r) => r is! Map)) {
        throw FormatException('backup inválido: $key');
      }
      rows[key as String] = [for (final r in value) Map<String, Object?>.from(r as Map)];
    }
    await _db.transaction((tx) async {
      for (final t in _tables) {
        await tx.delete(t);
        for (final r in rows[t] ?? const <Map<String, Object?>>[]) {
          await tx.insert(t, r);
        }
      }
    });
  }
}
