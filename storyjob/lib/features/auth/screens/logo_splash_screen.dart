// lib/features/auth/screens/logo_splash_screen.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/intro_prefs_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/Teams/screens/team_navigation_screen.dart';
import 'package:storyjob/features/auth/screens/role_selection_screen.dart';
import 'package:storyjob/features/auth/screens/story_intro_screen.dart';
import 'package:storyjob/features/talent/screens/talent_navigation_screen.dart';

class LogoSplashScreen extends StatefulWidget {
  const LogoSplashScreen({super.key});

  @override
  State<LogoSplashScreen> createState() => _LogoSplashScreenState();
}

class _LogoSplashScreenState extends State<LogoSplashScreen>
    with SingleTickerProviderStateMixin {
  final IntroPrefsService _introPrefs = IntroPrefsService();

  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;

  Timer? _minDisplayTimer;
  bool _minTimeElapsed = false;
  bool _hasResolvedDestination = false;
  bool _isNavigating = false;
  bool _didSetSystemUi = false;
  Widget? _destination;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _scale = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    _controller.forward();

    _minDisplayTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      _minTimeElapsed = true;
      _tryNavigate();
    });

    _resolveDestination();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didSetSystemUi) {
      _didSetSystemUi = true;
      SystemChrome.setSystemUIOverlayStyle(
        SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: StoryJobTheme.backgroundFor(context),
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      );
    }
  }

  Future<void> _resolveDestination() async {
    try {
      final seenIntro = await _introPrefs
          .hasSeenIntro()
          .timeout(const Duration(seconds: 3), onTimeout: () => false);
      if (!mounted) return;

      if (!seenIntro) {
        _destination = const StoryIntroScreen();
      } else {
        _destination = await _resolveReturningUserScreen()
            .timeout(const Duration(seconds: 4), onTimeout: () => const RoleSelectionScreen());
      }
    } catch (_) {
      _destination = const RoleSelectionScreen();
    } finally {
      if (mounted) {
        _hasResolvedDestination = true;
        _tryNavigate();
      }
    }
  }

  Future<Widget> _resolveReturningUserScreen() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const RoleSelectionScreen();
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 4));
      final role = doc.data()?['role'] as String?;
      if (role == 'team') {
        return const TeamNavigationScreen();
      }
    } catch (_) {
      // Bei Timeout oder Lesefehlern sicher auf den Standard-Startscreen für Talente fallen
    }

    return const TalentNavigationScreen();
  }

  void _tryNavigate() {
    if (!mounted || _isNavigating) return;
    if (!_minTimeElapsed || !_hasResolvedDestination || _destination == null) {
      return;
    }

    _isNavigating = true;
    final target = _destination!;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _isNavigating = true;
    _minDisplayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildBrandingFallback() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
      decoration: BoxDecoration(
        color: StoryJobTheme.surfaceFor(context, elevated: true)
            .withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: StoryJobTheme.accentSecondaryFor(context)
              .withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_rounded,
            color: StoryJobTheme.accentSecondaryFor(context),
            size: 38,
          ),
          const SizedBox(height: 8),
          Text(
            'StoryJob®',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: StoryJobTheme.textPrimaryFor(context),
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundFor(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -80,
            right: -60,
            child: GlowOrb(
              color: StoryJobTheme.accentSecondaryFor(context),
              size: 280,
            ),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child: GlowOrb(
              color: StoryJobTheme.accentPrimaryFor(context),
              size: 280,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                child: FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Container(
                      decoration: BoxDecoration(
                        boxShadow: [
                          BoxShadow(
                            color: StoryJobTheme.accentSecondaryFor(context)
                                .withValues(alpha: 0.14),
                            blurRadius: 36,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/splash/branding.png',
                        width: 280,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => _buildBrandingFallback(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}