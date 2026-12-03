import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF0B1F3A);
  static const navy2 = Color(0xFF12356B);
  static const ink = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const bg = Color(0xFFF1F4F9);
  static const line = Color(0xFFE2E8F0);
  static const tile = Color(0xFFF1F5F9);
  static const amber = Color(0xFFF59E0B);
  static const green = Color(0xFF047857);
  static const blue = Color(0xFF0369A1);
  static const red = Color(0xFFB91C1C);
  static const cyan = Color(0xFF22D3EE);
}

const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.navy, AppColors.navy2],
);

TextStyle ts(double size, FontWeight w, Color c,
    {double? height, double? letterSpacing}) =>
    TextStyle(
        fontSize: size,
        fontWeight: w,
        color: c,
        height: height,
        letterSpacing: letterSpacing);

InputDecoration deco(String label, {IconData? icon, String? hint}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: AppColors.line),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    prefixIcon: icon == null ? null : Icon(icon, color: AppColors.muted),
    filled: true,
    fillColor: Colors.white,
    border: border,
    enabledBorder: border,
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.navy, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
  );
}

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.navy),
  scaffoldBackgroundColor: AppColors.bg,
  appBarTheme: const AppBarTheme(
    backgroundColor: AppColors.navy,
    foregroundColor: Colors.white,
    centerTitle: false,
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: SegmentedButton.styleFrom(
      selectedBackgroundColor: AppColors.navy,
      selectedForegroundColor: Colors.white,
      foregroundColor: AppColors.navy,
      backgroundColor: Colors.white,
      side: const BorderSide(color: AppColors.line),
    ),
  ),
);