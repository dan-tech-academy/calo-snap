import 'package:flutter/cupertino.dart';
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
    this.trailing,
    super.key,
  });
  final DiaryStore store;
  final DateTime day;
  final ValueChanged<DateTime> onDay;
  final ValueChanged<MealType> onScan;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final target = store.profile!.target;
    final consumed = store.totals(day);
    final meals = store.meals(day);
    final today = dayKey(day) == dayKey(store.now());
    final c = context.apple;
    return ApplePage(
      title: today ? 'Today’s diary' : 'Your diary',
      trailing: trailing,
      padding: AppleSpace.page.copyWith(bottom: 88),
      children: [
        Row(
          children: [
            Expanded(
              child: Eyebrow(
                DateFormat('EEEE, MMM d', 'en_US').format(day).toUpperCase(),
              ),
            ),
            IconButton.filledTonal(
              tooltip: 'Previous day',
              icon: const Icon(CupertinoIcons.chevron_left, size: 17),
              style: IconButton.styleFrom(backgroundColor: c.card),
              onPressed: () => onDay(calendarDay(day, -1)),
            ),
            const SizedBox(width: 5),
            IconButton.filledTonal(
              tooltip: 'Next day',
              icon: const Icon(CupertinoIcons.chevron_right, size: 17),
              style: IconButton.styleFrom(backgroundColor: c.card),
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
                c.protein,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _MacroBar('Carbs', consumed.carbs, target.carbs, c.blue),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: _MacroBar('Fat', consumed.fat, target.fat, c.yellow),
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
              decoration: ShapeDecoration(
                color: c.tint(c.orange),
                shape: AppleShape.capsule,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Icon(CupertinoIcons.flame_fill, size: 17, color: c.action),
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
            child: Text(notice, style: TextStyle(color: c.secondary)),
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
    final c = context.apple;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SurfaceCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow('DAILY ENERGY', color: c.action),
                const SizedBox(height: 8),
                Text(
                  format.format(eaten),
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                Text('kcal eaten', style: TextStyle(color: c.secondary)),
                const SizedBox(height: 10),
                Text(
                  'Goal: ${format.format(target)} kcal',
                  style: TextStyle(color: c.secondary),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 118,
            width: 118,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(
                      begin: 0,
                      end: target > 0
                          ? (eaten / target).clamp(0, 1).toDouble()
                          : 0,
                    ),
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, child) =>
                        CircularProgressIndicator(
                          value: value,
                          strokeWidth: 11,
                          strokeAlign: -1,
                          color: c.orange,
                          backgroundColor: c.orange.withValues(alpha: .15),
                          strokeCap: StrokeCap.round,
                          padding: EdgeInsets.zero,
                          trackGap: 0,
                          semanticsLabel: 'Daily calorie progress',
                        ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      format.format(remaining.abs()),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      remaining < 0 ? 'kcal over' : 'kcal left',
                      style: TextStyle(color: c.secondary, fontSize: 11),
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
  const _MacroBar(this.label, this.amount, this.target, this.accent);
  final String label;
  final int amount, target;
  final Color accent;

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.all(AppleSpace.m),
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
    final c = context.apple;
    final (icon, accent) = switch (type) {
      MealType.breakfast => (CupertinoIcons.sunrise, c.orange),
      MealType.lunch => (CupertinoIcons.sun_max, c.green),
      MealType.dinner => (CupertinoIcons.moon_stars, c.purple),
      MealType.snack => (CupertinoIcons.bolt, c.blue),
    };
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(12, 7, 6, 7),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: c.tint(accent),
            foregroundColor: c.label,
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
                  style: TextStyle(color: c.secondary, fontSize: 12),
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
            icon: const Icon(CupertinoIcons.plus_circle_fill, size: 22),
          ),
        ],
      ),
    );
  }
}

class PetScreen extends StatelessWidget {
  const PetScreen({required this.store, this.trailing, super.key});
  final DiaryStore store;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final today = store.now();
    final streak = store.streak;
    final fed = store.meals(today).isNotEmpty;
    final grown = streak >= 3;
    final c = context.apple;
    return ApplePage(
      title: 'Meet Pip.',
      trailing: trailing,
      children: [
        const Eyebrow('YOUR HABIT COMPANION'),
        const SizedBox(height: AppleSpace.s),
        Text(
          'Pip celebrates showing up, not eating less.',
          style: TextStyle(color: c.secondary),
        ),
        const SizedBox(height: 18),
        SurfaceCard(
          color: c.tint(c.orange),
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
          backgroundColor: done ? context.apple.orange : context.apple.elevated,
          foregroundColor: done
              ? context.apple.onAccent
              : context.apple.secondary,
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
