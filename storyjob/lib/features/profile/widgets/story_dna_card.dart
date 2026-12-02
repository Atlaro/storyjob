// lib/features/profile/widgets/story_dna_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/features/identity/screens/story_dna_circles_screen.dart';

class StoryDnaCard extends StatelessWidget {
  final String userId;
  final String audioDuration;
  final int matchesCount;
  final VoidCallback? onTap;
  final bool isProtected;
  final VoidCallback? onUnlock;
  final bool isteam;
  final bool isPlayingAudio;
  final VoidCallback? onToggleAudio;

  const StoryDnaCard({
    super.key,
    required this.userId,
    required this.audioDuration,
    required this.matchesCount,
    this.onTap,
    this.isProtected = false,
    this.onUnlock,
    this.isteam = false,
    this.isPlayingAudio = false,
    this.onToggleAudio,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isteam
        ? StoryJobTheme.primaryViolet
        : StoryJobTheme.accentSecondaryFor(context);
    final primaryAccent = StoryJobTheme.accentPrimaryFor(context);

    final badgeLabel = isProtected
        ? (isteam ? 'GESCHÜTZTE TEAM-DNA' : 'GESCHÜTZTE STÄRKEN-DNA')
        : (isteam ? 'TEAM-DNA' : 'STÄRKEN-DNA');

    final titleText = isProtected
        ? (isteam ? 'Team-Profil geschützt' : 'Einzelprofil geschützt')
        : (isteam
            ? 'Teamkultur, Werte & Zusammenarbeit'
            : 'Persönliche Werte, Stärken & Wirkung');

    final subtitleText = isProtected
        ? (isteam
            ? 'Eure Team-DNA wirkt im Hintergrund. Freigabe erfolgt erst gezielt.'
            : 'Deine DNA wirkt im Hintergrund. Freigabe erfolgt erst nach deinem Impuls.')
        : (isteam
            ? 'Zeigt, wie euer Team arbeitet, welche Haltung zählt und wer zu euch passt.'
            : 'Zeigt, wie du denkst, anpackst und mit passenden Teams zusammenwirkst.');

    return GlassCard(
      borderRadius: 22,
      borderGradient: StoryJobTheme.dnaCardBorder,
      hasNeonGlow: false,
      padding: const EdgeInsets.all(18),
      onTap: () {
        HapticFeedback.selectionClick();
        if (onTap != null) {
          onTap!();
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const StoryDnaCirclesScreen(),
            ),
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          accent.withValues(alpha: 0.24),
                          primaryAccent.withValues(alpha: 0.14),
                        ],
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: accent.withValues(alpha: 0.38),
                        width: 0.8,
                      ),
                    ),
                    child: Icon(
                      isProtected
                          ? Icons.shield_outlined
                          : Icons.fingerprint_rounded,
                      color: accent,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    badgeLabel,
                    style: TextStyle(
                      color: accent,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: primaryAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: primaryAccent.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: primaryAccent,
                      size: 11,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$matchesCount Resonanzen',
                      style: TextStyle(
                        color: StoryJobTheme.textPrimaryFor(context),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            titleText,
            style: TextStyle(
              color: StoryJobTheme.textPrimaryFor(context),
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitleText,
            style: TextStyle(
              color: StoryJobTheme.textSecondaryFor(context),
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: onToggleAudio != null
                ? () {
                    HapticFeedback.selectionClick();
                    onToggleAudio!();
                  }
                : null,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isPlayingAudio
                    ? accent.withValues(alpha: 0.12)
                    : StoryJobTheme.surfaceFor(context, elevated: true),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: isPlayingAudio
                      ? accent.withValues(alpha: 0.45)
                      : accent.withValues(alpha: 0.25),
                  width: 0.9,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    onToggleAudio != null
                        ? (isPlayingAudio
                            ? Icons.pause_circle_filled_rounded
                            : Icons.play_circle_fill_rounded)
                        : Icons.graphic_eq_rounded,
                    color: accent,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ShaderMask(
                      shaderCallback: (bounds) =>
                          StoryJobTheme.soundWaveGradient.createShader(bounds),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(24, (index) {
                          const heights = [
                            8,
                            14,
                            20,
                            12,
                            22,
                            16,
                            10,
                            24,
                            18,
                            12,
                            16,
                            20,
                            10,
                            14,
                            22,
                            16,
                            12,
                            8,
                            18,
                            14,
                            10,
                            16,
                            8,
                            12,
                          ];
                          return Container(
                            width: 2.5,
                            height: heights[index % heights.length].toDouble(),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    audioDuration,
                    style: TextStyle(
                      color: StoryJobTheme.textSecondaryFor(context),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: accent,
                    size: 13,
                  ),
                ],
              ),
            ),
          ),
          if (isProtected && onUnlock != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 40,
              child: OutlinedButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  onUnlock!();
                },
                icon: const Icon(Icons.lock_open_rounded, size: 15),
                label: const Text('Profil freigeben'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(
                    color: accent.withValues(alpha: 0.45),
                    width: 0.9,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
