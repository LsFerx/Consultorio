import 'package:flutter/material.dart';

class AppColors {
  static const coral = Color(0xFFEF7768);
  static const brown = Color(0xFFAB6039);
  static const cream = Color(0xFFF4E9D5);
  static const teal = brown;
  static const tealLight = coral;
  static const tealSoft = Color(0xFFF8D8D0);
  static const bg = cream;
  static const text = Color(0xFF513C32);
  static const muted = Color(0xFF8A6856);
  static const line = Color(0xFFD9BDA8);
  static const bar = Color(0xFFF7D5C8);
  static const green = Color(0xFF6F8A58);
  static const orange = coral;
  static const red = Color(0xFFB44D3E);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.teal,
      primary: AppColors.teal,
    ),
    scaffoldBackgroundColor: AppColors.bg,
    fontFamily: 'Brownist',
    fontFamilyFallback: const ['Comic Sans MS', 'Trebuchet MS', 'sans-serif'],
    textTheme: const TextTheme(
      bodyLarge: TextStyle(color: AppColors.text),
      bodyMedium: TextStyle(color: AppColors.text),
      titleLarge: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
      labelLarge: TextStyle(fontWeight: FontWeight.w700),
    ),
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