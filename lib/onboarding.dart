import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'design.dart';
import 'nutrition.dart';
import 'purchases.dart';

class Onboarding extends StatefulWidget {
  const Onboarding({
    required this.complete,
    required this.purchases,
    super.key,
  });
  final Future<void> Function(Profile) complete;
  final PurchaseService purchases;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int _step = 0;
  Profile _profile = const Profile();
  bool _imperial = false;
  final _details = GlobalKey<_DetailsState>();
  SubscriptionPlan _plan = SubscriptionPlan.yearly;
  bool _busy = false;
  String? _notice;

  void _forward() {
    if (_step == 2) {
      final updated = _details.currentState!.validated();
      if (updated == null) return;
      _profile = updated;
    }
    setState(() => _step++);
  }

  Future<void> _finish({bool purchase = false, bool restore = false}) async {
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      if (purchase || restore) {
        final ok = purchase
            ? await widget.purchases.subscribe(_plan)
            : await widget.purchases.restore();
        if (!ok) {
          if (mounted) {
            setState(
              () => _notice = 'Store billing is not connected. No charge or trial was started.',
            );
          }
          return;
        }
      }
      await widget.complete(_profile);
    } catch (_) {
      if (mounted) {
        setState(() => _notice = 'Could not save your plan. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _intro(String eyebrow, String title, String description) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Eyebrow(eyebrow),
      const SizedBox(height: 12),
      Text(title, style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 10),
      Text(
        description,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: muted),
      ),
      const SizedBox(height: 22),
    ],
  );

  Widget _content() {
    final target = _profile.target;
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              height: 245,
              decoration: BoxDecoration(
                color: mist,
                borderRadius: BorderRadius.circular(34),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned(
                    top: 22,
                    left: 22,
                    child: Eyebrow('THE GOOD FOOD CLUB'),
                  ),
                  Positioned(
                    top: 48,
                    right: 32,
                    child: Icon(
                      Icons.auto_awesome_rounded,
                      color: ink.withValues(alpha: .7),
                    ),
                  ),
                  const Positioned(
                    bottom: 23,
                    left: 26,
                    child: Icon(Icons.add_rounded, size: 22),
                  ),
                  Container(
                    width: 170,
                    height: 170,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const Sprout(),
                  const Positioned(
                    bottom: 23,
                    right: 22,
                    child: Eyebrow('EST. ONE SNAP AT A TIME'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _intro(
              'YOUR PHOTO FOOD DIARY',
              'Eat well.\nSnap easy.',
              'See what’s on your plate without typing it all out.',
            ),
            const Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                Chip(
                  avatar: Icon(Icons.camera_alt_outlined, size: 17),
                  label: Text('Photo logging'),
                ),
                Chip(
                  avatar: Icon(Icons.eco_outlined, size: 17),
                  label: Text('Daily habits'),
                ),
              ],
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _intro(
              '01  /  YOUR GOAL',
              'What feels right?',
              'Choose a direction so we can build a plan that fits.',
            ),
            for (final (goal, title, copy, icon) in [
              (
                Goal.lose,
                'Lose weight',
                'Aim for a steady calorie deficit',
                Icons.trending_down,
              ),
              (
                Goal.maintain,
                'Maintain weight',
                'Keep your intake and expenditure in balance',
                Icons.balance_outlined,
              ),
              (
                Goal.gain,
                'Gain muscle',
                'Fuel your training and recovery',
                Icons.fitness_center_outlined,
              ),
            ]) ...[
              ChoiceTile(
                title: title,
                subtitle: copy,
                icon: icon,
                selected: _profile.goal == goal,
                onTap: () => setState(
                  () => _profile = _profile.copyWith(
                    goal: goal,
                    goalKg: switch (goal) {
                      Goal.lose => _profile.weightKg - 6,
                      Goal.maintain => _profile.weightKg,
                      Goal.gain => _profile.weightKg + 5,
                    },
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _intro(
              '02  /  YOUR BASICS',
              'Make it yours.',
              'Your stats help estimate how much energy you need.',
            ),
            _Details(
              key: _details,
              profile: _profile,
              imperial: _imperial,
              onUnits: (value) => _imperial = value,
            ),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _intro(
              '03  /  YOUR ROUTINE',
              'Find your rhythm.',
              'Choose the activity that best matches a typical week.',
            ),
            for (final (activity, title, copy) in [
              (Activity.low, 'Mostly sitting', 'Little structured exercise'),
              (Activity.light, 'Lightly active', 'Exercise 1–3 days a week'),
              (
                Activity.moderate,
                'Moderately active',
                'Exercise 3–5 days a week',
              ),
              (Activity.high, 'Very active', 'Hard exercise most days'),
            ]) ...[
              ChoiceTile(
                title: title,
                subtitle: copy,
                selected: _profile.activity == activity,
                onTap: () => setState(
                  () => _profile = _profile.copyWith(activity: activity),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_profile.goal != Goal.maintain) ...[
              const SizedBox(height: 12),
              const Eyebrow('WEEKLY PACE'),
              const SizedBox(height: 8),
              SegmentedButton<double>(
                segments: [
                  ButtonSegment(
                    value: .25,
                    label: Text(_imperial ? '0.55 lb' : '0.25 kg'),
                  ),
                  ButtonSegment(
                    value: .45,
                    label: Text(_imperial ? '0.99 lb' : '0.45 kg'),
                  ),
                ],
                selected: {_profile.paceKg},
                onSelectionChanged: (value) => setState(
                  () => _profile = _profile.copyWith(paceKg: value.single),
                ),
              ),
            ],
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _intro(
              'MADE FOR YOU',
              'Your daily plan.',
              'A starting point built around your body, activity and goal.',
            ),
            SurfaceCard(
              color: ink,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Eyebrow('DAILY ENERGY TARGET', color: lime),
                    const SizedBox(height: 8),
                    Text(
                      NumberFormat.decimalPattern('en').format(target.kcal),
                      style: Theme.of(context).textTheme.headlineLarge
                          ?.copyWith(color: Colors.white, fontSize: 61),
                    ),
                    const Text(
                      'calories per day',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _macro('Protein', target.protein, lavender)),
                const SizedBox(width: 8),
                Expanded(child: _macro('Carbs', target.carbs, mist)),
                const SizedBox(width: 8),
                Expanded(child: _macro('Fat', target.fat, peach)),
              ],
            ),
            const SizedBox(height: 20),
            if (_profile.calorieFloorApplies)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _profile.calorieFloorPreventsDeficit
                      ? 'The app’s minimum calorie target meets or exceeds your estimated maintenance needs. This plan does not provide an estimated calorie deficit.'
                      : 'Your calculated target was below the app’s minimum calorie target, so the minimum is shown instead.',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const Text(
              'These are estimates for adults, not medical advice. Adjust as your needs change.',
              style: TextStyle(color: muted),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _intro(
              'CALOSNAP PLUS · PREVIEW',
              'Small snaps.\nBig habits.',
              'See how CaloSnap Plus would fit into your daily routine.',
            ),
            const SurfaceCard(
              color: lavender,
              child: Column(
                children: [
                  _Benefit(
                    Icons.photo_camera_outlined,
                    'Photo-to-macro estimates',
                  ),
                  _Benefit(
                    Icons.insights_outlined,
                    'Daily targets and weekly trends',
                  ),
                  _Benefit(
                    Icons.eco_outlined,
                    'A pet that grows with your streak',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ChoiceTile(
              title: r'Yearly · $39.99 / year',
              subtitle: '3 days free, then billed annually',
              selected: _plan == SubscriptionPlan.yearly,
              onTap: () => setState(() => _plan = SubscriptionPlan.yearly),
            ),
            const SizedBox(height: 8),
            ChoiceTile(
              title: r'Monthly · $7.99 / month',
              subtitle: '3 days free, then billed monthly',
              selected: _plan == SubscriptionPlan.monthly,
              onTap: () => setState(() => _plan = SubscriptionPlan.monthly),
            ),
            const SizedBox(height: 12),
            const Text(
              'Preview pricing. No payment or trial starts in this build.',
              style: TextStyle(color: muted),
            ),
            TextButton(
              onPressed: _busy ? null : () => _finish(restore: true),
              child: const Text('Restore purchases'),
            ),
          ],
        );
    }
  }

  Widget _macro(String label, int grams, Color color) => SurfaceCard(
    color: color,
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$grams g', style: Theme.of(context).textTheme.titleLarge),
        Text(label, style: const TextStyle(color: muted)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 22, 8),
            child: Row(
              children: [
                if (_step > 0)
                  IconButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _step--;
                            _notice = null;
                          }),
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back),
                  )
                else
                  const Padding(
                    padding: EdgeInsets.all(9),
                    child: Icon(Icons.center_focus_strong_rounded),
                  ),
                Text('CaloSnap', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                if (_step > 0) Eyebrow('0$_step / 05'),
              ],
            ),
          ),
          if (_step > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: LinearProgressIndicator(
                value: _step / 5,
                color: ink,
                backgroundColor: mist,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          Expanded(
            child: ListView(
              key: ValueKey(_step),
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 12),
              children: [_content()],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 6, 22, 10),
            child: Column(
              children: [
                if (_notice case final notice?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(notice, textAlign: TextAlign.center),
                    ),
                  ),
                PrimaryButton(
                  switch (_step) {
                    0 => 'Get started',
                    3 => 'Build my plan',
                    5 => 'Start 3-day free trial',
                    _ => 'Continue',
                  },
                  icon: _step == 5
                      ? Icons.auto_awesome
                      : Icons.arrow_forward_rounded,
                  onPressed: _busy
                      ? null
                      : (_step == 5 ? () => _finish(purchase: true) : _forward),
                ),
                if (_step == 5)
                  TextButton(
                    onPressed: _busy ? null : () => _finish(),
                    child: const Text('Continue in preview'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.icon, this.title);
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Icon(icon, size: 19),
        const SizedBox(width: 10),
        Expanded(child: Text(title)),
      ],
    ),
  );
}

class _Details extends StatefulWidget {
  const _Details({
    required this.profile,
    required this.imperial,
    required this.onUnits,
    super.key,
  });
  final Profile profile;
  final bool imperial;
  final ValueChanged<bool> onUnits;

  @override
  State<_Details> createState() => _DetailsState();
}

class _DetailsState extends State<_Details> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _age, _height, _weight, _goal;
  late bool _imperial = widget.imperial;
  late Sex _sex = widget.profile.sex;

  @override
  void initState() {
    super.initState();
    _age = TextEditingController(text: '${widget.profile.age}');
    _height = TextEditingController(
      text: _display(widget.profile.heightCm, 2.54),
    );
    _weight = TextEditingController(
      text: _display(widget.profile.weightKg, .45359237),
    );
    _goal = TextEditingController(
      text: _display(widget.profile.goalKg, .45359237),
    );
  }

  String _display(double value, double factor) =>
      (value / (_imperial ? factor : 1))
          .toStringAsFixed(1)
          .replaceFirst(RegExp(r'\.0$'), '');
  double? _parse(TextEditingController controller) =>
      double.tryParse(controller.text.trim().replaceAll(',', '.'));

  void _units(bool value) {
    if (value == _imperial) return;
    final previous = _imperial;
    setState(() {
      _imperial = value;
      for (final (controller, factor) in [
        (_height, 2.54),
        (_weight, .45359237),
        (_goal, .45359237),
      ]) {
        final number = _parse(controller);
        if (number != null && number.isFinite) {
          controller.text = _display(number * (previous ? factor : 1), factor);
        }
      }
    });
    widget.onUnits(value);
  }

  Profile? validated() {
    if (!_form.currentState!.validate()) return null;
    final kg = _imperial ? .45359237 : 1;
    final cm = _imperial ? 2.54 : 1;
    return widget.profile.copyWith(
      sex: _sex,
      age: int.parse(_age.text.trim()),
      heightCm: _parse(_height)! * cm,
      weightKg: _parse(_weight)! * kg,
      goalKg: widget.profile.goal == Goal.maintain
          ? _parse(_weight)! * kg
          : _parse(_goal)! * kg,
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    double min,
    double max, {
    bool integer = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: !integer),
    decoration: InputDecoration(labelText: label),
    validator: (_) {
      final value = integer
          ? int.tryParse(controller.text.trim())
          : _parse(controller);
      if (value == null || !value.isFinite || value < min || value > max) {
        return 'Enter $min–$max';
      }
      final weight = _parse(_weight);
      if (controller == _goal && weight != null) {
        if (widget.profile.goal == Goal.lose && value >= weight) {
          return 'Use a lower weight';
        }
        if (widget.profile.goal == Goal.gain && value <= weight) {
          return 'Use a higher weight';
        }
      }
      return null;
    },
  );

  @override
  void dispose() {
    for (final item in [_age, _height, _weight, _goal]) {
      item.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('SEX USED FOR ENERGY ESTIMATE'),
        const SizedBox(height: 8),
        SegmentedButton<Sex>(
          segments: const [
            ButtonSegment(value: Sex.female, label: Text('Female')),
            ButtonSegment(value: Sex.male, label: Text('Male')),
          ],
          selected: {_sex},
          onSelectionChanged: (value) => setState(() => _sex = value.single),
        ),
        const SizedBox(height: 16),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Metric')),
            ButtonSegment(value: true, label: Text('US units')),
          ],
          selected: {_imperial},
          onSelectionChanged: (value) => _units(value.single),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _field(_age, 'Age', 18, 100, integer: true)),
            const SizedBox(width: 8),
            Expanded(
              child: _field(
                _height,
                _imperial ? 'Height (in)' : 'Height (cm)',
                _imperial ? 40 : 100,
                _imperial ? 98 : 250,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _field(
          _weight,
          _imperial ? 'Weight (lb)' : 'Weight (kg)',
          _imperial ? 77 : 35,
          _imperial ? 661 : 300,
        ),
        if (widget.profile.goal != Goal.maintain) ...[
          const SizedBox(height: 12),
          _field(
            _goal,
            _imperial ? 'Goal weight (lb)' : 'Goal weight (kg)',
            _imperial ? 77 : 35,
            _imperial ? 661 : 300,
          ),
        ],
      ],
    ),
  );
}
