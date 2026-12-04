import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'setup.dart';

class _Page {
  final String image, title, body;
  final IconData icon;
  const _Page(this.image, this.title, this.body, this.icon);
}

const _pages = [
  _Page('assets/images/onboard_1.webp', 'Your shop\'s ledger,\nnow in your pocket',
      'Record every credit and payment in seconds. No more lost notebooks or forgotten dues.', Icons.menu_book_rounded),
  _Page('assets/images/onboard_2.webp', 'Get paid faster\nwith smart reminders',
      'Send polite payment reminders on WhatsApp or SMS and set due dates that notify you.', Icons.notifications_active_rounded),
  _Page('assets/images/onboard_3.webp', 'Private, locked\nand always backed up',
      'Lock the app with a PIN or fingerprint and keep a backup of every entry.', Icons.verified_user_rounded),
];

/// Three pages with parallax illustrations, morphing dots and a floating background
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with SingleTickerProviderStateMixin {
  final _pc = PageController();
  double _page = 0;
  late final AnimationController _blob = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();

  @override
  void initState() {
    super.initState();
    _pc.addListener(() => setState(() => _page = _pc.page ?? 0));
  }

  @override
  void dispose() {
    _pc.dispose();
    _blob.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    Store.I.onboarded = true;
    await Store.I.save();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(smooth(const SetupScreen()));
  }

  void _next() {
    if (_page.round() >= _pages.length - 1) {
      _finish();
    } else {
      _pc.nextPage(duration: const Duration(milliseconds: 650), curve: Curves.easeInOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _page > _pages.length - 1.5;
    final top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
      backgroundColor: K.cream,
      body: Stack(children: [
        // floating soft blobs
        AnimatedBuilder(
          animation: _blob,
          builder: (_, __) {
            final t = _blob.value * 2 * math.pi;
            return Stack(children: [
              Positioned(left: -80 + 30 * math.sin(t), top: 60 + 40 * math.cos(t), child: _blobW(260, K.mint.withValues(alpha: .55))),
              Positioned(right: -90 + 25 * math.cos(t), top: 300 + 30 * math.sin(t * 1.3), child: _blobW(220, K.goldSoft)),
            ]);
          },
        ),
        PageView.builder(
          controller: _pc,
          itemCount: _pages.length,
          itemBuilder: (_, i) {
            final d = (_page - i); // -1..1 while swiping
            final p = _pages[i];
            return Padding(
              padding: EdgeInsets.fromLTRB(28, top + 70, 28, 170),
              child: Column(children: [
                Expanded(
                  child: Transform.translate(
                    offset: Offset(d * 160, 0), // parallax: image moves slower than the page
                    child: Transform.scale(
                      scale: 1 - d.abs() * .2,
                      child: Opacity(
                        opacity: (1 - d.abs()).clamp(0.0, 1.0),
                        child: Floaty(child: Image.asset(p.image, fit: BoxFit.contain)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Transform.translate(
                  offset: Offset(d * -60, 0),
                  child: Opacity(
                    opacity: (1 - d.abs() * 1.6).clamp(0.0, 1.0),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: K.mintSoft, borderRadius: BorderRadius.circular(14)),
                        child: Icon(p.icon, color: K.emerald, size: 22),
                      ),
                      const SizedBox(height: 14),
                      Text(p.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 26, height: 1.25, fontWeight: FontWeight.w700, color: K.ink)),
                      const SizedBox(height: 12),
                      Text(p.body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14.5, height: 1.55, color: K.sub)),
                    ]),
                  ),
                ),
              ]),
            );
          },
        ),
        // top bar: logo + skip
        Positioned(
          top: top + 12,
          left: 20,
          right: 12,
          child: Row(children: [
            Image.asset('assets/images/logo.webp', width: 34, height: 34),
            const SizedBox(width: 8),
            const Text('Kredo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18, color: K.emeraldDeep)),
            const Spacer(),
            AnimatedOpacity(
              opacity: last ? 0 : 1,
              duration: const Duration(milliseconds: 250),
              child: TextButton(onPressed: last ? null : _finish, child: const Text('Skip', style: TextStyle(color: K.sub))),
            ),
          ]),
        ),
        // dots + button
        Positioned(
          left: 24,
          right: 24,
          bottom: 34 + MediaQuery.of(context).padding.bottom,
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _pages.length; i++) _dot(i),
            ]),
            const SizedBox(height: 26),
            Pressable(
              onTap: _next,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                height: 60,
                decoration: BoxDecoration(
                  gradient: last ? K.goldGrad : K.heroGrad,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: (last ? K.gold : K.emerald).withValues(alpha: .35), blurRadius: 22, offset: const Offset(0, 10))],
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Text(last ? 'Get started' : 'Next',
                        key: ValueKey(last),
                        style: TextStyle(color: last ? K.emeraldInk : Colors.white, fontSize: 16.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: last ? K.emeraldInk : Colors.white),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    ),
    );
  }

  Widget _dot(int i) {
    final a = (1 - (_page - i).abs()).clamp(0.0, 1.0);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      width: 8 + 22 * a,
      height: 8,
      decoration: BoxDecoration(
        color: Color.lerp(K.line, K.emerald, a),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  Widget _blobW(double s, Color c) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [c, c.withValues(alpha: 0)])),
      );
}
