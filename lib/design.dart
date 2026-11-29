import 'package:flutter/material.dart';

const ink = Color(0xFF172A21);
const muted = Color(0xFF55665C);
const paper = Color(0xFFF8F8EE);
const lime = Color(0xFFD9F786);
const mist = Color(0xFFEAF1DF);
const lavender = Color(0xFFECE8FB);
const peach = Color(0xFFFBE8D9);

ThemeData appTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF466D48),
    surface: paper,
    primary: ink,
    onSurface: ink,
  ),
  scaffoldBackgroundColor: paper,
  textTheme: const TextTheme(
    headlineLarge: TextStyle(
      fontSize: 42,
      fontWeight: FontWeight.w800,
      height: 1.02,
      letterSpacing: -2.4,
    ),
    headlineMedium: TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w800,
      height: 1.08,
      letterSpacing: -1.4,
    ),
    titleLarge: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w800,
      letterSpacing: -.55,
    ),
    titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    bodyLarge: TextStyle(fontSize: 16, height: 1.45),
    bodyMedium: TextStyle(fontSize: 14, height: 1.4),
  ).apply(bodyColor: ink, displayColor: ink),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Color(0xFFDCE2D7)),
    ),
  ),
  appBarTheme: const AppBarTheme(backgroundColor: paper, foregroundColor: ink),
);

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.label, {
    required this.onPressed,
    this.icon,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: lime,
        foregroundColor: ink,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
          Flexible(child: Text(label, textAlign: TextAlign.center)),
        ],
      ),
    ),
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.label, {this.color = muted, super.key});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: TextStyle(
      color: color,
      fontSize: 11,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.6,
    ),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.color = Colors.white,
    this.padding = const EdgeInsets.all(18),
    super.key,
  });
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.icon,
    super.key,
  });
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? mist : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: selected ? ink : const Color(0xFFE3E7DC)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              if (icon != null) ...[
                CircleAvatar(
                  backgroundColor: selected ? lime : paper,
                  foregroundColor: ink,
                  child: Icon(icon, size: 20),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    Text(subtitle, style: const TextStyle(color: muted)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class Sprout extends StatelessWidget {
  const Sprout({this.grown = false, this.happy = true, super.key});
  final bool grown, happy;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(165, 140),
    painter: _SproutPainter(grown, happy),
  );
}

class _SproutPainter extends CustomPainter {
  const _SproutPainter(this.grown, this.happy);
  final bool grown, happy;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 165, size.height / 140);
    final paint = Paint();
    canvas.drawOval(
      const Rect.fromLTWH(22, 114, 121, 19),
      paint..color = const Color(0x19344726),
    );
    final leaf = Path()
      ..moveTo(82, 48)
      ..quadraticBezierTo(73, 13, 38, 17)
      ..quadraticBezierTo(35, 43, 82, 48);
    canvas.drawPath(leaf, paint..color = const Color(0xFF769142));
    final tallLeaf = Path()
      ..moveTo(79, 47)
      ..quadraticBezierTo(78, grown ? 1 : 15, 126, grown ? 1 : 16)
      ..quadraticBezierTo(122, 43, 79, 47);
    canvas.drawPath(tallLeaf, paint..color = const Color(0xFF527341));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(27, 42, 111, 77),
        const Radius.circular(39),
      ),
      paint..color = lime,
    );
    for (final x in [64.0, 101.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 79), width: 6, height: happy ? 9 : 4),
        paint..color = ink,
      );
      canvas.drawCircle(
        Offset(x + (x < 70 ? -12 : 12), 91),
        6,
        paint..color = const Color(0xFFF2AB92),
      );
    }
    if (happy) {
      canvas.drawArc(
        const Rect.fromLTWH(76, 82, 13, 12),
        0,
        3.14,
        false,
        paint
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawOval(const Rect.fromLTWH(79, 87, 7, 5), paint..color = ink);
    }
  }

  @override
  bool shouldRepaint(_SproutPainter oldDelegate) =>
      oldDelegate.grown != grown || oldDelegate.happy != happy;
}
