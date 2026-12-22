import 'package:flutter/material.dart';

/// Tells widgets whether motion is allowed. Set once near the root from the
/// player's "animations" switch and the phone's "remove animations" setting.
class MotionScope extends InheritedWidget {
  const MotionScope({super.key, required this.enabled, required super.child});

  final bool enabled;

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

/// Kept so existing screens still compile. Entrance animations were removed
/// for speed: this simply shows its child.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = Duration.zero,
    this.offset = Offset.zero,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  @override
  Widget build(BuildContext context) => child;
}

/// A quick, light press effect: shrinks a little while held.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.98});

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
      onPointerDown: widget.onTap == null || !animate ? null : (_) => setState(() => _down = true),
      onPointerUp: (_) {
        if (_down) setState(() => _down = false);
      },
      onPointerCancel: (_) {
        if (_down) setState(() => _down = false);
      },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 90),
        child: widget.child,
      ),
    );
  }
}

/// Kept so existing screens still compile. The pulsing glow was removed: it
/// simply shows its child.
class PulseGlow extends StatelessWidget {
  const PulseGlow({
    super.key,
    required this.child,
    this.color = const Color(0xFFE58A2E),
    this.radius = 24,
    this.period = Duration.zero,
  });

  final Widget child;
  final Color color;
  final double radius;
  final Duration period;

  @override
  Widget build(BuildContext context) => child;
}

/// A number shown as plain text. (It used to count up; that was removed.)
class CountUp extends StatelessWidget {
  const CountUp({
    super.key,
    required this.value,
    this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = Duration.zero,
  });

  final int value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final Duration duration;

  @override
  Widget build(BuildContext context) => Text('$prefix$value$suffix', style: style);
}

/// A plain, short fade between screens.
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
    return FadeTransition(
      opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
      child: child,
    );
  }
}
