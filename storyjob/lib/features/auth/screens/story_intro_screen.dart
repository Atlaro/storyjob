// lib/features/auth/screens/story_intro_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/intro_prefs_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/role_selection_screen.dart';

class _StoryIntroSlide {
  final String assetPath;
  final String badge;
  final String hook;
  final String subline;

  const _StoryIntroSlide({
    required this.assetPath,
    required this.badge,
    required this.hook,
    required this.subline,
  });
}

class StoryIntroScreen extends StatefulWidget {
  const StoryIntroScreen({super.key});

  @override
  State<StoryIntroScreen> createState() => _StoryIntroScreenState();
}

class _StoryIntroScreenState extends State<StoryIntroScreen> {
  final PageController _pageController = PageController();
  final IntroPrefsService _introPrefs = IntroPrefsService();

  int _currentIndex = 0;
  bool _isCompleting = false;

  static const List<_StoryIntroSlide> _slides = [
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_1.jpeg',
      badge: '01 / 03 · DNA · WER BIN ICH?',
      hook: 'Potenzial sichtbar machen.',
      subline:
          'Zeig, wer du bist, was dich antreibt und wie du arbeitest – jenseits starrer Lebenslauf-Listen.',
    ),
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_3.jpeg',
      badge: '02 / 03 · TEAMS · WER SIND WIR?',
      hook: 'Echte Einblicke statt Floskeln',
      subline:
          'Erlebe in eigenen Worten und Stimmen, wie Teams wirklich ticken und zusammenarbeiten.',
    ),
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_5.jpeg',
      badge: '03 / 03 · MATCH · WAS VERBINDET UNS?',
      hook: 'Gemeinsamkeiten, die tragen',
      subline:
          'Finde Menschen und Teams, bei denen Haltung, Tempo und Ziele auf Augenhöhe zusammenpassen.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToSlide(int index) {
    final target = index.clamp(0, _slides.length - 1);
    HapticFeedback.selectionClick();
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeIntro() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    HapticFeedback.mediumImpact();

    await _introPrefs.markIntroAsSeen();
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, __, ___) => const RoleSelectionScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final size = MediaQuery.sizeOf(context);
        final isWide = size.width >= 860;

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: -110,
                right: -70,
                child: GlowOrb(
                  color: palette.cyanAccent.withValues(alpha: 0.45),
                  size: 320,
                ),
              ),
              Positioned(
                bottom: -120,
                left: -80,
                child: GlowOrb(
                  color: palette.primaryViolet.withValues(alpha: 0.45),
                  size: 340,
                ),
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: isWide ? 1120 : 520),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isWide ? 40 : 24,
                        vertical: isWide ? 28 : 18,
                      ),
                      child: Column(
                        children: [
                          _buildTopBar(palette),
                          Expanded(
                            child: PageView.builder(
                              controller: _pageController,
                              itemCount: _slides.length,
                              onPageChanged: (index) {
                                setState(() => _currentIndex = index);
                              },
                              itemBuilder: (context, index) {
                                final slide = _slides[index];
                                return isWide
                                    ? _buildWebSplitSlide(slide, palette)
                                    : _buildMobileSlide(slide, palette);
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildPageIndicators(palette),
                          const SizedBox(height: 22),
                          _buildActionButtons(palette, isWide),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTopBar(StoryJobPalette palette) {
    final isLast = _currentIndex == _slides.length - 1;
    final isDark = !palette.isLightAiry;
    final logoAsset = isDark
        ? 'assets/images/splash/branding.png'
        : 'assets/images/splash/branding_dark.png';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          height: 28,
          child: Image.asset(
            logoAsset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Text(
              'StoryJob\u2122',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ),
        if (!isLast)
          TextButton(
            onPressed: () => _goToSlide(_slides.length - 1),
            style: TextButton.styleFrom(
              foregroundColor: palette.textSecondary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: const Text(
              'Überspringen',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
            ),
          )
        else
          const SizedBox(height: 36),
      ],
    );
  }

  Widget _buildDevicePreview(
    _StoryIntroSlide slide,
    StoryJobPalette palette, {
    required bool isWide,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(isWide ? 24 : 20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.24),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
        border: Border.all(
          color: palette.borderSubtle,
          width: 0.8,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isWide ? 24 : 20),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Image.asset(
            slide.assetPath,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: StoryJobTheme.surfaceFor(context, elevated: true),
              alignment: Alignment.center,
              child: Icon(
                Icons.auto_awesome_rounded,
                size: 44,
                color: palette.cyanAccent,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextColumn(
    _StoryIntroSlide slide,
    StoryJobPalette palette, {
    required CrossAxisAlignment crossAxisAlignment,
    required TextAlign textAlign,
    required double hookFontSize,
    required double subFontSize,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: palette.cyanAccent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: palette.cyanAccent.withValues(alpha: 0.32),
              width: 0.8,
            ),
          ),
          child: Text(
            slide.badge,
            style: TextStyle(
              color: palette.cyanAccent,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          slide.hook,
          textAlign: textAlign,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: hookFontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          slide.subline,
          textAlign: textAlign,
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: subFontSize,
            fontWeight: FontWeight.w400,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileSlide(_StoryIntroSlide slide, StoryJobPalette palette) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            flex: 6,
            child: Center(
              child: _buildDevicePreview(slide, palette, isWide: false),
            ),
          ),
          const SizedBox(height: 28),
          Flexible(
            flex: 4,
            child: _buildTextColumn(
              slide,
              palette,
              crossAxisAlignment: CrossAxisAlignment.center,
              textAlign: TextAlign.center,
              hookFontSize: 26,
              subFontSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebSplitSlide(_StoryIntroSlide slide, StoryJobPalette palette) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        children: [
          Expanded(
            flex: 7,
            child: Center(
              child: _buildDevicePreview(slide, palette, isWide: true),
            ),
          ),
          const SizedBox(width: 44),
          Expanded(
            flex: 5,
            child: _buildTextColumn(
              slide,
              palette,
              crossAxisAlignment: CrossAxisAlignment.start,
              textAlign: TextAlign.start,
              hookFontSize: 36,
              subFontSize: 18,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPageIndicators(StoryJobPalette palette) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(_slides.length, (index) {
        final isActive = index == _currentIndex;
        return GestureDetector(
          onTap: () => _goToSlide(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: isActive ? 24 : 8,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: isActive
                  ? palette.cyanAccent
                  : palette.textSecondary.withValues(alpha: 0.28),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildActionButtons(StoryJobPalette palette, bool isWide) {
    final isLast = _currentIndex == _slides.length - 1;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isWide ? 440 : double.infinity),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _isCompleting
                  ? null
                  : () {
                      if (isLast) {
                        _completeIntro();
                      } else {
                        _goToSlide(_currentIndex + 1);
                      }
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primaryViolet,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
              child: Text(
                isLast ? 'Los geht’s' : 'Weiter',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _isCompleting ? null : _completeIntro,
            style: TextButton.styleFrom(
              foregroundColor: palette.cyanAccent,
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            child: const Text(
              'Ich habe bereits ein Konto',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}