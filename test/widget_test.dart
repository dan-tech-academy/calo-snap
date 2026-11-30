import 'dart:async';
import 'dart:convert';

import 'package:calosnap/design.dart';
import 'package:calosnap/diary_store.dart';
import 'package:calosnap/habit_services.dart';
import 'package:calosnap/main.dart';
import 'package:calosnap/nutrition.dart';
import 'package:calosnap/paywall.dart';
import 'package:calosnap/purchases.dart';
import 'package:calosnap/scan_screen.dart';
import 'package:calosnap/weight_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryPreferences implements SharedPreferencesAsync {
  final _values = <String, String>{};

  @override
  Future<String?> getString(String key) async => _values[key];

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ResumeDiaryStore extends DiaryStore {
  _ResumeDiaryStore(super.prefs)
    : super(now: () => DateTime(2026, 5, 2, 12), cloudEnabled: false);

  var retryCount = 0;

  @override
  void retryPendingPhotos() => retryCount++;
}

class _FakeReminders extends MealReminders {
  _FakeReminders() : super(_MemoryPreferences());

  bool? savedEnabled;
  bool canSave = false;

  @override
  Future<(bool, List<int>)> read() async => (false, [480, 750, 1140]);

  @override
  Future<bool> configure(bool enabled, List<int> minutes) async {
    savedEnabled = enabled;
    return canSave;
  }
}

class _FakePurchases extends PurchaseService {
  _FakePurchases([this._active]);

  bool? _active;
  PurchaseOutcome nextPurchase = PurchaseOutcome.cancelled;
  SubscriptionPlan? purchasedPlan;
  Future<void>? pendingRefresh;
  bool? statusOnRefresh;
  Object? offerError;
  int offerLoads = 0;
  int manageCount = 0;

  @override
  bool? get proStatus => _active;

  void setPro(bool active) {
    if (active == _active) return;
    _active = active;
    notifyListeners();
  }

  @override
  Future<void> refresh() async {
    await pendingRefresh;
    _active = statusOnRefresh ?? _active ?? false;
  }

  @override
  Future<Map<SubscriptionPlan, SubscriptionOffer>> loadOffers() async {
    offerLoads++;
    if (offerError case final error?) throw error;
    return const {
      SubscriptionPlan.yearly: SubscriptionOffer('€38.99'),
      SubscriptionPlan.monthly: SubscriptionOffer('€6.99', trial: '1 week'),
    };
  }

  @override
  Future<PurchaseOutcome> subscribe(SubscriptionPlan plan) async {
    purchasedPlan = plan;
    if (nextPurchase == PurchaseOutcome.active) setPro(true);
    return nextPurchase;
  }

  @override
  Future<PurchaseOutcome> restore() async {
    setPro(true);
    return PurchaseOutcome.active;
  }

  @override
  Future<void> manageSubscription() async {
    manageCount++;
  }
}

class _DelayedPreferences extends _MemoryPreferences {
  final ready = Completer<void>();

  @override
  Future<String?> getString(String key) async {
    await ready.future;
    return super.getString(key);
  }

  @override
  Future<void> remove(String key) async => _values.remove(key);
}

class _FailingCleanupPreferences extends _MemoryPreferences {
  @override
  Future<void> remove(String key) async => throw StateError('Cleanup failed');
}

class _LostPhotoPicker extends ImagePicker {
  @override
  Future<LostDataResponse> retrieveLostData() async => LostDataResponse(
    files: [
      XFile.fromData(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAACklEQVR4nGMAAQAABQABDQottAAAAABJRU5ErkJggg==',
        ),
      ),
    ],
  );
}

void main() {
  for (final active in [false, true]) {
    testWidgets(
      'the paywall recovers from unknown status when Pro is $active',
      (tester) async {
        final firstRefresh = Completer<void>();
        final purchases = _FakePurchases()
          ..pendingRefresh = firstRefresh.future;
        var unlocks = 0;
        await tester.pumpWidget(
          MaterialApp(
            home: PurchasePaywall(
              purchases: purchases,
              onUnlocked: () async {
                unlocks++;
              },
            ),
          ),
        );

        final subscribe = find.widgetWithText(PrimaryButton, 'Subscribe');
        expect(tester.widget<PrimaryButton>(subscribe).onPressed, isNull);
        expect(purchases.offerLoads, 0);
        firstRefresh.completeError(StateError('Store offline'));
        await tester.pumpAndSettle();
        expect(
          find.text('Could not check your subscription status.'),
          findsOneWidget,
        );
        expect(tester.widget<PrimaryButton>(subscribe).onPressed, isNull);

        purchases.setPro(active);
        await tester.pumpAndSettle();
        expect(find.text('Retry'), findsNothing);
        expect(unlocks, active ? 1 : 0);
        expect(purchases.offerLoads, active ? 0 : 1);
        if (active) {
          expect(subscribe, findsNothing);
        } else {
          expect(tester.widget<PrimaryButton>(subscribe).onPressed, isNotNull);
        }
      },
    );
  }

  testWidgets('Retry discovers newly active Pro without a store push update', (
    tester,
  ) async {
    final purchases = _FakePurchases()
      ..offerError = StateError('Store offline');
    var unlocked = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PurchasePaywall(
          purchases: purchases,
          onUnlocked: () async {
            unlocked++;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load store offers.'), findsOneWidget);
    expect(purchases.offerLoads, 1);
    expect(unlocked, 0);

    purchases.statusOnRefresh = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(unlocked, 1);
    expect(purchases.offerLoads, 1);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets(
    'paywall displays localized offers and handles cancellation, pending and restore',
    (tester) async {
      final purchases = _FakePurchases();
      var unlocked = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PurchasePaywall(
            purchases: purchases,
            onUnlocked: () async {
              unlocked++;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Yearly · €38.99 / year'), findsOneWidget);
      expect(find.text('Subscribe'), findsOneWidget);
      await tester.tap(find.text('Monthly · €6.99 / month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Start 1-week free trial'));
      await tester.pumpAndSettle();
      expect(purchases.purchasedPlan, SubscriptionPlan.monthly);
      expect(unlocked, 0);
      purchases.nextPurchase = PurchaseOutcome.pending;
      await tester.tap(find.text('Start 1-week free trial'));
      await tester.pumpAndSettle();
      expect(
        find.text('Payment pending. Pro opens after approval.'),
        findsOneWidget,
      );
      expect(unlocked, 0);
      await tester.tap(find.text('Restore purchases'));
      await tester.pumpAndSettle();
      expect(unlocked, 1);
    },
  );

  testWidgets('manual logging stays free and camera follows live entitlement', (
    tester,
  ) async {
    final store = _ResumeDiaryStore(_MemoryPreferences());
    final purchases = _FakePurchases();
    await store.completeOnboarding(const Profile());
    await tester.pumpWidget(
      CaloSnap(store: store, startup: store.load(), purchases: purchases),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage subscription'));
    await tester.pumpAndSettle();
    expect(purchases.manageCount, 1);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log meal'));
    await tester.pumpAndSettle();
    expect(find.text('Add a dish manually'), findsOneWidget);
    expect(find.text('Take a photo'), findsNothing);
    purchases.setPro(true);
    await tester.pumpAndSettle();
    expect(find.text('Take a photo'), findsOneWidget);
    purchases.setPro(false);
    await tester.pumpAndSettle();
    expect(find.text('Take a photo'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the bundled Inter OFL is registered with Flutter', (
    tester,
  ) async {
    registerInterLicense();
    final notice = await tester.runAsync(() async {
      final license = await LicenseRegistry.licenses.firstWhere(
        (entry) => entry.packages.contains('Inter'),
      );
      return license.paragraphs.map((paragraph) => paragraph.text).join(' ');
    });
    expect(notice, contains('SIL OPEN FONT LICENSE'));
  });

  testWidgets(
    'Done saves reminder edits, but does not resave unchanged settings',
    (tester) async {
      final reminders = _FakeReminders();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showAppleSheet<void>(
                  context,
                  (_) => ReminderScreen(reminders: reminders),
                ),
                child: const Text('Open reminders'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Meal reminders'), findsNothing);
      expect(reminders.savedEnabled, isNull);

      await tester.tap(find.text('Open reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Meal reminders'), findsNothing);
      expect(reminders.savedEnabled, isNull);

      await tester.tap(find.text('Open reminders'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(CupertinoSwitch));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(reminders.savedEnabled, isTrue);
      expect(find.textContaining('Allow notifications'), findsOneWidget);
      reminders.canSave = true;
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Meal reminders'), findsNothing);
    },
  );

  testWidgets('the reminder label toggles the accessible switch row', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ReminderScreen(reminders: _FakeReminders())),
      ),
    );
    await tester.pumpAndSettle();
    final label = find.text('Daily meal reminders');
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(
      tester.widget<CupertinoSwitch>(find.byType(CupertinoSwitch)).value,
      isTrue,
    );
    expect(
      tester.getSemantics(label),
      isSemantics(
        label: 'Daily meal reminders',
        hasToggledState: true,
        isToggled: true,
        hasTapAction: true,
      ),
    );
  });

  testWidgets('the diary uses system brightness and the Apple palette', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    final store = _ResumeDiaryStore(_MemoryPreferences());
    await store.completeOnboarding(const Profile());
    await tester.pumpWidget(
      CaloSnap(
        store: store,
        startup: store.load(),
        purchases: PreviewPurchaseService(),
      ),
    );
    await tester.pumpAndSettle();
    final diary = tester.element(find.byType(ApplePage).first);
    expect(diary.apple.background, const Color(0xFF000000));
    expect(diary.apple.orange, const Color(0xFFFF9F0A));
    dispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(diary.apple.background, const Color(0xFFF2F2F7));
    expect(diary.apple.orange, const Color(0xFFFF9500));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Progress uses contrasting dark segment and weekday labels', (
    tester,
  ) async {
    final store = _ResumeDiaryStore(_MemoryPreferences());
    await store.completeOnboarding(const Profile());
    await tester.pumpWidget(
      MaterialApp(
        theme: appleTheme(Brightness.dark, TargetPlatform.android),
        home: Scaffold(body: WeightScreen(store: store)),
      ),
    );
    final segments = find.byType(AppleSegments<bool>);
    final track = tester.widget<DecoratedBox>(
      find.descendant(of: segments, matching: find.byType(DecoratedBox)).first,
    );
    final thumb = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(AnimatedAlign),
        matching: find.byType(DecoratedBox),
      ),
    );
    final trackColor = Color.alphaBlend(
      (track.decoration as ShapeDecoration).color!,
      tester.element(segments).apple.card,
    );
    final thumbColor = Color.alphaBlend(
      (thumb.decoration as ShapeDecoration).color!,
      trackColor,
    );
    final contrast =
        (thumbColor.computeLuminance() + .05) /
        (trackColor.computeLuminance() + .05);
    expect(contrast, greaterThanOrEqualTo(3));
    final day = tester.widget<Text>(find.text('Sat'));
    expect(day.style?.color, const Color(0xFFAEAEB2));
    expect(day.style?.fontWeight, FontWeight.w600);
  });

  testWidgets('shows a recovered photo even if clearing its source fails', (
    tester,
  ) async {
    final today = DateTime(2026, 5, 2);
    final store = DiaryStore(
      _FailingCleanupPreferences(),
      now: () => today,
      cloudEnabled: false,
    );
    await store.recordPhotoSource(calendarDay(today, -1), MealType.dinner);
    await tester.pumpWidget(
      MaterialApp(
        home: ScanScreen(
          store: store,
          day: today,
          mealType: MealType.lunch,
          purchases: _FakePurchases(true),
          imagePicker: _LostPhotoPicker(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Recovered photo · logs to May 1, 2026.'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('closing a scan while reading its source preserves the date', (
    tester,
  ) async {
    final prefs = _DelayedPreferences();
    final today = DateTime(2026, 5, 2);
    final sourceDay = calendarDay(today, -1);
    final store = DiaryStore(prefs, now: () => today, cloudEnabled: false);
    await store.recordPhotoSource(sourceDay, MealType.dinner);
    await tester.pumpWidget(
      MaterialApp(
        home: ScanScreen(
          store: store,
          day: today,
          mealType: MealType.lunch,
          purchases: _FakePurchases(true),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
    prefs.ready.complete();
    await tester.pump();
    expect(await store.readPhotoSource(), (sourceDay, MealType.dinner));
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('resuming the diary retries pending photo uploads', (
    tester,
  ) async {
    final store = _ResumeDiaryStore(_MemoryPreferences());
    await store.completeOnboarding(const Profile());
    await tester.pumpWidget(
      CaloSnap(
        store: store,
        startup: store.load(),
        purchases: PreviewPurchaseService(),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(store.retryCount, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(store.retryCount, 1);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'builds a plan, previews billing, and logs an edited sample meal offline',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(411, 914);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final preferences = _MemoryPreferences();
      final store = DiaryStore(
        preferences,
        now: () => DateTime(2026, 5, 2, 12),
        cloudEnabled: false,
      );
      await tester.pumpWidget(
        CaloSnap(
          store: store,
          startup: store.load(),
          purchases: PreviewPurchaseService(),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> tap(String label) async {
        await tester.tap(find.text(label).first);
        await tester.pumpAndSettle();
      }

      Future<void> tapAndCheckSlide(Finder button, int direction) async {
        await tester.tap(button);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 45));
        final translated = find.descendant(
          of: find.byType(AppleContentTransition),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is FractionalTranslation &&
                widget.translation.dx * direction > 0 &&
                widget.child is Opacity &&
                (widget.child as Opacity).opacity < 1,
          ),
        );
        expect(translated, findsOneWidget);
        await tester.pumpAndSettle();
      }

      expect(find.text('Eat well.\nSnap easy.'), findsOneWidget);
      await tapAndCheckSlide(find.text('Get started'), 1);
      await tapAndCheckSlide(find.byTooltip('Back'), -1);
      expect(find.text('Eat well.\nSnap easy.'), findsOneWidget);
      await tap('Get started');
      await tap('Continue');
      await tap('Continue');
      await tap('Build my plan');
      expect(find.text('Your daily plan.'), findsOneWidget);
      await tap('Continue');
      await tap('Start 3-day free trial');
      expect(
        find.text('Preview only. No purchase or trial started.'),
        findsOneWidget,
      );
      final navigation = tester.widget<CupertinoSliverNavigationBar>(
        find.byType(CupertinoSliverNavigationBar).first,
      );
      expect((navigation.largeTitle as Text).data, 'Today’s diary');

      await tap('Log meal');
      await tapAndCheckSlide(find.text('Try a sample estimate'), 1);
      expect(find.text('SAMPLE ESTIMATE · NOT LIVE AI'), findsOneWidget);
      await tester.tap(find.byTooltip('Edit portion').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '280');
      await tap('Update');
      expect(find.text('280 g · 462 kcal'), findsOneWidget);
      await tap('Log sample meal');
      expect(find.text('1-day streak'), findsOneWidget);
      expect(find.text('782'), findsOneWidget);

      await tap('Pip');
      expect(find.text('Pip is feeling great!'), findsOneWidget);
      await tap('Progress');
      expect(find.text('Weekly weight'), findsOneWidget);
      await tap('Log weight');
      await tester.enterText(find.byType(TextFormField), '71.6');
      await tap('Save weight');
      expect(find.text('71.6 kg'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      final reopened = DiaryStore(
        preferences,
        now: store.now,
        cloudEnabled: false,
      );
      await reopened.load();
      expect(reopened.totals(reopened.now()).kcal, 782);
      expect(reopened.weights.values.single, 71.6);
    },
  );
}
