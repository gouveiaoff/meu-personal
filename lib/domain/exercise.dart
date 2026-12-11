import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import 'profile.dart';

enum Equipment {
  maquina('Máquina'),
  polia('Polia'),
  barra('Barra'),
  halteres('Halteres'),
  pesoCorporal('Peso do corpo');

  const Equipment(this.label);
  final String label;
}

enum ExerciseKind { basico, acessorio, isolador }

class Exercise {
  final String id;
  final String sourceId;
  final String name;
  final Muscle primary;
  final List<Muscle> secondary;
  final Equipment equipment;
  final ExerciseKind kind;
  final String setup;
  final List<String> steps;
  final List<String> mistakes;

  /// Caminhos dos assets: posição embaixo e em cima.
  final List<String> images;
  final List<String> equivalents;
  final double loadStepKg;

  const Exercise({
    required this.id,
    required this.sourceId,
    required this.name,
    required this.primary,
    required this.secondary,
    required this.equipment,
    required this.kind,
    required this.setup,
    required this.steps,
    required this.mistakes,
    required this.images,
    required this.equivalents,
    required this.loadStepKg,
  });

  factory Exercise.fromJson(Map<String, dynamic> j) => Exercise(
        id: j['id'] as String,
        sourceId: j['sourceId'] as String,
        name: j['name'] as String,
        primary: Muscle.values.byName(j['primary'] as String),
        secondary: (j['secondary'] as List).map((e) => Muscle.values.byName(e as String)).toList(),
        equipment: Equipment.values.byName(j['equipment'] as String),
        kind: ExerciseKind.values.byName(j['kind'] as String),
        setup: j['setup'] as String,
        steps: (j['steps'] as List).cast<String>(),
        mistakes: (j['mistakes'] as List).cast<String>(),
        images: (j['images'] as List).cast<String>(),
        equivalents: (j['equivalents'] as List).cast<String>(),
        loadStepKg: (j['loadStepKg'] as num).toDouble(),
      );
}

class ExerciseCatalog {
  final List<Exercise> all;
  final Map<String, Exercise> _byId;

  ExerciseCatalog._(this.all) : _byId = {for (final e in all) e.id: e};

  factory ExerciseCatalog.fromJson(String json) {
    final list = (jsonDecode(json) as List).cast<Map<String, dynamic>>();
    return ExerciseCatalog._(list.map(Exercise.fromJson).toList());
  }

  Exercise byId(String id) {
    final e = _byId[id];
    if (e == null) throw ArgumentError('Exercício desconhecido: $id');
    return e;
  }

  List<Exercise> forMuscle(Muscle m) => all.where((e) => e.primary == m).toList();
}

Future<ExerciseCatalog> loadCatalog() async =>
    ExerciseCatalog.fromJson(await rootBundle.loadString('assets/exercises/catalog.json'));
