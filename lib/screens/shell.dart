import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import 'home.dart';
import 'settings.dart';

/// Main frame: 4 tabs with an animated floating nav bar and a centre "add" button
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  static const _items = [
    (Icons.space_dashboard_rounded, 'Home'),
    (Icons.people_alt_rounded, 'Parties'),
    (Icons.insights_rounded, 'Reports'),
    (Icons.tune_rounded, 'Settings'),
  ];

  void _soon(String what) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$what arrives in the next step')));

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(onSoon: _soon),
      const _Soon(title: 'Customers & Suppliers', image: 'assets/images/empty_customers.webp', step: 2),
      const _Soon(title: 'Reports & PDF statements', image: 'assets/images/empty_entries.webp', step: 3),
      const SettingsTab(),
    ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _tab == 0 ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(a), child: child),
        ),
        child: KeyedSubtree(key: ValueKey(_tab), child: pages[_tab]),
      ),
      bottomNavigationBar: _nav(),
    ),
    );
  }

  Widget _nav() {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom + 12),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: K.emeraldInk,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [BoxShadow(color: K.emeraldInk.withValues(alpha: .35), blurRadius: 26, offset: const Offset(0, 12))],
        ),
        child: Row(children: [
          for (var i = 0; i < 2; i++) _navItem(i),
          _addButton(),
          for (var i = 2; i < 4; i++) _navItem(i),
        ]),
      ),
    );
  }

  Widget _navItem(int i) {
    final sel = _tab == i;
    final (icon, label) = _items[i];
    return Expanded(
      child: Pressable(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _tab = i);
        },
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutBack,
            padding: EdgeInsets.symmetric(horizontal: sel ? 16 : 0, vertical: 5),
            decoration: BoxDecoration(color: sel ? K.gold : Colors.transparent, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, size: 22, color: sel ? K.emeraldInk : Colors.white.withValues(alpha: .6)),
          ),
          const SizedBox(height: 3),
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 250),
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 10.5,
              fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
              color: sel ? Colors.white : Colors.white.withValues(alpha: .55),
            ),
            child: Text(label),
          ),
        ]),
      ),
    );
  }

  Widget _addButton() => Pressable(
        onTap: () {
          HapticFeedback.mediumImpact();
          _soon('Adding entries');
        },
        child: Container(
          width: 56,
          height: 56,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            gradient: K.goldGrad,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: K.gold.withValues(alpha: .45), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: const Icon(Icons.add_rounded, color: K.emeraldInk, size: 30),
        ),
      );
}

class _Soon extends StatelessWidget {
  final String title, image;
  final int step;
  const _Soon({required this.title, required this.image, required this.step});
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(40, 0, 40, 100),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Floaty(child: Image.asset(image, width: 200)),
              const SizedBox(height: 18),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text('Coming in step $step', style: const TextStyle(color: K.sub)),
            ]),
          ),
        ),
      );
}
