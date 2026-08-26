import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const kBackground = Color(0xFFFFF8F5);
const kPrimary = Color(0xFF605E5A);
const kOnSurface = Color(0xFF1F1B18);
const kOnSurfaceVariant = Color(0xFF484740);
const kOutline = Color(0xFF79776F);
const kOutlineVariant = Color(0xFFC9C6BD);
const kSecondaryContainer = Color(0xFFF1DEDE);
const kOnSecondaryContainer = Color(0xFF6F6161);
const kSurfaceLowest = Color(0xFFFFFFFF);
const kError = Color(0xFFBA1A1A);

ThemeData sanctuaryTheme() {
  final epilogue = GoogleFonts.epilogueTextTheme();
  final vietnam = GoogleFonts.beVietnamProTextTheme();
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: kBackground,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kPrimary,
      surface: kBackground,
    ),
    textTheme: vietnam.copyWith(
      displayLarge: epilogue.displayLarge?.copyWith(
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.72,
        color: kPrimary,
      ),
      headlineSmall: epilogue.headlineSmall?.copyWith(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w500,
        color: kPrimary,
      ),
      bodyLarge: vietnam.bodyLarge?.copyWith(
        fontSize: 18,
        height: 28 / 18,
        color: kOnSurfaceVariant,
      ),
      labelMedium: vietnam.labelMedium?.copyWith(
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0.7,
        fontWeight: FontWeight.w500,
        color: kPrimary,
      ),
    ),
  );
}
