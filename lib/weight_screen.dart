import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'design.dart';
import 'diary_store.dart';
import 'nutrition.dart';

class WeightScreen extends StatefulWidget {
  const WeightScreen({required this.store, super.key});
  final DiaryStore store;

  @override
  State<WeightScreen> createState() => _WeightScreenState();
}

class _WeightScreenState extends State<WeightScreen> {
  bool _pounds = false;
  int _week = 0;

  String get _unit => _pounds ? 'lb' : 'kg';
  String _measure(double value) =>
      (value * (_pounds ? 2.20462262 : 1)).toStringAsFixed(1);

  Future<void> _log() async {
    final kg = await showDialog<double>(
      context: context,
      builder: (context) => _WeightDialog(pounds: _pounds),
    );
    if (kg == null || !mounted) return;
    try {
      await widget.store.logWeight(kg);
      if (mounted) setState(() => _week = 0);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save your weight.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final days = List.generate(
      7,
      (i) => calendarDay(store.now(), i - 6 - _week * 7),
    );
    final weights = store.weights;
    final values = days.map((day) => weights[dayKey(day)]).toList();
    final date = DateFormat('MMM d', 'en_US');
    final sorted = weights.keys.toList()..sort();
    final latest = sorted.isEmpty ? null : weights[sorted.last];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      children: [
        const Eyebrow('TRENDS, NOT PERFECTION'),
        const SizedBox(height: 9),
        Text(
          'Your progress.',
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 7),
        const Text(
          'See how your weight changes over time, one week at a time.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 17),
        SurfaceCard(
          color: lavender,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow('LATEST LOG'),
                        Text(
                          latest == null ? '—' : '${_measure(latest)} $_unit',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('kg')),
                      ButtonSegment(value: true, label: Text('lb')),
                    ],
                    selected: {_pounds},
                    showSelectedIcon: false,
                    onSelectionChanged: (value) =>
                        setState(() => _pounds = value.single),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Goal weight: ${_measure(store.profile!.goalKg)} $_unit',
                style: const TextStyle(color: muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Weekly weight',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          '${date.format(days.first)} – ${date.format(days.last)}',
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Previous week',
                    onPressed: () => setState(() => _week++),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  IconButton(
                    tooltip: 'Next week',
                    onPressed: _week == 0
                        ? null
                        : () => setState(() => _week--),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Semantics(
                label: [
                  'Weekly weight chart',
                  for (final (i, kg) in values.indexed)
                    if (kg != null)
                      '${date.format(days[i])}: ${_measure(kg)} $_unit',
                ].join(', '),
                child: SizedBox(
                  height: 120,
                  width: double.infinity,
                  child: CustomPaint(painter: _WeightChart(values)),
                ),
              ),
              Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: Text(
                        DateFormat('E', 'en_US').format(day),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 10, color: muted),
                      ),
                    ),
                ],
              ),
              if (values.every((weight) => weight == null))
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'No weights logged this week.',
                    style: TextStyle(color: muted),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton('Log weight', icon: Icons.add, onPressed: _log),
      ],
    );
  }
}

class _WeightChart extends CustomPainter {
  const _WeightChart(this.values);
  final List<double?> values;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()..color = const Color(0xFFE8EBE2);
    for (final fraction in [.08, .35, .62, .9]) {
      final y = size.height * fraction;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    final weights = values.whereType<double>().toList();
    if (weights.isEmpty) return;
    final center = (weights.reduce(math.min) + weights.reduce(math.max)) / 2;
    final range = math.max(
      2.0,
      weights.reduce(math.max) - weights.reduce(math.min) + .6,
    );
    final points = <Offset>[];
    for (final (i, value) in values.indexed) {
      if (value != null) {
        points.add(
          Offset(
            size.width * (i + .5) / 7,
            size.height * (.5 - (value - center) / range * .8),
          ),
        );
      }
    }
    final line = Paint()
      ..color = const Color(0xFF517341)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    for (var i = 1; i < points.length; i++) {
      canvas.drawLine(points[i - 1], points[i], line);
    }
    for (final point in points) {
      canvas.drawCircle(point, 6, line);
      canvas.drawCircle(point, 3, Paint()..color = lime);
    }
  }

  @override
  bool shouldRepaint(_WeightChart oldDelegate) => oldDelegate.values != values;
}

class _WeightDialog extends StatefulWidget {
  const _WeightDialog({required this.pounds});
  final bool pounds;

  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  final _controller = TextEditingController();
  final _form = GlobalKey<FormState>();

  double? get _kg {
    final number = double.tryParse(
      _controller.text.trim().replaceAll(',', '.'),
    );
    return number == null ? null : number * (widget.pounds ? .45359237 : 1);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Log today’s weight'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _controller,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          labelText: widget.pounds ? 'Weight (lb)' : 'Weight (kg)',
        ),
        validator: (_) {
          final kg = _kg;
          return kg == null || !kg.isFinite || kg < 35 || kg > 300
              ? 'Enter a valid weight'
              : null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) Navigator.pop(context, _kg);
        },
        child: const Text('Save weight'),
      ),
    ],
  );
}
