enum Experience { iniciante, intermediario, avancado }

enum Sex { masculino, feminino }

enum Muscle {
  gluteos('Glúteos'),
  abdomen('Abdômen'),
  peitoral('Peitoral'),
  costas('Costas'),
  ombros('Ombros'),
  bracos('Braços'),
  coxas('Coxas'),
  panturrilha('Panturrilha');

  const Muscle(this.label);
  final String label;
}

/// Respostas do questionário. Horários em minutos desde a meia-noite.
class Profile {
  final String name;
  final int age;
  final Sex sex;
  final int heightCm;
  final double weightKg;
  final Experience experience;

  /// 1 = segunda ... 7 = domingo.
  final Set<int> trainingWeekdays;
  final int sessionMinutes;
  final List<Muscle> focuses;
  final int gymMinute;
  final int workMinute;
  final int mealsPerDay;
  final List<String> excludedFoods;
  final bool budget;
  final DateTime startDate;

  const Profile({
    required this.name,
    required this.age,
    required this.sex,
    required this.heightCm,
    required this.weightKg,
    required this.experience,
    required this.trainingWeekdays,
    required this.sessionMinutes,
    required this.focuses,
    required this.gymMinute,
    required this.workMinute,
    required this.mealsPerDay,
    required this.excludedFoods,
    required this.budget,
    required this.startDate,
  });

  Profile copyWith({
    String? name,
    int? age,
    Sex? sex,
    int? heightCm,
    double? weightKg,
    Experience? experience,
    Set<int>? trainingWeekdays,
    int? sessionMinutes,
    List<Muscle>? focuses,
    int? gymMinute,
    int? workMinute,
    int? mealsPerDay,
    List<String>? excludedFoods,
    bool? budget,
    DateTime? startDate,
  }) =>
      Profile(
        name: name ?? this.name,
        age: age ?? this.age,
        sex: sex ?? this.sex,
        heightCm: heightCm ?? this.heightCm,
        weightKg: weightKg ?? this.weightKg,
        experience: experience ?? this.experience,
        trainingWeekdays: trainingWeekdays ?? this.trainingWeekdays,
        sessionMinutes: sessionMinutes ?? this.sessionMinutes,
        focuses: focuses ?? this.focuses,
        gymMinute: gymMinute ?? this.gymMinute,
        workMinute: workMinute ?? this.workMinute,
        mealsPerDay: mealsPerDay ?? this.mealsPerDay,
        excludedFoods: excludedFoods ?? this.excludedFoods,
        budget: budget ?? this.budget,
        startDate: startDate ?? this.startDate,
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'sex': sex.name,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'experience': experience.name,
        'trainingWeekdays': (trainingWeekdays.toList()..sort()),
        'sessionMinutes': sessionMinutes,
        'focuses': focuses.map((m) => m.name).toList(),
        'gymMinute': gymMinute,
        'workMinute': workMinute,
        'mealsPerDay': mealsPerDay,
        'excludedFoods': excludedFoods,
        'budget': budget,
        'startDate': _date(startDate),
      };

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        name: j['name'] as String,
        age: j['age'] as int,
        sex: Sex.values.byName(j['sex'] as String),
        heightCm: j['heightCm'] as int,
        weightKg: (j['weightKg'] as num).toDouble(),
        experience: Experience.values.byName(j['experience'] as String),
        trainingWeekdays: (j['trainingWeekdays'] as List).cast<int>().toSet(),
        sessionMinutes: j['sessionMinutes'] as int,
        focuses: (j['focuses'] as List).map((e) => Muscle.values.byName(e as String)).toList(),
        gymMinute: j['gymMinute'] as int,
        workMinute: j['workMinute'] as int,
        mealsPerDay: j['mealsPerDay'] as int,
        excludedFoods: (j['excludedFoods'] as List).cast<String>(),
        budget: j['budget'] as bool,
        startDate: DateTime.parse(j['startDate'] as String),
      );
}

String _date(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
