import 'package:flutter/material.dart';

/// Motion tokens. Everything animates with the same few durations and one
/// easing curve, so the app feels coherent. When the OS asks for reduced
/// motion, durations collapse to zero.
abstract final class Motion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration base = Duration(milliseconds: 280);
  static const Duration slow = Duration(milliseconds: 520);
  static const Curve curve = Curves.easeOutCubic;
  static const Curve spring = Curves.easeOutBack;

  /// Delay between items in a staggered list.
  static const Duration step = Duration(milliseconds: 45);

  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;

  /// Stagger delay for the [index]th item; items past [cap] appear together.
  static Duration stagger(int index, {int cap = 10}) =>
      step * (index < cap ? index : cap);
}

/// Fades and slides its child in once, after an optional [delay].
/// Uses one controller (no timers), so it settles cleanly in tests.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = Motion.slow,
    this.offset = const Offset(0, 14),
    this.scale = 1,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Starting offset in logical pixels.
  final Offset offset;

  /// Starting scale (1 = no scale).
  final double scale;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMicroseconds == 0
        ? 0.0
        : widget.delay.inMicroseconds / total.inMicroseconds;
    _t = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Motion.curve),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      if (Motion.reduced(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final v = _t.value;
        final s = widget.scale + (1 - widget.scale) * v;
        return Opacity(
          opacity: v.clamp(0, 1),
          child: Transform.translate(
            offset: widget.offset * (1 - v),
            child: s == 1 ? child : Transform.scale(scale: s, child: child),
          ),
        );
      },
    );
  }
}

/// Counts up to [value] and re-animates from the old value when it changes.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = const Duration(milliseconds: 900),
  });

  final num value;
  final String Function(num value) format;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value.toDouble()),
      duration: Motion.of(context, duration),
      curve: Curves.easeOutQuart,
      builder: (context, v, _) => Text(
        format(value is int ? v.round() : v),
        style: style,
        maxLines: 1,
      ),
    );
  }
}

/// Adds hover lift and press shrink to any tappable surface.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.liftOnHover = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final bool liftOnHover;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _hover = false;
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final scale = _down ? 0.97 : 1.0;
    final lift = _hover && widget.liftOnHover && enabled ? -3.0 : 0.0;
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: enabled ? () => setState(() => _down = false) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: widget.onTap,
        child: AnimatedSlide(
          offset: Offset(0, lift / 100),
          duration: Motion.of(context, Motion.fast),
          curve: Motion.curve,
          child: AnimatedScale(
            scale: scale,
            duration: Motion.of(context, Motion.fast),
            curve: Motion.curve,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

/// Cross-fades and slides between values, e.g. totals that change.
class AnimatedValueSwitcher extends StatelessWidget {
  const AnimatedValueSwitcher({
    super.key,
    required this.valueKey,
    required this.child,
    this.alignment = Alignment.centerRight,
  });

  final Object valueKey;
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.of(context, Motion.base),
      switchInCurve: Motion.curve,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.35),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(valueKey), child: child),
    );
  }
}
