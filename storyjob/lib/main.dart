// lib/main.dart
import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/auth/screens/logo_splash_screen.dart';
import 'package:storyjob/firebase_options.dart';

const bool kStoryJobWebWorkspace = bool.fromEnvironment(
  'STORYJOB_WEB_WORKSPACE',
  defaultValue: false,
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StoryJobBootstrapApp());
}

class StoryJobBootstrapApp extends StatefulWidget {
  const StoryJobBootstrapApp({super.key});

  @override
  State<StoryJobBootstrapApp> createState() => _StoryJobBootstrapAppState();
}

class _StoryJobBootstrapAppState extends State<StoryJobBootstrapApp> {
  bool _ready = false;
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 10));

      await StoryJobThemeController.instance
          .loadSavedMode()
          .timeout(const Duration(seconds: 5));
    } catch (e, stack) {
      debugPrint('Startup init error: $e\n$stack');
      _initError = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _ready = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Color(0xFF0A0E1A),
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: Colors.white),
                SizedBox(height: 16),
                Text(
                  'StoryJob wird gestartet …',
                  style: TextStyle(color: Colors.white70, fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return StoryJobRootApp(initError: _initError);
  }
}

class StoryJobRootApp extends StatelessWidget {
  final String? initError;

  const StoryJobRootApp({super.key, this.initError});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final ctrl = StoryJobThemeController.instance;
        final resolvedThemeMode = switch (ctrl.mode) {
          StoryJobVisualMode.darkFocused => ThemeMode.dark,
          StoryJobVisualMode.lightAiryWithDarkAccents => ThemeMode.light,
          StoryJobVisualMode.systemAuto => ThemeMode.system,
        };

        return MaterialApp(
          title: 'StoryJob®',
          debugShowCheckedModeBanner: false,
          themeMode: resolvedThemeMode,
          theme: StoryJobTheme.lightTheme,
          darkTheme: StoryJobTheme.darkTheme,
          home: const LogoSplashScreen(),
        );
      },
    );
  }
}