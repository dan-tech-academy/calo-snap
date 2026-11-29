import 'dart:io';

import 'package:calosnap/meal_analysis.dart';
import 'package:calosnap/nutrition.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Mifflin-St Jeor and activity drive calorie and macro targets', () {
    const female = Profile();
    const male = Profile(
      sex: Sex.male,
      age: 30,
      weightKg: 80,
      heightCm: 180,
      goal: Goal.maintain,
      activity: Activity.moderate,
    );
    expect(female.bmr, 1469);
    expect(female.target.kcal, 1745);
    expect(male.bmr, 1780);
    expect(male.tdee, 2759);
    expect(male.target.kcal, 2759);
    final gain = male.copyWith(goal: Goal.gain, paceKg: .45).target;
    expect(gain.kcal, 3254);
    expect(gain.protein, 144);
    expect(
      gain.protein * 4 + gain.carbs * 4 + gain.fat * 9,
      closeTo(gain.kcal, 2),
    );
    expect(
      const Profile(
        age: 80,
        heightCm: 145,
        weightKg: 40,
        paceKg: .45,
        activity: Activity.low,
      ).target.kcal,
      1200,
    );
  });

  test('calorie floor can remove or reduce the planned deficit', () {
    const floorAboveMaintenance = Profile(
      age: 80,
      heightCm: 145,
      weightKg: 40,
      activity: Activity.low,
    );
    expect(floorAboveMaintenance.calorieFloorApplies, isTrue);
    expect(floorAboveMaintenance.calorieFloorPreventsDeficit, isTrue);
    final reducedDeficit = floorAboveMaintenance.copyWith(weightKg: 64);
    expect(reducedDeficit.calorieFloorApplies, isTrue);
    expect(reducedDeficit.calorieFloorPreventsDeficit, isFalse);
    expect(const Profile().calorieFloorApplies, isFalse);
  });

  test(
    'streak tolerates the current day being incomplete, but stops at a gap',
    () {
      final today = DateTime(2026, 1, 1, 23, 59);
      final logged = {'2025-12-28', '2025-12-30', '2025-12-31'};
      expect(currentStreak(logged, today), 2);
      expect(currentStreak({...logged, '2026-01-01'}, today), 3);
      expect(currentStreak(logged, DateTime(2026, 1, 2)), 0);
    },
  );

  test('structured meal fixture parses and portions proportionally change nutrients', () {
    final fixture = File('test/fixtures/meal_estimate.json').readAsStringSync();
    final dishes = parseMealAnalysis(fixture);
    expect(dishes.map((dish) => dish.name), [
      'Grilled chicken breast',
      'Quinoa & greens',
      'Avocado',
    ]);
    final half = dishes.first.withGrams(70);
    expect(half.grams, 70);
    expect(half.nutrition.kcal, 116);
    expect(half.nutrition.protein, 22);
    expect(
      dishes.fold(Nutrition.zero, (sum, dish) => sum + dish.nutrition).kcal,
      551,
    );
  });

  test('rejects invalid AI estimates and no-food images', () {
    expect(() => parseMealAnalysis('{"dishes":[]}'), throwsFormatException);
    expect(() => parseMealAnalysis('{"dishes":[42]}'), throwsFormatException);
    expect(
      () => parseMealAnalysis(
        '{"dishes":[{"name":"Soup","grams":-2,"kcal":100,"protein":3,"carbs":4,"fat":5}]}',
      ),
      throwsFormatException,
    );
    expect(
      () => parseMealAnalysis(
        '{"dishes":[{"name":"Soup","grams":5000,"kcal":100,"protein":3,"carbs":4,"fat":5}]}',
      ),
      throwsFormatException,
    );
  });
}
