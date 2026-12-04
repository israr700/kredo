import 'package:flutter/material.dart';

/// Kredo design system: emerald + mint + gold on warm cream
class K {
  static const emerald = Color(0xFF0E6B5C);
  static const emeraldDeep = Color(0xFF083F37);
  static const emeraldInk = Color(0xFF052E28);
  static const mint = Color(0xFFBFF0DA);
  static const mintSoft = Color(0xFFE3F7EE);
  static const gold = Color(0xFFF4B740);
  static const goldSoft = Color(0xFFFFF1D3);
  static const cream = Color(0xFFFCF5EC);
  static const card = Colors.white;
  static const ink = Color(0xFF15231F);
  static const sub = Color(0xFF5E6E69);
  static const muted = Color(0xFF9AA8A3);
  static const line = Color(0xFFEDE6DB);

  /// Money you will GET (they owe you) and money you will GIVE (you owe them)
  static const get = Color(0xFF0F9D6B);
  static const getSoft = Color(0xFFDDF5EA);
  static const give = Color(0xFFE5484D);
  static const giveSoft = Color(0xFFFFE6E4);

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

  static List<BoxShadow> shadow([double a = .08]) => [
        BoxShadow(color: emeraldInk.withValues(alpha: a), blurRadius: 24, offset: const Offset(0, 10)),
      ];

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(seedColor: emerald, primary: emerald, secondary: gold, surface: cream),
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      appBarTheme: const AppBarTheme(backgroundColor: cream, surfaceTintColor: cream, elevation: 0, foregroundColor: ink),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: emeraldInk,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: emerald, width: 1.6)),
      ),
    );
  }
}
