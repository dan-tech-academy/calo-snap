import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'meal_analysis.dart';
import 'nutrition.dart';

class DiaryStore extends ChangeNotifier {
  DiaryStore(this._prefs, {required this.now, this.cloudEnabled = true});

  final SharedPreferencesAsync _prefs;
  final DateTime Function() now;
  final bool cloudEnabled;
  final Map<String, List<Meal>> _meals = {};
  final Map<String, double> _weights = {};
  Profile? _profile;
  DocumentReference<Map<String, dynamic>>? _remote;
  FirebaseStorage? _storage;
  MealAnalyzer? analyzer;
  String? cloudNotice;

  Profile? get profile => _profile;
  Map<String, double> get weights => Map.unmodifiable(_weights);
  List<Meal> meals(DateTime day) =>
      List.unmodifiable(_meals[dayKey(day)] ?? []);
  Nutrition totals(DateTime day) =>
      meals(day).fold(Nutrition.zero, (total, meal) => total + meal.nutrition);
  int get streak => currentStreak(_meals.keys.toSet(), now());

  Future<void> load() async {
    final saved = await _prefs.getString('diary');
    if (saved != null) {
      final json = _readRecord(() => jsonDecode(saved) as Map<String, dynamic>);
      if (json?['profile'] case final Map<String, dynamic> profile) {
        _profile = _readRecord(() => Profile.fromJson(profile));
      }
      if (json?['meals'] case final Map<String, dynamic> meals) {
        for (final MapEntry(key: day, value: records) in meals.entries) {
          if (records is! List) continue;
          final entries = records
              .map(
                (record) => _readRecord(
                  () => Meal.fromJson(record as Map<String, dynamic>),
                ),
              )
              .whereType<Meal>()
              .where((meal) => meal.dishes.isNotEmpty)
              .toList();
          if (entries.isNotEmpty) _meals[day] = entries;
        }
      }
      if (json?['weights'] case final Map<String, dynamic> weights) {
        for (final MapEntry(key: day, value: weight) in weights.entries) {
          if (weight is num && weight.isFinite && weight > 0) {
            _weights[day] = weight.toDouble();
          }
        }
      }
    }

    if (!cloudEnabled) return;
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options.projectId.isEmpty ||
          options.apiKey.isEmpty ||
          options.appId.isEmpty) {
        return;
      }
      await _connect(options).timeout(const Duration(seconds: 8));
    } catch (_) {
      cloudNotice =
          'Cloud sync unavailable. New entries are saved on this device.';
    }
  }

  T? _readRecord<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    } on ArgumentError {
      return null;
    }
  }

  Future<void> _connect(FirebaseOptions options) async {
    final app = await Firebase.initializeApp(options: options);
    final auth = FirebaseAuth.instanceFor(app: app);
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    if (user == null) throw StateError('Firebase did not return a guest user');
    final remote = FirebaseFirestore.instanceFor(app: app)
        .collection('users')
        .doc(user.uid);
    final docs = await Future.wait([
      remote.get(),
      remote.collection('weights').get(),
      remote.collection('days').get(),
    ]);
    final cloudProfile = (docs[0] as DocumentSnapshot<Map<String, dynamic>>)
        .data()?['profile'];
    final cloudWeights = (docs[1] as QuerySnapshot<Map<String, dynamic>>).docs;
    final cloudDays = (docs[2] as QuerySnapshot<Map<String, dynamic>>).docs;
    final cloudMeals = await Future.wait(
      cloudDays.map((day) => day.reference.collection('meals').get()),
    );

    if (cloudProfile is Map<String, dynamic>) {
      _profile ??= Profile.fromJson(cloudProfile);
    }
    for (final weight in cloudWeights) {
      _weights.putIfAbsent(
        weight.id,
        () => (weight.data()['kg'] as num).toDouble(),
      );
    }
    for (var i = 0; i < cloudDays.length; i++) {
      final entries = _meals.putIfAbsent(cloudDays[i].id, () => []);
      for (final doc in cloudMeals[i].docs) {
        if (!entries.any((meal) => meal.id == doc.id)) {
          entries.add(Meal.fromJson(doc.data()));
        }
      }
      if (entries.isEmpty) _meals.remove(cloudDays[i].id);
    }

    _remote = remote;
    _storage = FirebaseStorage.instanceFor(app: app);
    analyzer = MealAnalyzer(app);
    cloudNotice = null;
    await _persist();
    notifyListeners();
  }

  Future<void> _pendingSave = Future<void>.value();

  Future<void> _persist({VoidCallback? apply, VoidCallback? rollback}) {
    return _pendingSave = _pendingSave
        .then<void>((_) {}, onError: (Object _) {})
        .then((_) async {
          apply?.call();
          try {
            final snapshot = jsonEncode({
              'profile': _profile?.toJson(),
              'meals': _meals.map(
                (key, value) =>
                    MapEntry(key, value.map((meal) => meal.toJson()).toList()),
              ),
              'weights': _weights,
            });
            await _prefs.setString('diary', snapshot);
          } catch (_) {
            rollback?.call();
            rethrow;
          }
        });
  }

  Future<void> completeOnboarding(Profile profile) async {
    _profile = profile;
    final day = dayKey(now());
    _weights.putIfAbsent(day, () => profile.weightKg);
    await _persist();
    notifyListeners();
    final remote = _remote;
    if (remote != null) {
      final batch = remote.firestore.batch()
        ..set(remote, {'profile': profile.toJson()}, SetOptions(merge: true))
        ..set(remote.collection('weights').doc(day), {'kg': _weights[day]});
      unawaited(_sync(batch.commit));
    }
  }

  Future<void> addMeal({
    required DateTime day,
    required MealType type,
    required List<Dish> dishes,
    Uint8List? photo,
    String? mimeType,
  }) async {
    final timestamp = now();
    final key = dayKey(day);
    final id = timestamp.microsecondsSinceEpoch.toString();
    final remote = _remote;
    final storage = _storage;
    final meal = Meal(
      id: id,
      type: type,
      dishes: List.unmodifiable(dishes),
      loggedAt: timestamp,
    );
    await _persist(
      apply: () => _meals.putIfAbsent(key, () => []).add(meal),
      rollback: () {
        final entries = _meals[key]!;
        entries.remove(meal);
        if (entries.isEmpty) _meals.remove(key);
      },
    );
    notifyListeners();
    if (remote != null) {
      unawaited(
        _sync(() async {
          final day = remote.collection('days').doc(key);
          final mealDoc = day.collection('meals').doc(id);
          final batch = remote.firestore.batch()
            ..set(day, {'date': key})
            ..set(mealDoc, meal.toJson());
          await batch.commit();
          if (storage == null || photo == null || mimeType == null) return;
          final path = 'users/${remote.id}/meals/$key/$id';
          await storage
              .ref(path)
              .putData(photo, SettableMetadata(contentType: mimeType));
          await mealDoc.update({'photoPath': path});
        }),
      );
    }
  }

  Future<void> logWeight(double kg) async {
    final day = dayKey(now());
    _weights[day] = kg;
    await _persist();
    notifyListeners();
    final remote = _remote;
    if (remote != null) {
      unawaited(
        _sync(() => remote.collection('weights').doc(day).set({'kg': kg})),
      );
    }
  }

  Future<void> _sync(Future<void> Function() operation) async {
    try {
      await operation();
    } catch (_) {
      cloudNotice = 'Some entries could not sync and remain on this device.';
      notifyListeners();
    }
  }
}
