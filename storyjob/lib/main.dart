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
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        debugPrint('FlutterError: ${details.exceptionAsString()}');
      };
      runApp(const StoryJobBootstrapApp());
    },
    (Object error, StackTrace stack) {
      debugPrint('Uncaught zone error: $error\n$stack');
    },
  );
}

class StoryJobBootstrapApp extends StatefulWidget {
  const StoryJobBootstrapApp({super.key});

  @override
  State<StoryJobBootstrapApp> createState() => _StoryJobBootstrapAppState();
}

class _StoryJobBootstrapAppState extends State<StoryJobBootstrapApp> {
  bool _ready = false;
  String _step = 'Starte Flutter-Engine …';
  String? _initError;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    try {
      if (mounted) {
        setState(() {
          _step = '1/2 Initialisiere Firebase …';
        });
      }
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      ).timeout(const Duration(seconds: 10));

      if (mounted) {
        setState(() {
          _step = '2/2 Lade Theme-Einstellungen …';
        });
      }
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
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF0A0E1A),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 16),
                    Text(
                      _step,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 15),
                    ),
                    if (_initError != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _initError!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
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