import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'diary_screen.dart';
import 'diary_store.dart';
import 'habit_services.dart';
import 'nutrition.dart';
import 'onboarding.dart';
import 'paywall.dart';
import 'purchases.dart';
import 'scan_screen.dart';
import 'subscription_settings.dart';
import 'weight_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  registerInterLicense();
  final preferences = SharedPreferencesAsync();
  final store = DiaryStore(preferences, now: DateTime.now);
  runApp(
    CaloSnap(
      store: store,
      startup: store.load(),
      purchases: createPurchaseService(),
      reminders: MealReminders(preferences),
      refreshWidget: () => updateCalorieWidget(store),
    ),
  );
}

void registerInterLicense() {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/OFL-Inter.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], text);
  });
}

class CaloSnap extends StatelessWidget {
  const CaloSnap({
    required this.store,
    required this.startup,
    required this.purchases,
    this.reminders,
    this.refreshWidget,
    super.key,
  });

  final DiaryStore store;
  final Future<void> startup;
  final PurchaseService purchases;
  final MealReminders? reminders;
  final VoidCallback? refreshWidget;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CaloSnap',
    debugShowCheckedModeBanner: false,
    theme: appleTheme(Brightness.light, defaultTargetPlatform),
    darkTheme: appleTheme(Brightness.dark, defaultTargetPlatform),
    themeMode: ThemeMode.system,
    scrollBehavior: const AppleScrollBehavior(),
    home: FutureBuilder<void>(
      future: startup,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text(
                'Could not open your local diary. Restart CaloSnap to try again.',
              ),
            ),
          );
        }
        return ListenableBuilder(
          listenable: store,
          builder: (context, child) => store.profile == null
              ? Onboarding(
                  complete: store.completeOnboarding,
                  purchases: purchases,
                )
              : _Home(
                  store: store,
                  purchases: purchases,
                  reminders: reminders,
                  refreshWidget: refreshWidget,
                ),
        );
      },
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home({
    required this.store,
    required this.purchases,
    this.reminders,
    this.refreshWidget,
  });
  final DiaryStore store;
  final PurchaseService purchases;
  final MealReminders? reminders;
  final VoidCallback? refreshWidget;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> with WidgetsBindingObserver {
  DateTime? _selectedDay;
  int _tab = 0;
  Timer? _midnight;
  DiaryStore get _store => widget.store;
  DateTime get _day => _selectedDay ?? calendarDay(_store.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _store.addListener(_projectWidget);
    _refreshDay();
    _refreshPurchases();
  }

  void _refreshPurchases() =>
      unawaited(widget.purchases.refresh().catchError((Object _) {}));

  void _projectWidget() => widget.refreshWidget?.call();

  void _refreshDay() {
    _projectWidget();
    _midnight?.cancel();
    final now = _store.now();
    _midnight = Timer(
      calendarDay(now, 1).difference(now) + const Duration(seconds: 1),
      () {
        setState(() {});
        _refreshDay();
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _store.retryPendingPhotos();
      _refreshPurchases();
      setState(() {});
      _refreshDay();
    }
  }

  @override
  void dispose() {
    _midnight?.cancel();
    _store.removeListener(_projectWidget);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _scan(MealType type) async {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    final day = _day;
    final saved = await Navigator.of(context).push<DateTime>(
      CupertinoPageRoute(
        builder: (context) => ScanScreen(
          store: _store,
          day: day,
          mealType: type,
          purchases: widget.purchases,
          onUpgrade: () => showPurchasePaywall(context, widget.purchases),
        ),
      ),
    );
    if (saved != null && mounted) {
      setState(() {
        _tab = 0;
        _selectedDay = dayKey(saved) == dayKey(_store.now()) ? null : saved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Meal added to your diary.')),
      );
    }
  }

  MealType get _suggestedMeal => switch (_store.now().hour) {
    < 11 => MealType.breakfast,
    < 16 => MealType.lunch,
    < 22 => MealType.dinner,
    _ => MealType.snack,
  };

  @override
  Widget build(BuildContext context) {
    final reminders = widget.reminders;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (reminders != null)
          IconButton(
            icon: const Icon(CupertinoIcons.bell, size: 22),
            tooltip: 'Meal reminders',
            onPressed: () => showAppleSheet<void>(
              context,
              (_) => ReminderScreen(reminders: reminders),
            ),
          ),
        IconButton(
          icon: const Icon(CupertinoIcons.gear, size: 22),
          tooltip: 'Settings',
          onPressed: () => Navigator.of(context).push<void>(
            CupertinoPageRoute(
              builder: (_) => SubscriptionSettings(purchases: widget.purchases),
            ),
          ),
        ),
      ],
    );
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _tab,
        children: [
          DiaryScreen(
            store: _store,
            day: _day,
            onDay: (day) => setState(
              () => _selectedDay = dayKey(day) == dayKey(_store.now())
                  ? null
                  : day,
            ),
            onScan: _scan,
            trailing: actions,
          ),
          PetScreen(store: _store, trailing: actions),
          WeightScreen(store: _store, trailing: actions),
        ],
      ),
      floatingActionButton: _tab == 0
          ? PrimaryButton(
              'Log meal',
              expand: false,
              onPressed: () => _scan(_suggestedMeal),
              icon: CupertinoIcons.camera,
            )
          : null,
      bottomNavigationBar: AppleTabBar(
        selected: _tab,
        onSelected: (index) => setState(() => _tab = index),
      ),
    );
  }
}
