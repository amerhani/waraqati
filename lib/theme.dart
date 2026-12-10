import 'package:flutter/material.dart';

const kInk = Color(0xFF14282B);
const kMuted = Color(0xFF51646A);
const kBg = Color(0xFFF3F6F5);
const kLine = Color(0xFFDCE5E3);
const kTeal = Color(0xFF0B6E5F);
const kTealBg = Color(0xFFE1F2EE);
const kField = Color(0xFF7A918D);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kTeal).copyWith(
    primary: kTeal,
    onPrimary: Colors.white,
  );
  OutlineInputBorder border(Color c, double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: w),
      );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Cairo',
    colorScheme: scheme,
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBg,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontFamily: 'Cairo',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: kInk,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: border(kField, 1.5),
      enabledBorder: border(kField, 1.5),
      focusedBorder: border(kTeal, 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: kTealBg,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Cairo',
          fontSize: 12,
          fontWeight:
              states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? kTeal : kMuted,
        ),
      ),
    ),
    dividerColor: kLine,
  );
}
