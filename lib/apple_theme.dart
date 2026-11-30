import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppleSpace {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const inset = 20.0;
  static const xl = 24.0;
  static const section = 32.0;
  static const page = EdgeInsets.fromLTRB(inset, s, inset, xl);
}

abstract final class AppleShape {
  static const field = ContinuousRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(24)),
  );
  static const card = ContinuousRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(36)),
  );
  static const sheet = ContinuousRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(44)),
  );
  static const capsule = StadiumBorder();
}

class AppleColors extends ThemeExtension<AppleColors> {
  const AppleColors(this.dark);

  final bool dark;
  Color get background =>
      dark ? const Color(0xFF000000) : const Color(0xFFF2F2F7);
  Color get card => dark ? const Color(0xFF1C1C1E) : const Color(0xFFFFFFFF);
  Color get elevated =>
      dark ? const Color(0xFF2C2C2E) : const Color(0xFFF2F2F7);
  Color get field => dark ? elevated : card;
  Color get segmentTrack =>
      dark ? const Color(0xFF242426) : label.withValues(alpha: .10);
  Color get segmentThumb => dark ? const Color(0xFF707075) : card;
  Color get label => dark ? const Color(0xFFFFFFFF) : const Color(0xFF000000);
  Color get secondary =>
      dark ? const Color(0xFFAEAEB2) : const Color(0xFF636366);
  Color get tertiary =>
      dark ? const Color(0xFF8E8E93) : const Color(0xFF76767B);
  Color get orange => dark ? const Color(0xFFFF9F0A) : const Color(0xFFFF9500);
  Color get action => dark ? orange : const Color(0xFF984F00);
  Color get onAccent => const Color(0xFF191000);
  Color get protein => dark ? const Color(0xFFFF375F) : const Color(0xFFFF2D55);
  Color get blue => dark ? const Color(0xFF0A84FF) : const Color(0xFF007AFF);
  Color get yellow => dark ? const Color(0xFFFFD60A) : const Color(0xFFFFCC00);
  Color get green => dark ? const Color(0xFF30D158) : const Color(0xFF34C759);
  Color get purple => dark ? const Color(0xFFBF5AF2) : const Color(0xFFAF52DE);
  Color tint(Color color) =>
      Color.alphaBlend(color.withValues(alpha: .15), card);

  @override
  AppleColors copyWith({bool? dark}) => AppleColors(dark ?? this.dark);

  @override
  AppleColors lerp(AppleColors? other, double t) =>
      other == null || t < .5 ? this : other;
}

extension AppleContext on BuildContext {
  AppleColors get apple =>
      Theme.of(this).extension<AppleColors>() ??
      AppleColors(Theme.of(this).brightness == Brightness.dark);
}

ThemeData appleTheme(Brightness brightness, TargetPlatform platform) {
  final c = AppleColors(brightness == Brightness.dark);
  final font = platform == TargetPlatform.iOS ? '.SF UI Text' : 'Inter';
  TextStyle type(
    double size,
    FontWeight weight, {
    double spacing = 0,
    double height = 1.2,
  }) => TextStyle(
    fontFamily: font,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
    fontFeatures: const [FontFeature.tabularFigures()],
    fontVariations: platform == TargetPlatform.iOS
        ? null
        : [FontVariation('wght', weight.value.toDouble())],
  );
  final typography = TextTheme(
    displaySmall: type(52, FontWeight.w700, spacing: -2.6),
    headlineLarge: type(34, FontWeight.w700, spacing: -1.1, height: 1.12),
    headlineMedium: type(28, FontWeight.w700, spacing: -.7),
    titleLarge: type(22, FontWeight.w700, spacing: -.5),
    titleMedium: type(17, FontWeight.w600, spacing: -.35),
    bodyLarge: type(17, FontWeight.w400, height: 1.4),
    bodyMedium: type(15, FontWeight.w400, height: 1.35),
    bodySmall: type(13, FontWeight.w400),
    labelLarge: type(17, FontWeight.w600),
    labelMedium: type(13, FontWeight.w600),
    labelSmall: type(11, FontWeight.w600, spacing: .5),
  ).apply(bodyColor: c.label, displayColor: c.label);
  final pages = <TargetPlatform, PageTransitionsBuilder>{
    for (final platform in TargetPlatform.values)
      platform: const CupertinoPageTransitionsBuilder(),
  };
  return ThemeData(
    brightness: brightness,
    fontFamily: font,
    textTheme: typography,
    extensions: [c],
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    colorScheme: ColorScheme.fromSeed(
      brightness: brightness,
      seedColor: c.orange,
      primary: c.orange,
      onPrimary: c.onAccent,
      surface: c.card,
      onSurface: c.label,
      onSurfaceVariant: c.secondary,
    ),
    dividerColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    pageTransitionsTheme: PageTransitionsTheme(builders: pages),
    cupertinoOverrideTheme: CupertinoThemeData(
      brightness: brightness,
      primaryColor: c.action,
      scaffoldBackgroundColor: c.background,
      textTheme: CupertinoTextThemeData(
        textStyle: typography.bodyLarge,
        navTitleTextStyle: typography.titleMedium,
        navLargeTitleTextStyle: typography.headlineLarge,
        actionTextStyle: typography.bodyLarge?.copyWith(color: c.action),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: c.action),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: c.action),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.field,
      labelStyle: TextStyle(color: c.secondary),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppleSpace.l,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      dragHandleColor: c.tertiary.withValues(alpha: .5),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: c.elevated,
      contentTextStyle: typography.bodyMedium,
      behavior: SnackBarBehavior.floating,
      shape: AppleShape.card,
    ),
  );
}

class AppleScrollBehavior extends MaterialScrollBehavior {
  const AppleScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

class ApplePress extends StatefulWidget {
  const ApplePress({
    required this.child,
    required this.onTap,
    this.label,
    this.selected,
    super.key,
  });

  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final bool? selected;

  @override
  State<ApplePress> createState() => _ApplePressState();
}

class _ApplePressState extends State<ApplePress> {
  bool _pressed = false;
  bool _focused = false;

  void _activate() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: widget.label,
      selected: widget.selected,
      child: FocusableActionDetector(
        enabled: onTap != null,
        onShowFocusHighlight: (visible) => setState(() => _focused = visible),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: onTap == null
              ? null
              : (_) => setState(() => _pressed = true),
          onTapUp: onTap == null
              ? null
              : (_) => setState(() => _pressed = false),
          onTapCancel: onTap == null
              ? null
              : () => setState(() => _pressed = false),
          onTap: onTap == null ? null : _activate,
          child: AnimatedScale(
            scale: _pressed && !reduceMotion ? .96 : 1,
            duration: Duration(milliseconds: _pressed ? 95 : 320),
            curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
            child: Opacity(opacity: _focused ? .78 : 1, child: widget.child),
          ),
        ),
      ),
    );
  }
}

class AppleContentTransition extends StatelessWidget {
  const AppleContentTransition({
    required this.stage,
    required this.direction,
    required this.child,
    super.key,
  });

  final Object stage;
  final int direction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animate = direction != 0 && !MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      key: ValueKey(stage),
      tween: Tween(begin: animate ? 0 : 1, end: 1),
      duration: animate ? const Duration(milliseconds: 350) : Duration.zero,
      child: child,
      builder: (context, value, child) {
        return ClipRect(
          child: FractionalTranslation(
            translation: Offset(
              direction * .12 * (1 - Curves.easeOutBack.transform(value)),
              0,
            ),
            child: Opacity(
              opacity: Curves.easeOut.transform(value),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class ApplePage extends StatelessWidget {
  const ApplePage({
    required this.title,
    required this.children,
    this.trailing,
    this.leading,
    this.showBack = false,
    this.padding = AppleSpace.page,
    super.key,
  });

  final String title;
  final List<Widget> children;
  final Widget? trailing, leading;
  final bool showBack;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      CupertinoSliverNavigationBar(
        largeTitle: Text(title),
        backgroundColor: context.apple.background.withValues(alpha: .83),
        border: null,
        leading:
            leading ??
            (showBack
                ? IconButton(
                    tooltip: 'Back',
                    icon: const Icon(CupertinoIcons.chevron_left, size: 20),
                    color: context.apple.action,
                    onPressed: () => Navigator.maybePop(context),
                  )
                : null),
        trailing: trailing,
        automaticallyImplyLeading: false,
        automaticallyImplyTitle: false,
        transitionBetweenRoutes: false,
        brightness: Theme.of(context).brightness,
      ),
      SliverSafeArea(
        top: false,
        sliver: SliverPadding(
          padding: padding,
          sliver: SliverList.list(children: children),
        ),
      ),
    ],
  );
}

class AppleSegments<T extends Object> extends StatelessWidget {
  const AppleSegments({
    required this.labels,
    required this.value,
    required this.onChanged,
    super.key,
  });
  final Map<T, String> labels;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.apple;
    final position = labels.keys.toList().indexOf(value);
    final end = labels.length - 1;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: c.segmentTrack,
        shape: AppleShape.field,
      ),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Stack(
          children: [
            if (position >= 0)
              Positioned.fill(
                child: AnimatedAlign(
                  alignment: AlignmentDirectional(
                    end == 0 ? 0 : 2 * position / end - 1,
                    0,
                  ),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 340),
                  curve: Curves.easeOutQuart,
                  child: FractionallySizedBox(
                    widthFactor: 1 / labels.length,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: c.segmentThumb,
                        shape: AppleShape.field,
                      ),
                    ),
                  ),
                ),
              ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final choice in labels.entries)
                  Flexible(
                    fit: FlexFit.loose,
                    child: ApplePress(
                      selected: choice.key == value,
                      onTap: () {
                        if (choice.key != value) onChanged(choice.key);
                      },
                      child: Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 38),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        child: Text(
                          choice.value,
                          style: Theme.of(context).textTheme.labelMedium,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<T?> showAppleSheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.apple.card,
      shape: AppleShape.sheet,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(top: false, child: builder(context)),
      ),
    );

class AppleTabBar extends StatelessWidget {
  const AppleTabBar({
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = context.apple;
    const tabs = [
      ('Diary', CupertinoIcons.calendar),
      ('Pip', CupertinoIcons.leaf_arrow_circlepath),
      ('Progress', CupertinoIcons.chart_bar_alt_fill),
    ];
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: ColoredBox(
          color: c.card.withValues(alpha: .82),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                for (final (i, (label, icon)) in tabs.indexed)
                  Expanded(
                    child: ApplePress(
                      selected: i == selected,
                      onTap: () => onSelected(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icon,
                              size: 23,
                              color: i == selected ? c.action : c.secondary,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              label,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    color: i == selected
                                        ? c.action
                                        : c.secondary,
                                    letterSpacing: 0,
                                  ),
                            ),
                          ],
                        ),
                      ),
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
