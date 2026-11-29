import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'design.dart';
import 'diary_screen.dart';
import 'diary_store.dart';
import 'habit_services.dart';
import 'nutrition.dart';
import 'onboarding.dart';
import 'purchases.dart';
import 'scan_screen.dart';
import 'weight_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final preferences = SharedPreferencesAsync();
  final store = DiaryStore(preferences, now: DateTime.now);
  runApp(
    CaloSnap(
      store: store,
      startup: store.load(),
      purchases: PreviewPurchaseService(),
      reminders: MealReminders(preferences),
      refreshWidget: () => updateCalorieWidget(store),
    ),
  );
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
    theme: appTheme(),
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
                  reminders: reminders,
                  refreshWidget: refreshWidget,
                ),
        );
      },
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home({required this.store, this.reminders, this.refreshWidget});
  final DiaryStore store;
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
  }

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
    final day = _day;
    final saved = await Navigator.of(context).push<DateTime>(
      MaterialPageRoute(
        builder: (context) =>
            ScanScreen(store: _store, day: day, mealType: type),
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
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.center_focus_strong_rounded, size: 23),
          const SizedBox(width: 7),
          Text('CaloSnap', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
      actions: [
        if (widget.reminders case final reminders?)
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Meal reminders',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => ReminderScreen(reminders: reminders),
              ),
            ),
          ),
        const SizedBox(width: 8),
      ],
    ),
    body: SafeArea(
      bottom: false,
      child: IndexedStack(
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
          ),
          PetScreen(store: _store),
          WeightScreen(store: _store),
        ],
      ),
    ),
    floatingActionButton: _tab == 0
        ? FloatingActionButton.extended(
            onPressed: () => _scan(_suggestedMeal),
            backgroundColor: lime,
            foregroundColor: ink,
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text(
              'Log meal',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          )
        : null,
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (index) => setState(() => _tab = index),
      backgroundColor: paper,
      indicatorColor: lime,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.calendar_today_outlined),
          label: 'Diary',
        ),
        NavigationDestination(icon: Icon(Icons.eco_outlined), label: 'Pip'),
        NavigationDestination(
          icon: Icon(Icons.insights_outlined),
          label: 'Progress',
        ),
      ],
    ),
  );
}
