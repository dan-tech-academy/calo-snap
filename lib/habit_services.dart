import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'design.dart';
import 'diary_store.dart';
import 'nutrition.dart';

Future<void> updateCalorieWidget(DiaryStore store) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  final profile = store.profile;
  if (profile == null) return;
  final today = store.now();
  final goal = profile.target.kcal;
  final remaining = goal - store.totals(today).kcal;
  try {
    await HomeWidget.saveWidgetData<String>(
      'energy',
      '$goal,$remaining,${dayKey(today)}',
    );
    await HomeWidget.updateWidget(
      qualifiedAndroidName: 'app.calosnap.CalorieWidget',
    );
  } catch (_) {
    // The diary remains available when the launcher widget cannot be updated.
  }
}

const _reminderMeals = [MealType.breakfast, MealType.lunch, MealType.dinner];
const _defaultTimes = [8 * 60, 12 * 60 + 30, 19 * 60];

class MealReminders {
  MealReminders(this._prefs);
  final SharedPreferencesAsync _prefs;
  final _notifications = FlutterLocalNotificationsPlugin();
  Future<void>? _initializing;

  Future<(bool, List<int>)> read() async {
    final enabled = await _prefs.getBool('mealRemindersEnabled') ?? false;
    final times = await _prefs.getStringList('mealReminderTimes');
    return (
      enabled,
      times == null ? List.of(_defaultTimes) : times.map(int.parse).toList(),
    );
  }

  Future<void> _init() async {
    tz_data.initializeTimeZones();
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_meal_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  Future<bool> configure(bool enabled, List<int> minutes) async {
    await (_initializing ??= _init());
    if (enabled) {
      final allowed = switch (defaultTargetPlatform) {
        TargetPlatform.android =>
          await _notifications
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission(),
        TargetPlatform.iOS =>
          await _notifications
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, sound: true),
        _ => false,
      };
      if (allowed != true) return false;

      final timezone = await FlutterTimezone.getLocalTimezone();
      final location = tz.getLocation(timezone.identifier);
      final now = tz.TZDateTime.now(location);
      for (final (i, meal) in _reminderMeals.indexed) {
        final hour = minutes[i] ~/ 60;
        final minute = minutes[i] % 60;
        var next = tz.TZDateTime(
          location,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );
        if (!next.isAfter(now)) {
          next = tz.TZDateTime(
            location,
            now.year,
            now.month,
            now.day + 1,
            hour,
            minute,
          );
        }
        await _notifications.zonedSchedule(
          id: i + 1,
          scheduledDate: next,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'meal_reminders',
              'Meal reminders',
              channelDescription: 'Daily reminders to log meals',
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
          title: 'Time for ${meal.label.toLowerCase()}?',
          body: 'Take a quick snap to add your meal to CaloSnap.',
        );
      }
    } else {
      for (var i = 1; i <= _reminderMeals.length; i++) {
        await _notifications.cancel(id: i);
      }
    }
    await _prefs.setStringList(
      'mealReminderTimes',
      minutes.map((value) => '$value').toList(),
    );
    await _prefs.setBool('mealRemindersEnabled', enabled);
    return true;
  }
}

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({required this.reminders, super.key});
  final MealReminders reminders;

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  bool _enabled = false;
  List<int> _minutes = List.of(_defaultTimes);
  bool _busy = true;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final (enabled, times) = await widget.reminders.read();
      if (mounted) {
        setState(() {
          _enabled = enabled;
          _minutes = times;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'Could not read saved reminder times.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      final success = await widget.reminders.configure(_enabled, _minutes);
      if (mounted) {
        setState(
          () => _notice = success
              ? (_enabled
                    ? 'Meal reminders scheduled.'
                    : 'Meal reminders are off.')
              : 'Allow notifications in device settings to schedule reminders.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _notice = 'Could not update your reminders. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  TimeOfDay _time(int index) =>
      TimeOfDay(hour: _minutes[index] ~/ 60, minute: _minutes[index] % 60);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Meal reminders')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Eyebrow('MAKE IT A HABIT'),
        const SizedBox(height: 8),
        Text(
          'A gentle nudge.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        const Text(
          'Choose when you usually eat. CaloSnap can remind you to log each meal.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 17),
        SurfaceCard(
          color: mist,
          padding: const EdgeInsets.all(6),
          child: SwitchListTile(
            title: const Text('Daily meal reminders'),
            value: _enabled,
            onChanged: _busy
                ? null
                : (value) => setState(() => _enabled = value),
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, meal) in _reminderMeals.indexed)
          ListTile(
            title: Text(meal.label),
            trailing: Text(_time(i).format(context)),
            onTap: !_enabled || _busy
                ? null
                : () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: _time(i),
                    );
                    if (time != null && mounted) {
                      setState(
                        () => _minutes[i] = time.hour * 60 + time.minute,
                      );
                    }
                  },
          ),
        const SizedBox(height: 15),
        PrimaryButton('Save reminders', onPressed: _busy ? null : _save),
        if (_notice case final notice?)
          Padding(padding: const EdgeInsets.only(top: 12), child: Text(notice)),
      ],
    ),
  );
}
