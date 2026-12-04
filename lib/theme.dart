import 'package:flutter/material.dart';

/// Kredo design system: emerald + mint + gold on warm cream (light) or deep emerald night (dark).
/// Brand colours are const. Surface colours are getters, so they follow dark mode
/// (never use them inside a `const` expression).
class K {
  static bool dark = false;

  // ── brand (same in both modes) ──
  static const emerald = Color(0xFF0E6B5C);
  static const emeraldDeep = Color(0xFF083F37);
  static const emeraldInk = Color(0xFF052E28);
  static const mint = Color(0xFFBFF0DA);
  static const gold = Color(0xFFF4B740);
  static const goldInk = Color(0xFF8A5A00);
  static const get = Color(0xFF0F9D6B); // they owe you
  static const give = Color(0xFFE5484D); // you owe them
  static const teal = Color(0xFF1F7A8C);

  // ── surfaces (follow dark mode) ──
  static Color get bg => dark ? const Color(0xFF071C19) : const Color(0xFFFCF5EC);
  static Color get card => dark ? const Color(0xFF0F2A26) : Colors.white;
  static Color get card2 => dark ? const Color(0xFF143530) : const Color(0xFFF7F1E7);
  static Color get ink => dark ? const Color(0xFFEAF4F1) : const Color(0xFF15231F);
  static Color get sub => dark ? const Color(0xFFA3B8B2) : const Color(0xFF5E6E69);
  static Color get muted => dark ? const Color(0xFF6F8A83) : const Color(0xFF9AA8A3);
  static Color get line => dark ? const Color(0xFF1E403A) : const Color(0xFFEDE6DB);
  static Color get mintSoft => dark ? const Color(0xFF15433A) : const Color(0xFFE3F7EE);
  static Color get goldSoft => dark ? const Color(0xFF3A3218) : const Color(0xFFFFF1D3);
  static Color get getSoft => dark ? const Color(0xFF123F31) : const Color(0xFFDDF5EA);
  static Color get giveSoft => dark ? const Color(0xFF45201F) : const Color(0xFFFFE6E4);
  static Color get tealSoft => dark ? const Color(0xFF133840) : const Color(0xFFDDF1F5);
  static Color get primary => dark ? const Color(0xFF3FC2A4) : emerald;

  static const heroGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF11806D), emerald, emeraldDeep],
  );
  static const goldGrad = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFCB5C), gold, Color(0xFFE59A1A)],
  );
  static const giveGrad = LinearGradient(colors: [Color(0xFFF2696D), give]);
  static const getGrad = LinearGradient(colors: [Color(0xFF2DBE8A), get]);

  static List<BoxShadow> shadow([double a = .08]) => [
        BoxShadow(color: emeraldInk.withValues(alpha: dark ? a * 2.5 : a), blurRadius: 24, offset: const Offset(0, 10)),
      ];

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: emerald,
        brightness: dark ? Brightness.dark : Brightness.light,
        primary: primary,
        secondary: gold,
        surface: card,
      ),
    );
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: line));
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink, fontFamily: 'Poppins'),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: bg,
        elevation: 0,
        foregroundColor: ink,
        titleTextStyle: TextStyle(fontFamily: 'Poppins', color: ink, fontSize: 19, fontWeight: FontWeight.w700),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: emeraldInk,
        contentTextStyle: const TextStyle(fontFamily: 'Poppins', color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dialogTheme: DialogThemeData(backgroundColor: card, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: bg, surfaceTintColor: bg),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        hintStyle: TextStyle(color: muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: primary, width: 1.6)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? emerald : null),
      ),
    );
  }
}
