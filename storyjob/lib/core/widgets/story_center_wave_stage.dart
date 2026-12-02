// lib/core/widgets/story_center_wave_stage.dart
import 'package:flutter/material.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/story_waveform_widget.dart';

class StoryCenterWaveStage extends StatelessWidget {
  final bool isTeam;
  final bool isRecording;
  final String? promptText;
  final String? statusLabel;

  const StoryCenterWaveStage({
    super.key,
    required this.isTeam,
    required this.isRecording,
    this.promptText,
    this.statusLabel,
  });

  @override
  Widget build(BuildContext context) {
    final accent =
        isTeam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;

    final waveGradient = LinearGradient(
      colors: isTeam
          ? const [
              StoryJobTheme.primaryViolet,
              StoryJobTheme.pinkMagenta,
              StoryJobTheme.cyanAccent,
            ]
          : const [
              StoryJobTheme.cyanAccent,
              StoryJobTheme.primaryViolet,
              StoryJobTheme.pinkMagenta,
            ],
    );

    return GlassCard(
      borderRadius: 24,
      borderGradient: StoryJobTheme.dnaCardBorder,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            statusLabel ??
                (isRecording
                    ? 'AUFNAHME LÄUFT'
                    : (isTeam ? 'TEAM-IMPULS BEREIT' : 'DEIN IMPULS')),
            style: TextStyle(
              color: accent,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          if (promptText != null && promptText!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              promptText!.trim(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: StoryJobTheme.textPrimary,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                height: 1.38,
              ),
            ),
          ],
          const SizedBox(height: 22),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: StoryWaveformWidget(
                isRecording: isRecording,
                isPlaying: false,
                progress: isRecording ? 1.0 : 0.35,
                barCount: 22,
                maxHeight: 54,
                activeColor: accent,
                inactiveColor: accent.withValues(alpha: 0.38),
                gradient: isRecording ? waveGradient : null,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isRecording
                ? 'Sprich frei – die Welle bewegt sich live mit deiner Aufnahme.'
                : 'Platzhalter für deine Aufnahme – starte, wenn du bereit bist.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: StoryJobTheme.textSecondary,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}
