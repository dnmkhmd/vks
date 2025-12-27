import 'package:flutter/material.dart';

final Color primaryGreen = const Color(0xFF2E8E4A); // основной зелёный
final Color accentYellow = const Color(0xFFF2C94C); // акцентный жёлтый
final Color bgLight = const Color(0xFFF6F8FA);

final ThemeData atumeetTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: primaryGreen,
    primary: primaryGreen,
    secondary: accentYellow,
    background: bgLight,
  ),
  scaffoldBackgroundColor: bgLight,
  textTheme: const TextTheme(
    headlineLarge: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
    titleMedium: TextStyle(fontSize: 16),
    bodyMedium: TextStyle(fontSize: 14),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 6,
    ),
  ),
);
