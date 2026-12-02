// lib/features/auth/screens/role_selection_screen.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/dna_auth_screen.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  Widget _buildBrandLogo(StoryJobPalette palette) {
    final isDark = !palette.isLightAiry;
    final primaryAsset = isDark
        ? 'assets/images/splash/branding.png'
        : 'assets/images/splash/branding_dark.png';
    final fallbackAsset = isDark
        ? 'assets/images/splash/branding_dark.png'
        : 'assets/images/splash/branding.png';

    return SizedBox(
      height: 44,
      child: Image.asset(
        primaryAsset,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Image.asset(
          fallbackAsset,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Text(
            'StoryJob\u2122',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
              letterSpacing: -0.5,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final talentAccent = palette.cyanAccent;
        final teamAccent = palette.primaryViolet;

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          body: Stack(
            children: [
              Positioned(
                top: -80,
                right: -60,
                child: GlowOrb(
                  color: talentAccent,
                  size: 280,
                ),
              ),
              Positioned(
                bottom: -80,
                left: -60,
                child: GlowOrb(
                  color: teamAccent,
                  size: 280,
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: 'Darstellung wechseln',
                            icon: Icon(
                              palette.isLightAiry
                                  ? Icons.dark_mode_outlined
                                  : Icons.light_mode_outlined,
                              color: palette.textSecondary,
                              size: 20,
                            ),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              StoryJobThemeController.instance.cycleMode();
                            },
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 460),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Center(child: _buildBrandLogo(palette)),
                                const SizedBox(height: 20),
                                Text(
                                  'Potenzial sichtbar machen.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: palette.textPrimary,
                                    letterSpacing: -0.5,
                                    height: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Stimme, Werte und Arbeitsweise – damit sichtbar wird, was euch verbindet.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: palette.textSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 26),

                                // 1. StoryJob™ DNA
                                _RoleCard(
                                  palette: palette,
                                  badge: 'StoryJob\u2122 DNA',
                                  title: 'Wer bin ich?',
                                  ctaLabel: 'DNA starten',
                                  subtitle:
                                      'Werte, Stärken und Arbeitsweise in eigenen Worten sichtbar machen.',
                                  assetPath: 'assets/images/Auth/DNA.png',
                                  fallbackIcon: Icons.fingerprint_rounded,
                                  accentColor: talentAccent,
                                  roleKey: 'talent',
                                ),

                                const SizedBox(height: 16),

                                // 2. StoryJob™ Teams
                                _RoleCard(
                                  palette: palette,
                                  badge: 'StoryJob\u2122 Teams',
                                  title: 'Wer sind wir?',
                                  ctaLabel: 'Teams öffnen',
                                  subtitle:
                                      'Wie ihr zusammenarbeitet, was euch trägt und wie euer Alltag wirklich klingt.',
                                  assetPath: 'assets/images/Auth/Team.png',
                                  fallbackIcon: Icons.groups_rounded,
                                  accentColor: teamAccent,
                                  roleKey: 'team',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.palette,
    required this.badge,
    required this.title,
    required this.ctaLabel,
    required this.subtitle,
    required this.assetPath,
    required this.fallbackIcon,
    required this.accentColor,
    required this.roleKey,
  });

  final StoryJobPalette palette;
  final String badge;
  final String title;
  final String ctaLabel;
  final String subtitle;
  final String assetPath;
  final IconData fallbackIcon;
  final Color accentColor;
  final String roleKey;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.mediumImpact();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => DnaAuthScreen(selectedRole: roleKey),
            ),
          );
        },
        borderRadius: BorderRadius.circular(24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated.withValues(alpha: 0.82),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.34),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: palette.borderSubtle,
                            width: 0.7,
                          ),
                        ),
                        child: Hero(
                          tag: roleKey == 'team'
                              ? 'storyjob_role_logo_team'
                              : 'storyjob_role_logo_talent',
                          child: Image.asset(
                            assetPath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              fallbackIcon,
                              color: accentColor,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              badge,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: palette.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              subtitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: palette.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        ctaLabel,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.35),
                            width: 0.8,
                          ),
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: accentColor,
                          size: 17,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}