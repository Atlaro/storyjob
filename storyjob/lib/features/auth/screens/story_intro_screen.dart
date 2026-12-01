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
      badge: '01 / 05 • Potenzial',
      hook: 'Dein Potenzial',
      subline: 'Was wirklich in dir steckt.',
    ),
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_2.jpeg',
      badge: '02 / 05 • Perspektive',
      hook: 'Keine Noten',
      subline: 'Zukunft schlägt Vergangenheit.',
    ),
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_3.jpeg',
      badge: '03 / 05 • Voice Story',
      hook: 'Kein Lebenslauf',
      subline: 'Echte Stimme statt Papier.',
    ),
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_4.jpeg',
      badge: '04 / 05 • Augenhöhe',
      hook: 'Keine Zeugnisse',
      subline: 'Passung zählt mehr als Scheine.',
    ),
    _StoryIntroSlide(
      assetPath: 'assets/images/Onboarding/Gemini_Generated_Image_5.jpeg',
      badge: '05 / 05 • Resonanz',
      hook: 'Deine DNA zählt',
      subline: 'Werte und Haltung verbinden.',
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
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _completeIntro({required bool existingAccount}) async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);
    HapticFeedback.mediumImpact();

    await _introPrefs.markIntroAsSeen();
    if (!mounted) return;

    // Hinweis: Falls dein RoleSelectionScreen oder DnaAuthScreen einen Parameter
    // wie `initialLoginMode: existingAccount` unterstützt, kannst du ihn hier
    // direkt übergeben. Standardmäßig führt beides sauber in den Auth-Einstieg.
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => const RoleSelectionScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
              color: palette.cyanAccent.withValues(alpha: 0.55),
              size: 320,
            ),
          ),
          Positioned(
            bottom: -120,
            left: -80,
            child: GlowOrb(
              color: palette.primaryViolet.withValues(alpha: 0.55),
              size: 340,
            ),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 1140 : 540),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 40 : 20,
                    vertical: isWide ? 24 : 14,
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
                      const SizedBox(height: 12),
                      _buildPageIndicators(palette),
                      const SizedBox(height: 18),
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
  }

  Widget _buildTopBar(StoryJobPalette palette) {
    final isLast = _currentIndex == _slides.length - 1;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/branding/app_icon_dark.png',
                width: 28,
                height: 28,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'StoryJob®',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ],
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
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: palette.cyanAccent.withValues(alpha: 0.12),
            blurRadius: 24,
            spreadRadius: 1,
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: 1,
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
                Icons.devices_rounded,
                size: 48,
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
              color: palette.cyanAccent.withValues(alpha: 0.35),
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
        const SizedBox(height: 14),
        Text(
          slide.hook,
          textAlign: textAlign,
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: hookFontSize,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            height: 1.12,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          slide.subline,
          textAlign: textAlign,
          style: TextStyle(
            color: palette.textSecondary,
            fontSize: subFontSize,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileSlide(_StoryIntroSlide slide, StoryJobPalette palette) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            flex: 6,
            child: Center(
              child: _buildDevicePreview(slide, palette, isWide: false),
            ),
          ),
          const SizedBox(height: 24),
          Flexible(
            flex: 4,
            child: _buildTextColumn(
              slide,
              palette,
              crossAxisAlignment: CrossAxisAlignment.center,
              textAlign: TextAlign.center,
              hookFontSize: 28,
              subFontSize: 16,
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
              hookFontSize: 38,
              subFontSize: 19,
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
            height: 48,
            child: ElevatedButton(
              onPressed: _isCompleting
                  ? null
                  : () {
                      if (isLast) {
                        _completeIntro(existingAccount: false);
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
                isLast ? 'Konto erstellen' : 'Weiter',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _isCompleting
                ? null
                : () => _completeIntro(existingAccount: true),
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