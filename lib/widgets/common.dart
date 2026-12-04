import 'dart:io';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'motion.dart';

/// Round initial avatar with a colour picked from the name
class Avatar extends StatelessWidget {
  final String name;
  final double size;
  const Avatar(this.name, {super.key, this.size = 46});

  static const _palette = [
    Color(0xFF0E6B5C),
    Color(0xFF1F7A8C),
    Color(0xFFB7791F),
    Color(0xFFC2410C),
    Color(0xFF15803D),
    Color(0xFF0369A1),
    Color(0xFFBE123C),
    Color(0xFF4D7C0F),
  ];

  @override
  Widget build(BuildContext context) {
    final t = name.trim();
    final c = _palette[t.isEmpty ? 0 : t.codeUnitAt(0) % _palette.length];
    final parts = t.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final ini = parts.isEmpty ? '?' : (parts.length == 1 ? parts.first[0] : '${parts.first[0]}${parts[1][0]}').toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.withValues(alpha: K.dark ? .3 : .13),
        borderRadius: BorderRadius.circular(size * .32),
      ),
      child: Text(ini, style: TextStyle(color: K.dark ? Colors.white : c, fontWeight: FontWeight.w700, fontSize: size * .36)),
    );
  }
}

/// White rounded card
class CardBox extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final double radius;
  const CardBox({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.margin = EdgeInsets.zero, this.radius = 22});
  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: K.card,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: K.line),
          boxShadow: K.shadow(.04),
        ),
        child: child,
      );
}

/// Big gradient button
class BigButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Gradient gradient;
  final Color fg;
  final double height;
  const BigButton(this.label,
      {super.key, this.icon, this.onTap, this.gradient = K.heroGrad, this.fg = Colors.white, this.height = 56});
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: onTap == null ? .5 : 1,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [BoxShadow(color: gradient.colors.last.withValues(alpha: .3), blurRadius: 18, offset: const Offset(0, 8))],
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, color: fg, size: 21), const SizedBox(width: 8)],
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 15.5)),
              ),
            ]),
          ),
        ),
      );
}

/// Small pill label
class Tag extends StatelessWidget {
  final String text;
  final Color fg;
  final Color bg;
  final IconData? icon;
  const Tag(this.text, {super.key, required this.fg, required this.bg, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 3)],
          Text(text, style: TextStyle(color: fg, fontSize: 10.5, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Illustration + title + text, for empty lists
class EmptyState extends StatelessWidget {
  final String image;
  final String title;
  final String text;
  final Widget? action;
  const EmptyState({super.key, required this.image, required this.title, required this.text, this.action});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(36, 10, 36, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Floaty(child: Image.asset(image, height: 170)),
          const SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: K.ink)),
          const SizedBox(height: 6),
          Text(text, textAlign: TextAlign.center, style: TextStyle(color: K.sub, height: 1.5)),
          if (action != null) ...[const SizedBox(height: 18), action!],
        ]),
      );
}

/// Section title
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Row(children: [
          Expanded(child: Text(text, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: K.ink))),
          if (trailing != null) trailing!,
        ]),
      );
}

/// Bottom-sheet handle + title
Widget sheetHeader(String title) => Column(children: [
      const SizedBox(height: 10),
      Container(width: 42, height: 5, decoration: BoxDecoration(color: K.line, borderRadius: BorderRadius.circular(4))),
      Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 8),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(title, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: K.ink)),
        ),
      ),
    ]);

/// Full-screen zoomable photo
void showPhoto(BuildContext context, String path) {
  Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    barrierColor: Colors.black87,
    pageBuilder: (c, a, __) => FadeTransition(
      opacity: a,
      child: GestureDetector(
        onTap: () => Navigator.pop(c),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Stack(children: [
              Center(child: InteractiveViewer(maxScale: 5, child: Image.file(File(path)))),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(onPressed: () => Navigator.pop(c), icon: const Icon(Icons.close_rounded, color: Colors.white)),
              ),
            ]),
          ),
        ),
      ),
    ),
  ));
}

void snack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<bool> confirm(BuildContext context, String title, String text, {String ok = 'Delete', bool danger = true}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: K.ink)),
      content: Text(text, style: TextStyle(color: K.sub)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
        TextButton(
          onPressed: () => Navigator.pop(d, true),
          child: Text(ok, style: TextStyle(color: danger ? K.give : K.primary, fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
  return r == true;
}
