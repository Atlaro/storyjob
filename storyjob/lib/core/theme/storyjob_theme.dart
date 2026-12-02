// lib/core/theme/storyjob_theme.dart
import 'package:flutter/material.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';

class StoryJobTheme {
  static const Color backgroundBase = Color(0xFF0A0B10);
  static const Color backgroundElevated = Color(0xFF13151F);
  static const Color cardSurface = Color(0xFF181B28);
  static const Color cardSurfaceElevated = Color(0xFF222631);
  static const Color cardSurfaceHighlight = Color(0xFF222638);
  static const Color cardSurfaceLight = Color(0xFF2B303E);
  static const Color cardBorder = Color(0x1AFFFFFF);
  static const Color dividerColor = Color(0x1FFFFFFF);

  static const Color lightBackgroundBase = Color(0xFFF6F2EB);
  static const Color lightBackgroundElevated = Color(0xFFFFFDF9);
  static const Color lightCardSurface = Color(0xFFFFFDF9);
  static const Color lightCardSurfaceElevated = Color(0xFFECE7DC);
  static const Color lightCardBorder = Color(0x2418202E);
  static const Color lightDividerColor = Color(0x1C18202E);

  static const Color primaryViolet = Color(0xFF9B51E0);
  static const Color cyanAccent = Color(0xFF00F0FF);
  static const Color pinkMagenta = Color(0xFFFF2E93);
  static const Color neonPink = Color(0xFFFF2E93);
  static const Color amberEnergy = Color(0xFFFF9F43);
  static const Color mintSuccess = Color(0xFF00F5A0);

  static const Color lightPrimaryViolet = Color(0xFF6D28D9);
  static const Color lightTealAccent = Color(0xFF0F766E);

  static const Color champagneGold = Color(0xFFE2C974);
  static const Color emeraldGreen = Color(0xFF00F5A0);
  static const Color champagneAccent = Color(0xFFE7C9A9);
  static const Color goldAccent = Color(0xFFD4A574);
  static const Color warmGold = Color(0xFFFFD700);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFFA5ABC0);
  static const Color textMuted = Color(0xFF6B728D);

  static const Color lightTextPrimary = Color(0xFF18202E);
  static const Color lightTextSecondary = Color(0xFF4F5B6E);
  static const Color lightTextMuted = Color(0xFF6F7B8E);

  static Color surfaceFor(BuildContext context, {bool elevated = false}) {
    final isLight =
        StoryJobThemeController.instance.resolveIsLightAiry(context);
    if (isLight) {
      return elevated ? lightCardSurfaceElevated : lightCardSurface;
    }
    return elevated ? cardSurfaceElevated : cardSurface;
  }

  static Color backgroundFor(BuildContext context, {bool elevated = false}) {
    final isLight =
        StoryJobThemeController.instance.resolveIsLightAiry(context);
    if (isLight) {
      return elevated ? lightBackgroundElevated : lightBackgroundBase;
    }
    return elevated ? backgroundElevated : backgroundBase;
  }

  static Color textPrimaryFor(BuildContext context) =>
      StoryJobThemeController.instance.resolveIsLightAiry(context)
          ? lightTextPrimary
          : textPrimary;

  static Color textSecondaryFor(BuildContext context) =>
      StoryJobThemeController.instance.resolveIsLightAiry(context)
          ? lightTextSecondary
          : textSecondary;

  static Color textMutedFor(BuildContext context) =>
      StoryJobThemeController.instance.resolveIsLightAiry(context)
          ? lightTextMuted
          : textMuted;

  static Color borderFor(BuildContext context) =>
      StoryJobThemeController.instance.resolveIsLightAiry(context)
          ? lightCardBorder
          : cardBorder;

  static Color accentSecondaryFor(BuildContext context) =>
      StoryJobThemeController.instance.resolveIsLightAiry(context)
          ? lightTealAccent
          : cyanAccent;

  static Color accentPrimaryFor(BuildContext context) =>
      StoryJobThemeController.instance.resolveIsLightAiry(context)
          ? lightPrimaryViolet
          : primaryViolet;

  static Color get subtleBorder => Colors.white.withValues(alpha: 0.08);
  static Color get subtleHighlight => Colors.white.withValues(alpha: 0.04);

  static const LinearGradient heroBannerGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF6D28D9),
      Color(0xFF8B5CF6),
      Color(0xFF0891B2),
      Color(0xFF22D3EE),
    ],
  );

  static const LinearGradient soundWaveGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
      Color(0xFF22D3EE),
    ],
  );

  static const LinearGradient dnaCardBorder = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x529B51E0),
      Color(0x2600F0FF),
      Color(0x38FF2E93),
    ],
  );

  static const LinearGradient brandGradient = LinearGradient(
    colors: [cyanAccent, primaryViolet, champagneGold],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient voiceGradient = LinearGradient(
    colors: [primaryViolet, cyanAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGlowGradient = LinearGradient(
    colors: [
      Color(0x149B51E0),
      Color(0x0800F0FF),
    ],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static List<BoxShadow> neonGlow(Color color, {double intensity = 0.2}) {
    return [
      BoxShadow(
        color: color.withValues(alpha: intensity * 0.35),
        blurRadius: 12,
        spreadRadius: 0,
      ),
    ];
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackgroundBase,
      primaryColor: lightPrimaryViolet,
      canvasColor: lightBackgroundElevated,
      colorScheme: const ColorScheme.light(
        primary: lightPrimaryViolet,
        secondary: lightTealAccent,
        tertiary: pinkMagenta,
        surface: lightCardSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: lightTextPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: lightTextPrimary),
        titleTextStyle: TextStyle(
          color: lightTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: const CardThemeData(
        color: lightCardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          side: BorderSide(color: lightCardBorder, width: 0.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: lightTealAccent,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: lightTextPrimary,
          side: const BorderSide(color: lightCardBorder, width: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightCardSurfaceElevated,
        hintStyle: const TextStyle(color: lightTextMuted, fontSize: 13),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: lightCardBorder, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: lightCardBorder, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: lightTealAccent, width: 0.8),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: lightCardSurface,
        modalBackgroundColor: lightCardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: lightDividerColor,
        thickness: 0.8,
        space: 1,
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundBase,
      primaryColor: primaryViolet,
      canvasColor: backgroundElevated,
      colorScheme: const ColorScheme.dark(
        primary: primaryViolet,
        secondary: cyanAccent,
        tertiary: pinkMagenta,
        surface: cardSurface,
        onPrimary: Colors.white,
        onSecondary: Colors.black,
        onSurface: textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: textPrimary),
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: const CardThemeData(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          side: BorderSide(color: cardBorder, width: 0.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: primaryViolet.withValues(alpha: 0.20),
          foregroundColor: textPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: primaryViolet.withValues(alpha: 0.35),
              width: 0.8,
            ),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: cardBorder, width: 0.8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardSurfaceElevated,
        hintStyle: const TextStyle(color: textMuted, fontSize: 13),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: cardBorder, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: cyanAccent.withValues(alpha: 0.45),
            width: 0.9,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: cardSurface,
        modalBackgroundColor: cardSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: dividerColor,
        thickness: 0.8,
        space: 1,
      ),
    );
  }
}
