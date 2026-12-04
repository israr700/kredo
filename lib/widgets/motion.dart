import 'package:flutter/material.dart';

/// Fades + slides its child in after [delay] (used for staggered entrances)
class FadeSlide extends StatefulWidget {
  final Widget child;
  final int delay; // ms
  final Offset from;
  final int duration;
  const FadeSlide({super.key, required this.child, this.delay = 0, this.from = const Offset(0, .18), this.duration = 650});
  @override
  State<FadeSlide> createState() => _FadeSlideState();
}

class _FadeSlideState extends State<FadeSlide> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.duration));
  late final Animation<double> _a = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        child: widget.child,
        builder: (_, child) => Opacity(
          opacity: _a.value,
          child: FractionalTranslation(translation: Offset.lerp(widget.from, Offset.zero, _a.value)!, child: child),
        ),
      );
}

/// Counts a number up from 0 (or from the old value) whenever [value] changes
class CountUp extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle style;
  final int duration;
  const CountUp({super.key, required this.value, required this.format, required this.style, this.duration = 1300});
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: value),
        duration: Duration(milliseconds: duration),
        curve: Curves.easeOutExpo,
        builder: (_, v, __) => Text(format(v), style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
}

/// Shrinks slightly while pressed (tactile feel)
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Pressable({super.key, required this.child, this.onTap, this.scale = .96});
  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _down = true),
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _down ? widget.scale : 1,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      );
}

/// Gently floats its child up and down forever (illustrations)
class Floaty extends StatefulWidget {
  final Widget child;
  final double amp;
  final int ms;
  const Floaty({super.key, required this.child, this.amp = 8, this.ms = 3200});
  @override
  State<Floaty> createState() => _FloatyState();
}

class _FloatyState extends State<Floaty> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: Duration(milliseconds: widget.ms))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        child: widget.child,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, (Curves.easeInOut.transform(_c.value) - .5) * 2 * widget.amp),
          child: child,
        ),
      );
}

/// Page route: fade + slight zoom (used everywhere for a consistent feel)
Route<T> smooth<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 520),
      reverseTransitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(scale: Tween(begin: .96, end: 1.0).animate(c), child: child),
        );
      },
    );
