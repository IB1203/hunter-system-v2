import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// Tells animated widgets whether motion is allowed. Set once near the root
/// from the player's "animations" switch.
class MotionScope extends InheritedWidget {
  const MotionScope({super.key, required this.enabled, required super.child});

  final bool enabled;

  /// True when this widget tree may animate (switch on and the phone's
  /// "reduce motion" setting off).
  static bool of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<MotionScope>();
    final system = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return (scope?.enabled ?? true) && !system;
  }

  @override
  bool updateShouldNotify(MotionScope old) => old.enabled != enabled;
}

/// Tells panels to use a stronger, more opaque style for readability.
class A11yScope extends InheritedWidget {
  const A11yScope({super.key, required this.highContrast, required super.child});

  final bool highContrast;

  static bool highContrastOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<A11yScope>()?.highContrast ?? false;

  @override
  bool updateShouldNotify(A11yScope old) => old.highContrast != highContrast;
}

/// Fades and slides its child in, optionally after a delay. Use [delay] to
/// stagger a list so it builds in like a System window booting up.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 450),
    this.offset = const Offset(0, 18),
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  @override
  Widget build(BuildContext context) {
    if (!MotionScope.of(context)) return child;
    return _Delayed(
      delay: delay,
      builder: (started) => AnimatedOpacity(
        opacity: started ? 1 : 0,
        duration: duration,
        curve: Curves.easeOut,
        child: AnimatedSlide(
          offset: started ? Offset.zero : Offset(offset.dx / 100, offset.dy / 100),
          duration: duration,
          curve: Curves.easeOutCubic,
          child: child,
        ),
      ),
    );
  }
}

class _Delayed extends StatefulWidget {
  const _Delayed({required this.delay, required this.builder});
  final Duration delay;
  final Widget Function(bool started) builder;

  @override
  State<_Delayed> createState() => _DelayedState();
}

class _DelayedState extends State<_Delayed> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    final delay = widget.delay > const Duration(milliseconds: 400)
        ? const Duration(milliseconds: 400)
        : widget.delay;
    Future<void>.delayed(delay, () {
      if (mounted) setState(() => _started = true);
    });
  }

  @override
  Widget build(BuildContext context) => widget.builder(_started);
}

/// Scales slightly while pressed, for tactile taps.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.97});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final animate = MotionScope.of(context);
    return Listener(
      onPointerDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down && animate ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// A soft breathing glow behind its child.
class PulseGlow extends StatefulWidget {
  const PulseGlow({
    super.key,
    required this.child,
    this.color = Hx.mana,
    this.radius = 24,
    this.period = const Duration(milliseconds: 2200),
  });

  final Widget child;
  final Color color;
  final double radius;
  final Duration period;

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.period);
  late final Animation<double> _fade =
      Tween<double>(begin: 0.45, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = MotionScope.of(context);
    if (animate && !_running) {
      _c.repeat(reverse: true);
      _running = true;
    } else if (!animate && _running) {
      _c.stop();
      _running = false;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The blurred shadow is painted once and cached; only its opacity changes
    // each frame, which is cheap. (Animating the blur itself is not.)
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: FadeTransition(
                opacity: _fade,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: widget.color.withValues(alpha: 0.28),
                        blurRadius: widget.radius,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Counts a number up from zero (or from its previous value) when it appears
/// or changes.
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 900),
  });

  final int value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final animate = MotionScope.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : value.toDouble(), end: value.toDouble()),
      duration: animate ? duration : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('$prefix${v.round()}$suffix', style: style),
    );
  }
}

/// A page transition that fades and rises, used for every route.
class HunterPageTransitions extends PageTransitionsBuilder {
  const HunterPageTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const RepaintBoundary(
              child: CustomPaint(painter: GlassBackdropPainter(0)),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// The animated glass backdrop (soft drifting colour). Sits once at the root.
class AuroraBackground extends StatefulWidget {
  const AuroraBackground({super.key, required this.child, this.animated = false});

  final Widget child;

  /// Drift slowly. Off by default: a still backdrop is painted once and then
  /// costs nothing, which keeps scrolling smooth on every phone.
  final bool animated;

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 40));
  bool _running = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = MotionScope.of(context) && widget.animated;
    if (animate && !_running) {
      _c.repeat();
      _running = true;
    } else if (!animate && _running) {
      _c.stop();
      _running = false;
    }
  }

  @override
  void didUpdateWidget(AuroraBackground old) {
    super.didUpdateWidget(old);
    if (old.animated != widget.animated) didChangeDependencies();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: widget.animated
              ? AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) => CustomPaint(painter: GlassBackdropPainter(_c.value)),
                )
              : const CustomPaint(painter: GlassBackdropPainter(0)),
        ),
        widget.child,
      ],
    );
  }
}

/// The backdrop behind every screen: warm brown, amber and peach light that
/// drifts slowly, like an out-of-focus room behind a pane of glass. There are no hard shapes, so the glass panels have smooth,
/// colourful light to frost.
class GlassBackdropPainter extends CustomPainter {
  const GlassBackdropPainter(this.t);

  /// Loop position 0..1. Use 0 for a still backdrop.
  final double t;

  // x, y (fractions of the screen), radius (fraction of the height), colour,
  // phase, drift speed.
  static const _fields = <_Field>[
    _Field(0.14, 0.10, 0.50, Color(0xFF8A6552), 0.00, 1),
    _Field(0.90, 0.34, 0.56, Color(0xFFD9824A), 0.30, 1),
    _Field(0.10, 0.66, 0.52, Color(0xFFB5543A), 0.55, 1),
    _Field(0.84, 0.94, 0.50, Color(0xFFE48B4C), 0.80, 1),
    _Field(0.50, 0.50, 0.36, Color(0xFFEDB38C), 0.15, 2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1E1410), Color(0xFF38241B), Color(0xFF140C09)],
        ).createShader(rect),
    );

    for (final f in _fields) {
      final a = 2 * math.pi * (t * f.speed + f.phase);
      final c = Offset(
        size.width * (f.x + 0.05 * math.sin(a)),
        size.height * (f.y + 0.035 * math.cos(a * 1.3)),
      );
      final r = size.height * f.radius;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              f.color.withValues(alpha: 0.50),
              f.color.withValues(alpha: 0.16),
              f.color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.5, 1.0],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // A soft vignette keeps the edges deep and text crisp.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 1.15,
          colors: [
            const Color(0x00000000),
            const Color(0xFF000000).withValues(alpha: 0.38),
          ],
          stops: const [0.55, 1.0],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(GlassBackdropPainter old) => old.t != t;
}

class _Field {
  const _Field(this.x, this.y, this.radius, this.color, this.phase, this.speed);
  final double x;
  final double y;
  final double radius;
  final Color color;
  final double phase;
  final double speed;
}

/// Bursts of coloured sparks, used on level-ups and boss kills.
class SparkBurst extends StatefulWidget {
  const SparkBurst({super.key, this.color = Hx.gold, this.count = 36});

  final Color color;
  final int count;

  @override
  State<SparkBurst> createState() => _SparkBurstState();
}

class _SparkBurstState extends State<SparkBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void initState() {
    super.initState();
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!MotionScope.of(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _SparkPainter(_c.value, widget.color, widget.count),
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.t, this.color, this.count);
  final double t;
  final Color color;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.28);
    final eased = Curves.easeOutCubic.transform(t);
    for (var i = 0; i < count; i++) {
      final a = (i / count) * 2 * math.pi + i * 0.37;
      final dist = (80 + (i % 7) * 26) * eased;
      final pos = origin + Offset(math.cos(a) * dist, math.sin(a) * dist + 60 * t * t);
      final alpha = (1 - t).clamp(0.0, 1.0);
      canvas.drawCircle(pos, 2.4 * (1 - t) + 0.6, Paint()..color = color.withValues(alpha: alpha));
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}
