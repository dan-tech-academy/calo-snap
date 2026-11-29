import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'design.dart';
import 'diary_store.dart';
import 'nutrition.dart';

class DiaryScreen extends StatelessWidget {
  const DiaryScreen({
    required this.store,
    required this.day,
    required this.onDay,
    required this.onScan,
    super.key,
  });
  final DiaryStore store;
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  final ValueChanged<MealType> onScan;

  @override
  Widget build(BuildContext context) {
    final target = store.profile!.target;
    final consumed = store.totals(day);
    final meals = store.meals(day);
    final today = dayKey(day) == dayKey(store.now());
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow(
                    DateFormat(
                      'EEEE, MMM d',
                      'en_US',
                    ).format(day).toUpperCase(),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    today ? 'Today’s diary' : 'Your diary',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            IconButton.outlined(
              tooltip: 'Previous day',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => onDay(calendarDay(day, -1)),
            ),
            const SizedBox(width: 5),
            IconButton.outlined(
              tooltip: 'Next day',
              icon: const Icon(Icons.chevron_right),
              onPressed: today ? null : () => onDay(calendarDay(day, 1)),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _EnergyCard(target: target.kcal, eaten: consumed.kcal),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _MacroBar(
                'Protein',
                consumed.protein,
                target.protein,
                lavender,
                const Color(0xFF7764A4),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _MacroBar(
                'Carbs',
                consumed.carbs,
                target.carbs,
                mist,
                const Color(0xFF5D793F),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _MacroBar(
                'Fat',
                consumed.fat,
                target.fat,
                peach,
                const Color(0xFFA0563A),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'Meals',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: lime,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department_outlined, size: 17),
                    const SizedBox(width: 3),
                    Text(
                      '${store.streak}-day streak',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final type in MealType.values) ...[
          _MealCard(
            type: type,
            entries: meals.where((meal) => meal.type == type).toList(),
            onTap: () => onScan(type),
          ),
          const SizedBox(height: 7),
        ],
        if (store.cloudNotice case final notice?)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(notice, style: const TextStyle(color: muted)),
          ),
      ],
    );
  }
}

class _EnergyCard extends StatelessWidget {
  const _EnergyCard({required this.target, required this.eaten});
  final int target, eaten;

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.decimalPattern('en');
    final remaining = target - eaten;
    return SurfaceCard(
      color: ink,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Eyebrow('DAILY ENERGY', color: lime),
                const SizedBox(height: 8),
                Text(
                  format.format(eaten),
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: Colors.white),
                ),
                const Text(
                  'kcal eaten',
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 10),
                Text(
                  'Goal: ${format.format(target)} kcal',
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 112,
            width: 112,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: CircularProgressIndicator(
                    value: (eaten / target).clamp(0, 1),
                    strokeWidth: 8,
                    color: lime,
                    backgroundColor: const Color(0xFF41564A),
                    strokeCap: StrokeCap.round,
                    semanticsLabel: 'Daily calorie progress',
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      format.format(remaining.abs()),
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: Colors.white),
                    ),
                    Text(
                      remaining < 0 ? 'kcal over' : 'kcal left',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar(
    this.label,
    this.amount,
    this.target,
    this.color,
    this.accent,
  );
  final String label;
  final int amount, target;
  final Color color, accent;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    color: color,
    padding: const EdgeInsets.all(11),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text('$amount / $target g', style: const TextStyle(fontSize: 11)),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: target > 0 ? (amount / target).clamp(0, 1) : 0,
          backgroundColor: accent.withValues(alpha: .15),
          color: accent,
          minHeight: 5,
          borderRadius: BorderRadius.circular(4),
          semanticsLabel: '$label progress',
        ),
      ],
    ),
  );
}

class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.type,
    required this.entries,
    required this.onTap,
  });
  final MealType type;
  final List<Meal> entries;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final kcal = entries.fold(0, (value, meal) => value + meal.nutrition.kcal);
    final dishes = entries.expand((meal) => meal.dishes).toList();
    final (icon, accent) = switch (type) {
      MealType.breakfast => (Icons.light_mode_outlined, peach),
      MealType.lunch => (Icons.restaurant_outlined, mist),
      MealType.dinner => (Icons.nightlight_outlined, lavender),
      MealType.snack => (Icons.cookie_outlined, peach),
    };
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 7, 6, 7),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: accent,
            foregroundColor: ink,
            child: Icon(icon, size: 19),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  dishes.isEmpty
                      ? type.subtitle
                      : dishes.map((dish) => dish.name).join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          if (dishes.isNotEmpty)
            Text(
              '$kcal kcal',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          IconButton(
            tooltip: 'Log ${type.label.toLowerCase()}',
            onPressed: onTap,
            icon: const Icon(Icons.add_circle_outline, size: 22),
          ),
        ],
      ),
    );
  }
}

class PetScreen extends StatelessWidget {
  const PetScreen({required this.store, super.key});
  final DiaryStore store;

  @override
  Widget build(BuildContext context) {
    final today = store.now();
    final streak = store.streak;
    final fed = store.meals(today).isNotEmpty;
    final grown = streak >= 3;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        const Eyebrow('YOUR HABIT COMPANION'),
        const SizedBox(height: 9),
        Text('Meet Pip.', style: Theme.of(context).textTheme.headlineLarge),
        const SizedBox(height: 8),
        const Text(
          'Pip celebrates showing up, not eating less.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 18),
        SurfaceCard(
          color: mist,
          child: Column(
            children: [
              Eyebrow(grown ? 'LEVEL 2 · LITTLE SPROUT' : 'LEVEL 1 · SEEDLING'),
              const SizedBox(height: 18),
              Center(
                child: SizedBox(
                  width: 208,
                  height: 174,
                  child: Sprout(grown: grown, happy: fed),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                fed ? 'Pip is feeling great!' : 'Pip is waiting for a snap.',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 5),
              Text(
                fed
                    ? 'You logged a meal today. Nice work!'
                    : 'Log a meal to brighten Pip’s day.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SurfaceCard(
          color: lavender,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$streak-day streak',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                grown
                    ? 'Pip grew a new leaf from your streak!'
                    : 'Keep a 3-day streak to help Pip grow.',
              ),
              const SizedBox(height: 15),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var offset = -6; offset <= 0; offset++)
                    _StreakDay(
                      day: calendarDay(today, offset),
                      done: store.meals(calendarDay(today, offset)).isNotEmpty,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StreakDay extends StatelessWidget {
  const _StreakDay({required this.day, required this.done});
  final DateTime day;
  final bool done;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${DateFormat('EEEE', 'en_US').format(day)}: ${done ? 'meal logged' : 'no meal logged'}',
    excludeSemantics: true,
    child: Column(
      children: [
        CircleAvatar(
          radius: 15,
          backgroundColor: done ? ink : Colors.white,
          foregroundColor: done ? lime : muted,
          child: Icon(done ? Icons.check : Icons.remove, size: 16),
        ),
        const SizedBox(height: 3),
        Text(
          DateFormat('E', 'en_US').format(day),
          style: const TextStyle(fontSize: 10),
        ),
      ],
    ),
  );
}
