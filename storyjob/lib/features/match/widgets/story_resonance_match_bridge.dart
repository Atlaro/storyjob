// lib/features/match/widgets/story_resonance_match_bridge.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';

class StoryResonanceMatchBridge extends StatelessWidget {
  final String userName;
  final String userRoleLabel;
  final String teamName;
  final String teamRoleLabel;
  final String matchScore;
  final Color userColor;
  final Color teamColor;
  final VoidCallback? onBridgeTap;

  const StoryResonanceMatchBridge({
    super.key,
    this.userName = 'Du',
    this.userRoleLabel = 'Einzelprofil • DNA',
    required this.teamName,
    this.teamRoleLabel = 'Team & Kultur',
    this.matchScore = 'Hohe Werte-Passung',
    this.userColor = StoryJobTheme.cyanAccent,
    this.teamColor = StoryJobTheme.primaryViolet,
    this.onBridgeTap,
  });

  @override
  Widget build(BuildContext context) {
    final trimmedScore = matchScore.trim();
    final String displayScore = trimmedScore.isEmpty
        ? 'Resonanz'
        : (trimmedScore.contains('%') ||
                trimmedScore.toLowerCase().contains('passung') ||
                trimmedScore.toLowerCase().contains('wellenlänge'))
            ? trimmedScore
            : '$trimmedScore Wellenlänge';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: StoryJobTheme.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: StoryJobTheme.cardBorder,
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          // 1. LINKER POL (EINZELPERSON / TALENT)
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: userColor.withValues(alpha: 0.14),
                    border: Border.all(
                      color: userColor.withValues(alpha: 0.55),
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      userName.isNotEmpty
                          ? userName.substring(0, 1).toUpperCase()
                          : 'D',
                      style: TextStyle(
                        color: userColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          color: StoryJobTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        userRoleLabel,
                        style: const TextStyle(
                          color: StoryJobTheme.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. MITTLERE VERBINDUNGS-BRÜCKE
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onBridgeTap == null
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    onBridgeTap!();
                  },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: StoryJobTheme.backgroundBase,
                      border: Border.all(
                        color: StoryJobTheme.cyanAccent.withValues(alpha: 0.40),
                        width: 0.9,
                      ),
                    ),
                    child: Image.asset(
                      'assets/branding/app_icon_dark.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.graphic_eq_rounded,
                        color: StoryJobTheme.cyanAccent,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color:
                          StoryJobTheme.primaryViolet.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color:
                            StoryJobTheme.primaryViolet.withValues(alpha: 0.35),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      displayScore,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: StoryJobTheme.cyanAccent,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. RECHTER POL (GRUPPE / UNTERNEHMEN / TEAM)
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        teamName,
                        style: const TextStyle(
                          color: StoryJobTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                      Text(
                        teamRoleLabel,
                        style: const TextStyle(
                          color: StoryJobTheme.textSecondary,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: teamColor.withValues(alpha: 0.14),
                    border: Border.all(
                      color: teamColor.withValues(alpha: 0.55),
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child:
                        Icon(Icons.groups_rounded, color: teamColor, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
