// lib/features/auth/screens/role_selection_screen.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/dna_auth_screen.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundFor(context),
      body: Stack(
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
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(24, 14, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Image.asset(
                          'assets/images/splash/Branding.png',
                          width: 280,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Text(
                            'StoryJob®',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: StoryJobTheme.textPrimaryFor(context),
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Potenzial sichtbar machen.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: StoryJobTheme.textPrimaryFor(context),
                          letterSpacing: -0.5,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Entfalte deine Story. Auf Augenhöhe.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: StoryJobTheme.textSecondaryFor(context),
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 24),

                      // 1. StoryJob® DNA — Wer bin ich?
                      _RoleCard(
                        badge: 'StoryJob® DNA',
                        title: 'Wer bin ich?',
                        ctaLabel: 'StoryJob® DNA starten',
                        subtitle:
                            'Mach deine Werte, Stärken, Motivation und dein Entwicklungspotenzial sichtbar – für echte Teilhabe und eigene Entfaltung.',
                        assetPath: 'assets/images/Auth/DNA.png',
                        fallbackIcon: Icons.fingerprint_rounded,
                        accentColor: StoryJobTheme.accentSecondaryFor(context),
                        roleKey: 'talent',
                      ),

                      SizedBox(height: 14),

                      // 2. StoryJob® Teams — Wer sind wir?
                      _RoleCard(
                        badge: 'StoryJob® Teams',
                        title: 'Wer sind wir?',
                        ctaLabel: 'StoryJob® Teams öffnen',
                        subtitle:
                            'Zeigt eure Kultur, Zusammenarbeit, Lernfähigkeit und Zukunftsfähigkeit – durch die Menschen hinter eurem Team.',
                        assetPath: 'assets/images/Auth/Team.png',
                        fallbackIcon: Icons.groups_rounded,
                        accentColor: StoryJobTheme.accentPrimaryFor(context),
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
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.badge,
    required this.title,
    required this.ctaLabel,
    required this.subtitle,
    required this.assetPath,
    required this.fallbackIcon,
    required this.accentColor,
    required this.roleKey,
  });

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
              padding: EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: StoryJobTheme.surfaceFor(context, elevated: true).withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: accentColor.withValues(alpha: 0.32),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.08),
                    blurRadius: 24,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 62,
                        height: 62,
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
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
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              badge,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accentColor,
                                letterSpacing: 0.3,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: StoryJobTheme.textPrimaryFor(context),
                                letterSpacing: -0.3,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              subtitle,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: StoryJobTheme.textSecondaryFor(context),
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14),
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
                        width: 36,
                        height: 36,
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
                          size: 18,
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
