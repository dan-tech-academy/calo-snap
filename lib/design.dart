import 'package:flutter/material.dart';

import 'apple_theme.dart';

export 'apple_theme.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(
    this.label, {
    required this.onPressed,
    this.icon,
    this.expand = true,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.apple;
    final foreground = onPressed == null ? c.secondary : c.onAccent;
    return SizedBox(
      width: expand ? double.infinity : null,
      child: ApplePress(
        onTap: onPressed,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: onPressed == null ? c.elevated : c.orange,
            shape: AppleShape.capsule,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppleSpace.inset,
              vertical: 15,
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: foreground),
                  const SizedBox(width: AppleSpace.s),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.label, {this.color, super.key});
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: color ?? context.apple.secondary, letterSpacing: .7),
  );
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(AppleSpace.l),
    super.key,
  });
  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: ShapeDecoration(
      color: color ?? context.apple.card,
      shape: AppleShape.card,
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
  Widget build(BuildContext context) {
    final c = context.apple;
    return ApplePress(
      selected: selected,
      onTap: onTap,
      child: SurfaceCard(
        color: selected ? c.tint(c.orange) : c.card,
        padding: const EdgeInsets.all(AppleSpace.l),
        child: Row(
          children: [
            if (icon != null) ...[
              CircleAvatar(
                backgroundColor: selected ? c.orange : c.elevated,
                foregroundColor: selected ? c.onAccent : c.secondary,
                child: Icon(icon, size: 20),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  Text(subtitle, style: TextStyle(color: c.secondary)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            if (selected) Icon(Icons.check_circle, size: 21, color: c.action),
          ],
        ),
      ),
    );
  }
}

class AppleFormSheet extends StatelessWidget {
  const AppleFormSheet({
    required this.title,
    required this.content,
    required this.action,
    super.key,
  });
  final String title;
  final Widget content;
  final Widget action;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: AppleSpace.page,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppleSpace.l),
        content,
        const SizedBox(height: AppleSpace.l),
        action,
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    ),
  );
}

class Sprout extends StatelessWidget {
  const Sprout({this.grown = false, this.happy = true, super.key});
  final bool grown, happy;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(165, 140),
    painter: _SproutPainter(grown, happy, context.apple),
  );
}

class _SproutPainter extends CustomPainter {
  const _SproutPainter(this.grown, this.happy, this.colors);
  final bool grown, happy;
  final AppleColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 165, size.height / 140);
    final paint = Paint();
    canvas.drawOval(
      const Rect.fromLTWH(22, 114, 121, 19),
      paint..color = colors.label.withValues(alpha: .08),
    );
    final leaf = Path()
      ..moveTo(82, 48)
      ..quadraticBezierTo(73, 13, 38, 17)
      ..quadraticBezierTo(35, 43, 82, 48);
    canvas.drawPath(leaf, paint..color = colors.green);
    final tallLeaf = Path()
      ..moveTo(79, 47)
      ..quadraticBezierTo(78, grown ? 1 : 15, 126, grown ? 1 : 16)
      ..quadraticBezierTo(122, 43, 79, 47);
    canvas.drawPath(
      tallLeaf,
      paint..color = colors.green.withValues(alpha: .75),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(27, 42, 111, 77),
        const Radius.circular(39),
      ),
      paint..color = colors.orange,
    );
    for (final x in [64.0, 101.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 79), width: 6, height: happy ? 9 : 4),
        paint..color = colors.onAccent,
      );
      canvas.drawCircle(
        Offset(x + (x < 70 ? -12 : 12), 91),
        6,
        paint..color = colors.protein.withValues(alpha: .45),
      );
    }
    if (happy) {
      canvas.drawArc(
        const Rect.fromLTWH(76, 82, 13, 12),
        0,
        3.14,
        false,
        paint
          ..color = colors.onAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    } else {
      canvas.drawOval(
        const Rect.fromLTWH(79, 87, 7, 5),
        paint..color = colors.onAccent,
      );
    }
  }

  @override
  bool shouldRepaint(_SproutPainter oldDelegate) =>
      oldDelegate.grown != grown ||
      oldDelegate.happy != happy ||
      oldDelegate.colors.dark != colors.dark;
}
