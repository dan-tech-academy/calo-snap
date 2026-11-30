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
import 'meal_photo_outbox.dart';
import 'nutrition.dart';

class DiaryStore extends ChangeNotifier {
  DiaryStore(this._prefs, {required this.now, this.cloudEnabled = true});

  final SharedPreferencesAsync _prefs;
  final DateTime Function() now;
  final bool cloudEnabled;
  final Map<String, List<Meal>> _meals = {};
  final Map<String, double> _weights = {};
  final _photoOutbox = MealPhotoOutbox();
  final _pendingPhotos = <String, _PendingPhoto>{};
  final _uploading = <String>{};
  Profile? _profile;
  DocumentReference<Map<String, dynamic>>? _remote;
  Future<void>? _connecting;
  FirebaseStorage? _storage;
  MealAnalyzer? analyzer;
  String? _cloudNotice;
  bool _photoSyncFailed = false;

  static const _syncWarning =
      'Some entries could not sync and remain on this device.';

  String? get cloudNotice =>
      _cloudNotice ?? (_photoSyncFailed ? _syncWarning : null);

  Profile? get profile => _profile;
  Map<String, double> get weights => Map.unmodifiable(_weights);
  List<Meal> meals(DateTime day) =>
      List.unmodifiable(_meals[dayKey(day)] ?? []);
  Nutrition totals(DateTime day) =>
      meals(day).fold(Nutrition.zero, (total, meal) => total + meal.nutrition);
  int get streak => currentStreak(_meals.keys.toSet(), now());

  static const _photoSourceKey = 'pendingPhotoSource';

  Future<void> recordPhotoSource(DateTime day, MealType type) =>
      _prefs.setString(_photoSourceKey, '${dayKey(day)}|${type.name}');

  Future<void> clearPhotoSource() => _prefs.remove(_photoSourceKey);

  Future<(DateTime, MealType)?> readPhotoSource() async {
    final value = await _prefs.getString(_photoSourceKey);
    if (value == null) return null;
    return switch (value.split('|')) {
      [final day, final type] => _readRecord(
        () => (DateTime.parse(day), MealType.values.byName(type)),
      ),
      _ => null,
    };
  }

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
      if (json?['pendingPhotos'] case final List<dynamic> photos) {
        for (final record in photos) {
          final photo = _readRecord(
            () => _PendingPhoto.fromJson(record as Map<String, dynamic>),
          );
          if (photo != null) _pendingPhotos[photo.id] = photo;
        }
      }
    }

    if (!cloudEnabled) return;
    if (_profile == null) {
      await _connectIfConfigured();
    } else {
      unawaited(_connectIfConfigured());
    }
  }

  Future<void> _connectIfConfigured() async {
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options.projectId.isEmpty ||
          options.apiKey.isEmpty ||
          options.appId.isEmpty) {
        return;
      }
      final connecting = _connect(options);
      _connecting = connecting;
      await connecting.timeout(const Duration(seconds: 8));
    } catch (_) {
      _cloudNotice =
          'Cloud sync unavailable. New entries are saved on this device.';
      notifyListeners();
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

    if (_profile == null) {
      final cloudProfile = (await remote.get()).data()?['profile'];
      if (cloudProfile is Map<String, dynamic>) {
        _profile ??= _readRecord(() => Profile.fromJson(cloudProfile));
      }
    }

    _remote = remote;
    _storage = FirebaseStorage.instanceFor(app: app);
    analyzer = MealAnalyzer(app);
    _cloudNotice = null;
    notifyListeners();
    retryPendingPhotos();
    unawaited(_sync(() => _refreshHistory(remote)));
  }

  void retryPendingPhotos() {
    final remote = _remote;
    if (remote == null) return;
    for (final photo in _pendingPhotos.values.toList()) {
      _retryPhoto(remote, photo);
    }
  }

  Future<void> _refreshHistory(
    DocumentReference<Map<String, dynamic>> remote,
  ) async {
    final docs = await Future.wait([
      remote.collection('weights').get(),
      remote.collection('days').get(),
    ]);
    final cloudWeights = docs[0].docs;
    final cloudDays = docs[1].docs;
    final cloudMeals = await Future.wait(
      cloudDays.map((day) => day.reference.collection('meals').get()),
    );

    for (final weight in cloudWeights) {
      final kg = weight.data()['kg'];
      if (kg is num && kg.isFinite && kg > 0) {
        _weights.putIfAbsent(weight.id, () => kg.toDouble());
      }
    }
    for (var i = 0; i < cloudDays.length; i++) {
      final entries = _meals.putIfAbsent(cloudDays[i].id, () => []);
      for (final doc in cloudMeals[i].docs) {
        if (!entries.any((meal) => meal.id == doc.id)) {
          final meal = _readRecord(() => Meal.fromJson(doc.data()));
          if (meal != null && meal.dishes.isNotEmpty) entries.add(meal);
        }
      }
      if (entries.isEmpty) _meals.remove(cloudDays[i].id);
    }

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
              'pendingPhotos': _pendingPhotos.values
                  .map((photo) => photo.toJson())
                  .toList(),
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
    final kg = _weights[day];
    _syncWhenConnected((remote) {
      final batch = remote.firestore.batch()
        ..set(remote, {'profile': profile.toJson()}, SetOptions(merge: true))
        ..set(remote.collection('weights').doc(day), {'kg': kg});
      return batch.commit();
    });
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
    final meal = Meal(
      id: id,
      type: type,
      dishes: List.unmodifiable(dishes),
      loggedAt: timestamp,
    );
    final pending = remote != null && photo != null && mimeType != null
        ? _PendingPhoto(remote.id, key, id, mimeType)
        : null;
    try {
      if (pending != null) {
        await _photoOutbox.stage(
          pending.owner,
          key,
          id,
          pending.mimeType,
          photo!,
        );
      }
      await _persist(
        apply: () {
          _meals.putIfAbsent(key, () => []).add(meal);
          if (pending != null) _pendingPhotos[id] = pending;
        },
        rollback: () {
          final entries = _meals[key]!;
          entries.remove(meal);
          if (entries.isEmpty) _meals.remove(key);
          if (pending != null) _pendingPhotos.remove(id);
        },
      );
    } catch (_) {
      if (pending != null) await _discardPhoto(pending);
      rethrow;
    }
    notifyListeners();
    if (remote != null && pending != null) {
      _retryPhoto(remote, pending);
    } else {
      _syncWhenConnected((remote) => _writeMeal(remote, key, meal));
    }
  }

  DocumentReference<Map<String, dynamic>> _mealDoc(
    DocumentReference<Map<String, dynamic>> remote,
    String day,
    String id,
  ) => remote.collection('days').doc(day).collection('meals').doc(id);

  Future<void> _writeMeal(
    DocumentReference<Map<String, dynamic>> remote,
    String day,
    Meal meal,
  ) {
    final batch = remote.firestore.batch()
      ..set(remote.collection('days').doc(day), {'date': day})
      ..set(
        _mealDoc(remote, day, meal.id),
        meal.toJson(),
        SetOptions(merge: true),
      );
    return batch.commit();
  }

  void _retryPhoto(
    DocumentReference<Map<String, dynamic>> remote,
    _PendingPhoto photo,
  ) {
    final storage = _storage;
    final meal = _meals[photo.day]
        ?.where((meal) => meal.id == photo.id)
        .firstOrNull;
    if (storage == null ||
        meal == null ||
        remote.id != photo.owner ||
        !_uploading.add(photo.id)) {
      return;
    }
    unawaited(
      _sync(() async {
        try {
          await _writeMeal(remote, photo.day, meal);
          final bytes = await _photoOutbox.read(
            photo.owner,
            photo.day,
            photo.id,
            photo.mimeType,
          );
          final path = 'users/${photo.owner}/meals/${photo.day}/${photo.id}';
          await storage
              .ref(path)
              .putData(bytes, SettableMetadata(contentType: photo.mimeType));
          await _mealDoc(
            remote,
            photo.day,
            photo.id,
          ).update({'photoPath': path});
          await _persist(
            apply: () => _pendingPhotos.remove(photo.id),
            rollback: () => _pendingPhotos[photo.id] = photo,
          );
          await _discardPhoto(photo);
        } finally {
          _uploading.remove(photo.id);
          if (_photoSyncFailed &&
              _pendingPhotos.isEmpty &&
              _uploading.isEmpty) {
            _photoSyncFailed = false;
            notifyListeners();
          }
        }
      }, photo: true),
    );
  }

  Future<void> _discardPhoto(_PendingPhoto photo) async {
    try {
      await _photoOutbox.discard(
        photo.owner,
        photo.day,
        photo.id,
        photo.mimeType,
      );
    } catch (_) {
      // A cleanup failure must not change the result of the diary write.
    }
  }

  Future<void> logWeight(double kg) async {
    final day = dayKey(now());
    _weights[day] = kg;
    await _persist();
    notifyListeners();
    _syncWhenConnected(
      (remote) => remote.collection('weights').doc(day).set({'kg': kg}),
    );
  }

  void _syncWhenConnected(
    Future<void> Function(DocumentReference<Map<String, dynamic>>) operation,
  ) {
    final connecting = _connecting;
    if (_remote == null && connecting == null) return;
    unawaited(
      _sync(() async {
        if (_remote == null) {
          try {
            await connecting;
          } catch (_) {
            return; // Startup already reports connection failures.
          }
        }
        final remote = _remote;
        if (remote != null) await operation(remote);
      }),
    );
  }

  Future<void> _sync(
    Future<void> Function() operation, {
    bool photo = false,
  }) async {
    try {
      await operation();
    } catch (_) {
      if (photo) {
        _photoSyncFailed = true;
      } else {
        _cloudNotice = _syncWarning;
      }
      notifyListeners();
    }
  }
}

class _PendingPhoto {
  const _PendingPhoto(this.owner, this.day, this.id, this.mimeType);

  final String owner, day, id, mimeType;

  factory _PendingPhoto.fromJson(Map<String, dynamic> json) => _PendingPhoto(
    json['owner'] as String,
    json['day'] as String,
    json['id'] as String,
    json['mimeType'] as String,
  );

  Map<String, Object> toJson() => {
    'owner': owner,
    'day': day,
    'id': id,
    'mimeType': mimeType,
  };
}
