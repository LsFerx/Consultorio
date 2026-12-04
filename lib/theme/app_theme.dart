import 'package:flutter/material.dart';

class AppColors {
  static const teal = Color(0xFF347F80);
  static const tealLight = Color(0xFF4A9B9B);
  static const tealSoft = Color(0xFFD7ECEC);
  static const bg = Color(0xFFF7F9F9);
  static const text = Color(0xFF2D3748);
  static const muted = Color(0xFF718096);
  static const line = Color(0xFFCBD5D5);
  static const bar = Color(0xFFE4EDED);
  static const green = Color(0xFF38A169);
  static const orange = Color(0xFFED8936);
  static const red = Color(0xFFE53E3E);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
    ),
    scaffoldBackgroundColor: AppColors.bg,
  );
}

final ButtonStyle filledStyle = FilledButton.styleFrom(
  backgroundColor: AppColors.teal,
  foregroundColor: Colors.white,
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: 20),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  textStyle: const TextStyle(fontWeight: FontWeight.w700),
);

final ButtonStyle outlinedStyle = OutlinedButton.styleFrom(
  foregroundColor: AppColors.teal,
  minimumSize: const Size(0, 44),
  padding: const EdgeInsets.symmetric(horizontal: 20),
  side: const BorderSide(color: AppColors.teal),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  textStyle: const TextStyle(fontWeight: FontWeight.w700),
);

final ButtonStyle outlinedSmallStyle = OutlinedButton.styleFrom(
  foregroundColor: AppColors.teal,
  minimumSize: const Size(0, 36),
  padding: const EdgeInsets.symmetric(horizontal: 14),
  side: const BorderSide(color: AppColors.teal),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
  textStyle: const TextStyle(fontWeight: FontWeight.w700),
);