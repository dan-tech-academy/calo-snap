import 'dart:math' as math;

import 'package:characters/characters.dart';

enum Goal { lose, maintain, gain }

enum Sex { female, male }

enum Activity {
  low(1.2),
  light(1.375),
  moderate(1.55),
  high(1.725);

  const Activity(this.multiplier);
  final double multiplier;
}

class Profile {
  const Profile({
    this.sex = Sex.female,
    this.age = 28,
    this.heightCm = 168,
    this.weightKg = 72,
    this.goalKg = 66,
    this.goal = Goal.lose,
    this.paceKg = .25,
    this.activity = Activity.light,
  });

  final Sex sex;
  final int age;
  final double heightCm, weightKg, goalKg, paceKg;
  final Goal goal;
  final Activity activity;

  Profile copyWith({
    Sex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    double? goalKg,
    double? paceKg,
    Goal? goal,
    Activity? activity,
  }) => Profile(
    sex: sex ?? this.sex,
    age: age ?? this.age,
    heightCm: heightCm ?? this.heightCm,
    weightKg: weightKg ?? this.weightKg,
    goalKg: goalKg ?? this.goalKg,
    paceKg: paceKg ?? this.paceKg,
    goal: goal ?? this.goal,
    activity: activity ?? this.activity,
  );

  double get bmr =>
      10 * weightKg + 6.25 * heightCm - 5 * age + (sex == Sex.male ? 5 : -161);
  double get tdee => bmr * activity.multiplier;

  int get calorieFloor => sex == Sex.male ? 1500 : 1200;
  bool get calorieFloorApplies => _uncappedCalories < calorieFloor;
  bool get calorieFloorPreventsDeficit =>
      goal == Goal.lose && calorieFloorApplies && calorieFloor >= tdee;

  int get _uncappedCalories {
    final direction = switch (goal) {
      Goal.lose => -1,
      Goal.maintain => 0,
      Goal.gain => 1,
    };
    final adjustment = direction * math.min(paceKg * 7700 / 7, 500);
    return (tdee + adjustment).round();
  }

  Nutrition get target {
    final kcal = math.max(calorieFloor, _uncappedCalories);
    final protein = math.min(
      (weightKg * (goal == Goal.gain ? 1.8 : 1.6)).round(),
      (kcal * .35 / 4).round(),
    );
    final fat = (kcal * .28 / 9).round();
    return Nutrition(
      kcal,
      protein,
      ((kcal - protein * 4 - fat * 9) / 4).round(),
      fat,
    );
  }

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    sex: Sex.values.byName(json['sex'] as String),
    age: json['age'] as int,
    heightCm: (json['heightCm'] as num).toDouble(),
    weightKg: (json['weightKg'] as num).toDouble(),
    goalKg: (json['goalKg'] as num).toDouble(),
    paceKg: (json['paceKg'] as num).toDouble(),
    goal: Goal.values.byName(json['goal'] as String),
    activity: Activity.values.byName(json['activity'] as String),
  );

  Map<String, Object> toJson() => {
    'sex': sex.name,
    'age': age,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'goalKg': goalKg,
    'paceKg': paceKg,
    'goal': goal.name,
    'activity': activity.name,
  };
}

class Nutrition {
  const Nutrition(this.kcal, this.protein, this.carbs, this.fat);
  static const zero = Nutrition(0, 0, 0, 0);
  final int kcal, protein, carbs, fat;

  Nutrition operator +(Nutrition other) => Nutrition(
    kcal + other.kcal,
    protein + other.protein,
    carbs + other.carbs,
    fat + other.fat,
  );

  Nutrition scale(double ratio) => Nutrition(
    (kcal * ratio).round(),
    (protein * ratio).round(),
    (carbs * ratio).round(),
    (fat * ratio).round(),
  );

  factory Nutrition.fromJson(Map<String, dynamic> json) => Nutrition(
    _number(json['kcal']),
    _number(json['protein']),
    _number(json['carbs']),
    _number(json['fat']),
  );

  Map<String, Object> toJson() => {
    'kcal': kcal,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
  };
}

int _number(Object? raw, {bool positive = false}) {
  if (raw is! num || !raw.isFinite || raw < (positive ? 1 : 0)) {
    throw const FormatException('Invalid nutrition estimate');
  }
  return raw.round();
}

class Dish {
  const Dish(this.name, this.grams, this.nutrition);
  static const maxNameLength = 100;
  final String name;
  final int grams;
  final Nutrition nutrition;

  static bool validName(String name) =>
      name.trim().isNotEmpty && name.trim().characters.length <= maxNameLength;

  factory Dish.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    if (name is! String || !validName(name)) {
      throw const FormatException('Invalid dish name');
    }
    return Dish(
      name.trim(),
      _number(json['grams'], positive: true),
      Nutrition.fromJson(json),
    );
  }

  Map<String, Object> toJson() => {
    'name': name,
    'grams': grams,
    ...nutrition.toJson(),
  };

  Dish withGrams(int value) =>
      Dish(name, value, nutrition.scale(value / grams));
}

enum MealType {
  breakfast('Breakfast', 'Morning fuel'),
  lunch('Lunch', 'Midday energy'),
  dinner('Dinner', 'Evening meal'),
  snack('Snack', 'A little something');

  const MealType(this.label, this.subtitle);
  final String label, subtitle;
}

class Meal {
  const Meal({
    required this.id,
    required this.type,
    required this.dishes,
    required this.loggedAt,
    this.photoPath,
  });

  final String id;
  final MealType type;
  final List<Dish> dishes;
  final DateTime loggedAt;
  final String? photoPath;

  Nutrition get nutrition =>
      dishes.fold(Nutrition.zero, (sum, dish) => sum + dish.nutrition);

  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
    id: json['id'] as String,
    type: MealType.values.byName(json['type'] as String),
    dishes: (json['dishes'] as List)
        .map((dish) => Dish.fromJson(dish as Map<String, dynamic>))
        .toList(),
    loggedAt: DateTime.parse(json['loggedAt'] as String),
    photoPath: json['photoPath'] as String?,
  );

  Map<String, Object> toJson() => {
    'id': id,
    'type': type.name,
    'loggedAt': loggedAt.toIso8601String(),
    'dishes': dishes.map((dish) => dish.toJson()).toList(),
    'photoPath': ?photoPath,
  };
}

String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

DateTime calendarDay(DateTime day, [int offset = 0]) =>
    DateTime(day.year, day.month, day.day + offset);

int currentStreak(Set<String> loggedDays, DateTime today) {
  var day = calendarDay(today);
  if (!loggedDays.contains(dayKey(day))) day = calendarDay(day, -1);
  var streak = 0;
  while (loggedDays.contains(dayKey(day))) {
    streak++;
    day = calendarDay(day, -1);
  }
  return streak;
}
