import 'dart:convert';

import 'package:calosnap/diary_store.dart';
import 'package:calosnap/nutrition.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Preferences implements SharedPreferencesAsync {
  final values = <String, String>{};
  final failingWrites = <String>{};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> remove(String key) async => values.remove(key);

  @override
  Future<void> setString(String key, String value) async {
    if (failingWrites.remove(key)) {
      throw StateError('Unable to write diary');
    }
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final today = DateTime(2026, 5, 2, 12);

  test(
    'lost photo source preserves the original diary day across restarts',
    () async {
      final prefs = _Preferences();
      final original = calendarDay(today, -4);
      final store = DiaryStore(prefs, now: () => today, cloudEnabled: false);
      await store.recordPhotoSource(original, MealType.dinner);
      final reopened = DiaryStore(prefs, now: () => today, cloudEnabled: false);
      expect(await reopened.readPhotoSource(), (original, MealType.dinner));
      expect(await reopened.readPhotoSource(), (original, MealType.dinner));
      await reopened.clearPhotoSource();
      expect(await reopened.readPhotoSource(), isNull);
    },
  );

  test('failed local meal save rolls back before a retry', () async {
    final prefs = _Preferences()..failingWrites.add('diary');
    final store = DiaryStore(prefs, now: () => today, cloudEnabled: false);
    Future<void> save() => store.addMeal(
      day: today,
      type: MealType.lunch,
      dishes: const [Dish('Soup', 120, Nutrition(200, 2, 3, 4))],
    );

    await expectLater(save(), throwsStateError);
    expect(store.meals(today), isEmpty);
    expect(store.streak, 0);
    await save();

    final reopened = DiaryStore(prefs, now: () => today, cloudEnabled: false);
    await reopened.load();
    expect(reopened.meals(today), hasLength(1));
  });

  test(
    'loads grapheme-length names and skips malformed diary records',
    () async {
      final prefs = _Preferences();
      final meal = Meal(
        id: 'valid',
        type: MealType.lunch,
        dishes: [Dish('👨‍🍳' * 100, 120, const Nutrition(200, 2, 3, 4))],
        loggedAt: today,
      ).toJson();
      prefs.values['diary'] = jsonEncode({
        'profile': const Profile().toJson(),
        'meals': {
          dayKey(today): [
            'malformed',
            {...meal, 'type': 'unknown'},
            meal,
          ],
          dayKey(calendarDay(today, -1)): [null],
        },
        'weights': {dayKey(today): 72, '2026-05-01': 'malformed'},
      });
      final store = DiaryStore(prefs, now: () => today, cloudEnabled: false);

      await store.load();

      expect(store.profile, isNotNull);
      expect(store.meals(today).single.dishes.single.name, '👨‍🍳' * 100);
      expect(store.streak, 1);
      expect(store.weights, {dayKey(today): 72});
    },
  );
}
