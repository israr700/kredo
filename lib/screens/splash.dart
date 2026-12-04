import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'onboarding.dart';
import 'lock.dart';
import 'setup.dart';
import 'shell.dart';

/// Animated splash: logo pops in, gold rings ripple out, the name writes itself, then the app opens
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..forward();
  late final AnimationController _ring = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    await Future.wait([Store.I.load(), Future.delayed(const Duration(milliseconds: 2900))]);
    if (!mounted) return;
    final s = Store.I;
    s.refresh(); // applies saved theme + language
    final Widget next = !s.onboarded ? const OnboardingScreen() : (!s.hasBusiness ? const SetupScreen() : const Shell());
    Navigator.of(context).pushReplacement(smooth(s.pin.isNotEmpty && s.hasBusiness ? LockScreen(next: next) : next));
  }

  @override
  void dispose() {
    _intro.dispose();
    _ring.dispose();
    super.dispose();
  }

  double _seg(double a, double b) => ((_intro.value - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
      backgroundColor: K.emeraldDeep,
      body: AnimatedBuilder(
        animation: Listenable.merge([_intro, _ring]),
        builder: (_, __) {
          final logo = Curves.elasticOut.transform(_seg(.05, .55));
          final name = _seg(.35, .75);
          final tag = Curves.easeOut.transform(_seg(.6, .9));
          final bg = Curves.easeOut.transform(_seg(0, .6));
          const word = 'Kredo';
          final shown = (word.length * name).ceil().clamp(0, word.length);
          return Stack(fit: StackFit.expand, children: [
            Opacity(
              opacity: bg,
              child: Transform.scale(
                scale: 1.15 - .15 * bg,
                child: Image.asset('assets/images/header_bg.webp', fit: BoxFit.cover),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 1.1,
                  colors: [Colors.transparent, K.emeraldInk.withValues(alpha: .55)],
                ),
              ),
            ),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(
                  width: 240,
                  height: 240,
                  child: Stack(alignment: Alignment.center, children: [
                    for (var i = 0; i < 3; i++) _ripple((_ring.value + i / 3) % 1.0, logo),
                    Transform.scale(
                      scale: .3 + .7 * logo,
                      child: Transform.rotate(
                        angle: (1 - logo) * -.4,
                        child: Container(
                          width: 150,
                          height: 150,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFCF5EC),
                            borderRadius: BorderRadius.circular(42),
                            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .3), blurRadius: 40, offset: const Offset(0, 18))],
                          ),
                          child: Image.asset('assets/images/logo.webp'),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 18),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < word.length; i++)
                    AnimatedOpacity(
                      opacity: i < shown ? 1 : 0,
                      duration: const Duration(milliseconds: 260),
                      child: AnimatedSlide(
                        offset: i < shown ? Offset.zero : const Offset(0, .5),
                        duration: const Duration(milliseconds: 380),
                        curve: Curves.easeOutBack,
                        child: Text(word[i],
                            style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w700, letterSpacing: 1.5)),
                      ),
                    ),
                ]),
                const SizedBox(height: 6),
                Opacity(
                  opacity: tag,
                  child: Transform.translate(
                    offset: Offset(0, 10 * (1 - tag)),
                    child: Column(children: [
                      Container(
                        width: 70 * tag,
                        height: 3,
                        decoration: BoxDecoration(gradient: K.goldGrad, borderRadius: BorderRadius.circular(3)),
                      ),
                      const SizedBox(height: 12),
                      Text('CREDIT  ·  UDHAAR  ·  BOOK',
                          style: TextStyle(color: K.mint.withValues(alpha: .9), fontSize: 12.5, letterSpacing: 3, fontWeight: FontWeight.w500)),
                    ]),
                  ),
                ),
              ]),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 38 + MediaQuery.of(context).padding.bottom,
              child: Opacity(
                opacity: tag,
                child: Text('Developed by Israr',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .6), fontSize: 12, letterSpacing: .5)),
              ),
            ),
          ]);
        },
      ),
    ),
    );
  }

  Widget _ripple(double t, double show) {
    final size = 150 + 110 * t;
    return Opacity(
      opacity: (1 - t) * .55 * show.clamp(0.0, 1.0),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(42 + 60 * t),
          border: Border.all(color: K.gold, width: 2 - t),
        ),
        transform: Matrix4.rotationZ(t * math.pi / 8),
        transformAlignment: Alignment.center,
      ),
    );
  }
}
