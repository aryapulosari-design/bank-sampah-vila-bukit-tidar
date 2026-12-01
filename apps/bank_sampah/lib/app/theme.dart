import 'package:flutter/material.dart';

const forest = Color(0xFF14532D);
const forestDark = Color(0xFF103E29);
const green = Color(0xFF16A34A);
const leaf = Color(0xFF86EFAC);
const mint = Color(0xFFF0FDF4);
const canvas = Color(0xFFF8FAFC);
const ink = Color(0xFF1F2937);
const muted = Color(0xFF536577);
const line = Color(0xFFE2E8F0);

ThemeData bankTheme() {
  const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  final scheme = ColorScheme.fromSeed(seedColor: forest).copyWith(
    primary: forest,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    surfaceContainer: mint,
    outline: const Color(0xFF859A91),
    outlineVariant: line,
    error: const Color(0xFFB91C1C),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    fontFamily: 'Plus Jakarta Sans',
    visualDensity: VisualDensity.standard,
  );
  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      headlineLarge: const TextStyle(
        fontSize: 35,
        fontWeight: FontWeight.w800,
        height: 1.15,
        letterSpacing: -1.45,
      ),
      headlineMedium: const TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w800,
        height: 1.24,
        letterSpacing: -.7,
      ),
      titleLarge: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -.45,
      ),
      titleMedium: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      bodyMedium: const TextStyle(fontSize: 14, height: 1.55),
      bodySmall: const TextStyle(fontSize: 12, height: 1.5, color: muted),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(44, 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(44, 44),
        side: const BorderSide(color: line),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    ),
    inputDecorationTheme: const InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        borderSide: BorderSide(color: Color(0xFFB4C2CC)),
      ),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFDDF7E5),
      height: 70,
    ),
    dividerTheme: const DividerThemeData(color: line, space: 1),
    appBarTheme: const AppBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
    ),
  );
}
