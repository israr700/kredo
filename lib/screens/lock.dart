import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../data/store.dart';
import '../i18n.dart';
import '../theme.dart';
import '../widgets/motion.dart';

/// Fingerprint / face unlock (false when not available or cancelled)
Future<bool> bioUnlock() async {
  try {
    final a = LocalAuthentication();
    if (!await a.isDeviceSupported() || !await a.canCheckBiometrics) return false;
    return await a.authenticate(
      localizedReason: tr('Unlock Kredo'),
      options: const AuthenticationOptions(biometricOnly: true, stickyAuth: true),
    );
  } catch (_) {
    return false;
  }
}

Future<bool> bioAvailable() async {
  try {
    final a = LocalAuthentication();
    return await a.isDeviceSupported() && await a.canCheckBiometrics;
  } catch (_) {
    return false;
  }
}

/// PIN pad used to unlock the app ([next] != null) or to set a new PIN ([setMode])
class LockScreen extends StatefulWidget {
  final Widget? next;
  final bool setMode;
  const LockScreen({super.key, this.next, this.setMode = false});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  String _pin = '';
  String? _first; // set mode: first entry
  bool _error = false;
  late final AnimationController _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    if (!widget.setMode && Store.I.bio) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _bio());
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  Future<void> _bio() async {
    if (await bioUnlock()) _open();
  }

  void _open() {
    if (!mounted) return;
    if (widget.next != null) {
      Navigator.of(context).pushReplacement(smooth(widget.next!));
    } else {
      Navigator.pop(context, true);
    }
  }

  void _tap(String d) {
    HapticFeedback.selectionClick();
    if (d == '<') {
      if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
      return;
    }
    if (_pin.length >= 4) return;
    setState(() {
      _pin += d;
      _error = false;
    });
    if (_pin.length == 4) Future.delayed(const Duration(milliseconds: 160), _check);
  }

  void _wrong() {
    HapticFeedback.heavyImpact();
    _shake.forward(from: 0);
    setState(() {
      _error = true;
      _pin = '';
    });
  }

  void _check() {
    if (!mounted) return;
    if (widget.setMode) {
      if (_first == null) {
        setState(() {
          _first = _pin;
          _pin = '';
        });
      } else if (_first == _pin) {
        Store.I.pin = _pin;
        Store.I.save();
        Navigator.pop(context, true);
      } else {
        _first = null;
        _wrong();
      }
      return;
    }
    if (_pin == Store.I.pin) {
      _open();
    } else {
      _wrong();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.setMode ? (_first == null ? tr('Set a 4-digit PIN') : tr('Confirm your PIN')) : tr('Enter your PIN');
    return Scaffold(
      backgroundColor: K.emeraldDeep,
      body: Stack(fit: StackFit.expand, children: [
        Opacity(opacity: .55, child: Image.asset('assets/images/header_bg.webp', fit: BoxFit.cover)),
        SafeArea(
          child: Column(children: [
            if (widget.setMode)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(onPressed: () => Navigator.pop(context, false), icon: const Icon(Icons.close_rounded, color: Colors.white)),
              ),
            const Spacer(),
            FadeSlide(
              child: Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: const Color(0xFFFCF5EC), borderRadius: BorderRadius.circular(26)),
                child: Image.asset('assets/images/logo.webp'),
              ),
            ),
            const SizedBox(height: 20),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(title, key: ValueKey(title), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 6),
            Text(_error ? tr('Wrong PIN, try again') : ' ',
                style: TextStyle(color: _error ? const Color(0xFFFFB4B4) : Colors.transparent, fontSize: 13)),
            const SizedBox(height: 18),
            AnimatedBuilder(
              animation: _shake,
              builder: (_, child) => Transform.translate(offset: Offset(math.sin(_shake.value * math.pi * 6) * 14 * (1 - _shake.value), 0), child: child),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 0; i < 4; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    margin: const EdgeInsets.symmetric(horizontal: 9),
                    width: i < _pin.length ? 20 : 16,
                    height: i < _pin.length ? 20 : 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < _pin.length ? K.gold : Colors.transparent,
                      border: Border.all(color: i < _pin.length ? K.gold : Colors.white54, width: 2),
                    ),
                  ),
              ]),
            ),
            const Spacer(),
            Directionality(textDirection: TextDirection.ltr, child: _pad()),
            const SizedBox(height: 24),
          ]),
        ),
      ]),
    );
  }

  Widget _pad() {
    final showBio = !widget.setMode && Store.I.bio;
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      [showBio ? 'bio' : '', '0', '<'],
    ];
    return Column(children: [
      for (final r in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final k in r) _key(k),
          ]),
        ),
    ]);
  }

  Widget _key(String k) {
    if (k.isEmpty) return const SizedBox(width: 92, height: 70);
    Widget child;
    if (k == '<') {
      child = const Icon(Icons.backspace_outlined, color: Colors.white);
    } else if (k == 'bio') {
      child = const Icon(Icons.fingerprint_rounded, color: K.gold, size: 32);
    } else {
      child = Text(k, style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w600));
    }
    return Pressable(
      scale: .9,
      onTap: () => k == 'bio' ? _bio() : _tap(k),
      child: Container(
        width: 76,
        height: 70,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: k == '<' || k == 'bio' ? 0 : .1),
          borderRadius: BorderRadius.circular(24),
        ),
        child: child,
      ),
    );
  }
}
