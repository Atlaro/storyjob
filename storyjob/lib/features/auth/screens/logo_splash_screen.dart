// lib/features/auth/screens/logo_splash_screen.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/intro_prefs_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/role_selection_screen.dart';
import 'package:storyjob/features/auth/screens/story_intro_screen.dart';

class LogoSplashScreen extends StatefulWidget {
  const LogoSplashScreen({super.key});

  @override
  State<LogoSplashScreen> createState() => _LogoSplashScreenState();
}

class _LogoSplashScreenState extends State<LogoSplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _introController;
  late final Animation<double> _opacity;
  late final Animation<double> _introScale;

  late final AnimationController _cinemaController;
  late final Animation<double> _breathScale;
  late final Animation<double> _sweepProgress;

  Timer? _minDisplayTimer;
  bool _minTimeElapsed = false;
  bool _hasResolvedDestination = false;
  bool _isNavigating = false;
  bool _didSetSystemUi = false;
  Widget? _destination;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _opacity = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOutCubic,
    );

    _introScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _introController,
        curve: Curves.easeOutQuart,
      ),
    );

    _cinemaController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _breathScale = Tween<double>(begin: 0.99, end: 1.025).animate(
      CurvedAnimation(
        parent: _cinemaController,
        curve: Curves.easeInOutSine,
      ),
    );

    _sweepProgress = Tween<double>(begin: -1.4, end: 1.4).animate(
      CurvedAnimation(
        parent: _cinemaController,
        curve: const Interval(0.15, 0.85, curve: Curves.easeInOutCubic),
      ),
    );

    _introController.forward().whenComplete(() {
      if (mounted && !_isNavigating) {
        _cinemaController.repeat(reverse: true);
      }
    });

    _minDisplayTimer = Timer(const Duration(milliseconds: 1150), () {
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
      final isDark = Theme.of(context).brightness == Brightness.dark;
      SystemChrome.setSystemUIOverlayStyle(
        SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: StoryJobTheme.backgroundFor(context),
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
        ),
      );
    }
  }

  Future<void> _resolveDestination() async {
    Widget nextScreen = const RoleSelectionScreen();

    try {
      final hasSeenIntro = await IntroPrefsService()
          .hasSeenIntro()
          .timeout(const Duration(seconds: 2), onTimeout: () => false);

      nextScreen =
          hasSeenIntro ? const RoleSelectionScreen() : const StoryIntroScreen();
    } catch (e, stack) {
      debugPrint('LogoSplashScreen intro check fallback: $e\n$stack');
      nextScreen = const StoryIntroScreen();
    }

    if (!mounted) return;
    _destination = nextScreen;
    _hasResolvedDestination = true;
    _tryNavigate();
  }

  void _tryNavigate() {
    if (!mounted || _isNavigating) return;
    if (!_minTimeElapsed || !_hasResolvedDestination || _destination == null) {
      return;
    }

    _isNavigating = true;
    _cinemaController.stop();
    final target = _destination!;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, __, ___) => target,
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      ),
    );
  }

  @override
  void dispose() {
    _isNavigating = true;
    _minDisplayTimer?.cancel();
    _cinemaController.dispose();
    _introController.dispose();
    super.dispose();
  }

  Widget _buildBrandingFallback(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
      decoration: BoxDecoration(
        color: StoryJobTheme.surfaceFor(context, elevated: true)
            .withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color:
              StoryJobTheme.accentSecondaryFor(context).withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        'StoryJob®',
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: StoryJobTheme.textPrimaryFor(context),
          letterSpacing: -0.6,
        ),
      ),
    );
  }

  Widget _buildCinemaLogo(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final assetPath = isDark
        ? 'assets/images/splash/branding_dark.png'
        : 'assets/images/splash/branding.png';
    final fallbackPath = isDark
        ? 'assets/images/splash/branding.png'
        : 'assets/images/splash/branding_dark.png';
    final primaryAccent = StoryJobTheme.accentPrimaryFor(context);
    final secondaryAccent = StoryJobTheme.accentSecondaryFor(context);

    return AnimatedBuilder(
      animation: _cinemaController,
      builder: (context, child) {
        final wave = math.sin(_cinemaController.value * math.pi * 2);
        final glowIntensity = 0.16 + (wave * 0.06);

        return Transform.scale(
          scale: _breathScale.value,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Weicher atmosphärischer Lichthof hinter dem Logo
              Container(
                width: 340,
                height: 150,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: secondaryAccent.withValues(alpha: glowIntensity),
                      blurRadius: 56,
                      spreadRadius: 8,
                    ),
                    BoxShadow(
                      color:
                          primaryAccent.withValues(alpha: glowIntensity * 0.8),
                      blurRadius: 72,
                      spreadRadius: 4,
                    ),
                  ],
                ),
              ),
              // Logo + dezenter Cinema-Lichtlauf
              ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (bounds) {
                  final pos = _sweepProgress.value;
                  return LinearGradient(
                    begin: Alignment(pos - 0.55, -0.2),
                    end: Alignment(pos + 0.55, 0.2),
                    colors: [
                      Colors.transparent,
                      Colors.white.withValues(alpha: isDark ? 0.22 : 0.16),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ).createShader(bounds);
                },
                child: child,
              ),
            ],
          ),
        );
      },
      child: SizedBox(
        width: 310,
        child: Image.asset(
          assetPath,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Image.asset(
            fallbackPath,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _buildBrandingFallback(context),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = StoryJobTheme.backgroundFor(context);
    final primaryAccent = StoryJobTheme.accentPrimaryFor(context);
    final secondaryAccent = StoryJobTheme.accentSecondaryFor(context);

    return Scaffold(
      backgroundColor: bgColor,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Sanft bewegte Hintergrund-Orbs für Tiefe statt flacher Fläche
          AnimatedBuilder(
            animation: _cinemaController,
            builder: (context, _) {
              final shift =
                  math.sin(_cinemaController.value * math.pi * 2) * 18;
              return Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    top: -90 + shift,
                    right: -60 - (shift * 0.5),
                    child: GlowOrb(
                      color: secondaryAccent,
                      size: 320,
                    ),
                  ),
                  Positioned(
                    bottom: -95 - shift,
                    left: -65 + (shift * 0.5),
                    child: GlowOrb(
                      color: primaryAccent,
                      size: 320,
                    ),
                  ),
                ],
              );
            },
          ),
          // Subtile dunkle Vignette am Rand für Kino-Rahmen
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 1.05,
                  colors: [
                    Colors.transparent,
                    bgColor.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Center(
                child: FadeTransition(
                  opacity: _opacity,
                  child: ScaleTransition(
                    scale: _introScale,
                    child: _buildCinemaLogo(context),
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
