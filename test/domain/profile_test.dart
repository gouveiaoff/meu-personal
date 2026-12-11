import 'package:flutter_test/flutter_test.dart';
import 'package:meu_personal/domain/profile.dart';

Profile sampleProfile() => Profile(
      name: 'Kaio',
      age: 25,
      sex: Sex.masculino,
      heightCm: 178,
      weightKg: 72.4,
      experience: Experience.iniciante,
      trainingWeekdays: {1, 2, 3, 4, 5},
      sessionMinutes: 60,
      focuses: [Muscle.gluteos, Muscle.abdomen, Muscle.peitoral],
      gymMinute: 360,
      workMinute: 540,
      mealsPerDay: 5,
      excludedFoods: ['peixe'],
      budget: true,
      startDate: DateTime(2026, 12, 10),
    );

void main() {
  test('perfil faz ida e volta pelo JSON', () {
    final p = sampleProfile();
    final back = Profile.fromJson(p.toJson());
    expect(back.toJson(), p.toJson());
    expect(back.focuses, [Muscle.gluteos, Muscle.abdomen, Muscle.peitoral]);
    expect(back.startDate, DateTime(2026, 12, 10));
  });

  test('nomes dos músculos em português', () {
    expect(Muscle.gluteos.label, 'Glúteos');
    expect(Muscle.abdomen.label, 'Abdômen');
    expect(Muscle.bracos.label, 'Braços');
  });

  test('copyWith troca só o que foi pedido', () {
    final p = sampleProfile().copyWith(weightKg: 75);
    expect(p.weightKg, 75);
    expect(p.name, 'Kaio');
  });
}
