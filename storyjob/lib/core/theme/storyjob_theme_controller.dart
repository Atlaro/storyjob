import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum StoryJobVisualMode {
  darkFocused,
  lightAiryWithDarkAccents,
  systemAuto,
}

class StoryJobThemeController extends ChangeNotifier {
  StoryJobThemeController._();

  static final StoryJobThemeController instance = StoryJobThemeController._();
  static const String _prefKey = 'storyjob_visual_mode_v1';

  // Dunkel ist klarer Standard; Hell und System sind gleichwertig wählbar.
  StoryJobVisualMode _mode = StoryJobVisualMode.darkFocused;

  StoryJobVisualMode get mode => _mode;

  bool get isSystemAuto => _mode == StoryJobVisualMode.systemAuto;

  bool get isDarkFocused => _mode == StoryJobVisualMode.darkFocused;

  bool get isLightAiry => _mode == StoryJobVisualMode.lightAiryWithDarkAccents;

  Future<void> loadSavedMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw == null) return;
      switch (raw) {
        case 'light':
          _mode = StoryJobVisualMode.lightAiryWithDarkAccents;
          break;
        case 'system':
          _mode = StoryJobVisualMode.systemAuto;
          break;
        case 'dark':
        default:
          _mode = StoryJobVisualMode.darkFocused;
          break;
      }
      notifyListeners();
    } catch (_) {}
  }

  bool resolveIsLightAiry(BuildContext context) {
    switch (_mode) {
      case StoryJobVisualMode.lightAiryWithDarkAccents:
        return true;
      case StoryJobVisualMode.darkFocused:
        return false;
      case StoryJobVisualMode.systemAuto:
        return MediaQuery.platformBrightnessOf(context) == Brightness.light;
    }
  }

  ThemeMode resolveThemeMode(BuildContext context) {
    switch (_mode) {
      case StoryJobVisualMode.lightAiryWithDarkAccents:
        return ThemeMode.light;
      case StoryJobVisualMode.darkFocused:
        return ThemeMode.dark;
      case StoryJobVisualMode.systemAuto:
        return MediaQuery.platformBrightnessOf(context) == Brightness.light
            ? ThemeMode.light
            : ThemeMode.dark;
    }
  }

  void setMode(StoryJobVisualMode newMode) {
    if (_mode == newMode) return;
    _mode = newMode;
    notifyListeners();
    unawaited(_persistMode(newMode));
  }

  Future<void> _persistMode(StoryJobVisualMode targetMode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = switch (targetMode) {
        StoryJobVisualMode.lightAiryWithDarkAccents => 'light',
        StoryJobVisualMode.systemAuto => 'system',
        StoryJobVisualMode.darkFocused => 'dark',
      };
      await prefs.setString(_prefKey, value);
    } catch (_) {}
  }

  void cycleMode() {
    switch (_mode) {
      case StoryJobVisualMode.darkFocused:
        setMode(StoryJobVisualMode.lightAiryWithDarkAccents);
        break;
      case StoryJobVisualMode.lightAiryWithDarkAccents:
        setMode(StoryJobVisualMode.systemAuto);
        break;
      case StoryJobVisualMode.systemAuto:
        setMode(StoryJobVisualMode.darkFocused);
        break;
    }
  }
}

class StoryJobPalette {
  final StoryJobVisualMode mode;
  final bool isLightAiry;

  const StoryJobPalette._({
    required this.mode,
    required this.isLightAiry,
  });

  factory StoryJobPalette.resolve(BuildContext context) {
    final ctrl = StoryJobThemeController.instance;
    return StoryJobPalette._(
      mode: ctrl.mode,
      isLightAiry: ctrl.resolveIsLightAiry(context),
    );
  }

  Color get workspaceBackground =>
      isLightAiry ? const Color(0xFFF6F2EB) : const Color(0xFF0A0B10);

  Color get workspaceSidebar =>
      isLightAiry ? const Color(0xFFF1EDE4) : const Color(0xFF0E1322);

  Color get surfaceStandard =>
      isLightAiry ? const Color(0xFFFFFDF9) : const Color(0xFF181B28);

  Color get surfaceElevated =>
      isLightAiry ? const Color(0xFFECE7DC) : const Color(0xFF222631);

  Color get borderSubtle =>
      isLightAiry ? const Color(0x2418202E) : const Color(0x1AFFFFFF);

  Color get primaryText =>
      isLightAiry ? const Color(0xFF18202E) : const Color(0xFFFFFFFF);

  Color get secondaryText =>
      isLightAiry ? const Color(0xFF4F5B6E) : const Color(0xFFA5ABC0);

  Color get mutedText =>
      isLightAiry ? const Color(0xFF6F7B8E) : const Color(0xFF6B728D);

  Color get accentPrimary =>
      isLightAiry ? const Color(0xFF6D28D9) : const Color(0xFF9B51E0);

  Color get accentSecondary =>
      isLightAiry ? const Color(0xFF0F766E) : const Color(0xFF00F0FF);

  Color get accentCardBackground => const Color(0xFF12182C);
  Color get accentCardElevated => const Color(0xFF19223E);
  Color get accentCardTextPrimary => const Color(0xFFF8FAFC);
  Color get accentCardTextSecondary => const Color(0xFFCBD5E1);
  Color get backgroundBase => workspaceBackground;
  Color get cardBorder => borderSubtle;
  Color get cyanAccent =>
      isLightAiry ? const Color(0xFF0F766E) : const Color(0xFF00F0FF);
  Color get primaryViolet =>
      isLightAiry ? const Color(0xFF6D28D9) : const Color(0xFF9B51E0);
  Color get mintSuccess => const Color(0xFF00F5A0);
  Color get amberEnergy => const Color(0xFFFF9F43);
  Color get pinkMagenta => const Color(0xFFFF2E93);
  Color get cardSurface => surfaceStandard;
  Color get cardSurfaceElevated => surfaceElevated;
  Color get textPrimary => primaryText;
  Color get textSecondary => secondaryText;
  Color get textMuted => mutedText;
}
