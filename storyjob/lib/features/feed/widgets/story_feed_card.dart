// lib/features/feed/widgets/story_feed_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';

class StoryFeedCard extends StatefulWidget {
  final String name;
  final String roleContext;
  final String voiceDuration;
  final String? audioUrl;
  final List<String> highlights;
  final Color avatarColor;
  final String? avatarUrl;
  final int playsCount;
  final int likesCount;
  final bool isTeamStory;
  final bool isImpulsed;
  final VoidCallback? onImpulseTap;
  final VoidCallback onResonanceTap;

  const StoryFeedCard({
    super.key,
    required this.name,
    required this.roleContext,
    required this.voiceDuration,
    this.audioUrl,
    required this.highlights,
    required this.avatarColor,
    this.avatarUrl,
    this.playsCount = 0,
    this.likesCount = 0,
    this.isTeamStory = false,
    this.isImpulsed = false,
    this.onImpulseTap,
    required this.onResonanceTap,
  });

  @override
  State<StoryFeedCard> createState() => _StoryFeedCardState();
}

class _StoryFeedCardState extends State<StoryFeedCard> {
  bool _isPlaying = false;

  bool get _hasAudio =>
      widget.audioUrl != null && widget.audioUrl!.trim().isNotEmpty;

  @override
  void dispose() {
    if (_isPlaying) {
      AudioService.stopAudio();
    }
    super.dispose();
  }

  Future<void> _toggleAudio() async {
    HapticFeedback.selectionClick();
    if (_isPlaying) {
      await AudioService.stopAudio();
      if (mounted) setState(() => _isPlaying = false);
      return;
    }

    if (!_hasAudio) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Für ${widget.name} liegt aktuell keine Audio-Spur vor.',
            style: const TextStyle(
              color: StoryJobTheme.textPrimary,
              fontSize: 12.5,
            ),
          ),
          backgroundColor: StoryJobTheme.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: StoryJobTheme.cardBorder, width: 0.8),
          ),
        ),
      );
      return;
    }

    try {
      await AudioService.playAudio(widget.audioUrl!.trim());
      if (mounted) setState(() => _isPlaying = true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Audio konnte gerade nicht gestartet werden.',
            style: TextStyle(
              color: StoryJobTheme.textPrimary,
              fontSize: 12.5,
            ),
          ),
          backgroundColor: StoryJobTheme.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = widget.isTeamStory
        ? StoryJobTheme.primaryViolet
        : StoryJobTheme.cyanAccent;
    final badgeLabel = widget.isTeamStory ? 'TEAM' : 'Talent';

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      borderGradient: StoryJobTheme.dnaCardBorder,
      hasNeonGlow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.avatarColor.withValues(alpha: 0.14),
                  border: Border.all(
                    color: widget.avatarColor.withValues(alpha: 0.45),
                    width: 0.9,
                  ),
                ),
                child: widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          widget.avatarUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _buildFallbackAvatar(),
                        ),
                      )
                    : _buildFallbackAvatar(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.name,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: StoryJobTheme.textPrimary,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            badgeLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: badgeColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.roleContext,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: badgeColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onImpulseTap?.call();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: widget.isImpulsed
                        ? StoryJobTheme.champagneGold.withValues(alpha: 0.15)
                        : StoryJobTheme.cyanAccent.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: widget.isImpulsed
                          ? StoryJobTheme.champagneGold.withValues(alpha: 0.45)
                          : StoryJobTheme.cyanAccent.withValues(alpha: 0.30),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.isImpulsed
                            ? Icons.auto_awesome_rounded
                            : Icons.auto_awesome_outlined,
                        color: widget.isImpulsed
                            ? StoryJobTheme.champagneGold
                            : StoryJobTheme.cyanAccent,
                        size: 13,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        widget.likesCount > 0
                            ? '${widget.likesCount} Impulse'
                            : 'Impuls',
                        style: TextStyle(
                          fontSize: 11,
                          color: widget.isImpulsed
                              ? StoryJobTheme.champagneGold
                              : StoryJobTheme.cyanAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _toggleAudio,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: _isPlaying
                    ? StoryJobTheme.cyanAccent.withValues(alpha: 0.11)
                    : StoryJobTheme.cardSurfaceElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _isPlaying
                      ? StoryJobTheme.cyanAccent.withValues(alpha: 0.45)
                      : StoryJobTheme.cardBorder,
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isPlaying
                          ? StoryJobTheme.cyanAccent
                          : StoryJobTheme.cyanAccent.withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      _isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: _isPlaying
                          ? const Color(0xFF0A0B10)
                          : StoryJobTheme.cyanAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ShaderMask(
                      shaderCallback: (bounds) =>
                          StoryJobTheme.soundWaveGradient.createShader(bounds),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(18, (index) {
                          const heights = [
                            8,
                            14,
                            22,
                            12,
                            26,
                            18,
                            10,
                            24,
                            16,
                            20,
                            12,
                            18,
                            24,
                            14,
                            10,
                            16,
                            12,
                            8
                          ];
                          final double h = _isPlaying
                              ? heights[index % heights.length].toDouble()
                              : (heights[index % heights.length] * 0.65)
                                  .toDouble();
                          return Container(
                            width: 2.5,
                            height: h,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _isPlaying ? 'Läuft...' : widget.voiceDuration,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: _isPlaying
                          ? StoryJobTheme.cyanAccent
                          : StoryJobTheme.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.highlights.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: widget.highlights.map((highlight) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: StoryJobTheme.cardSurfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          StoryJobTheme.primaryViolet.withValues(alpha: 0.28),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    highlight,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: StoryJobTheme.textPrimary,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.selectionClick();
                widget.onResonanceTap();
              },
              icon: const Icon(
                Icons.forum_rounded,
                size: 15,
                color: Colors.white,
              ),
              label: Text(
                widget.isTeamStory
                    ? 'Team-Einblick vertiefen & Dialog starten'
                    : 'Story vertiefen & Dialog starten',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: StoryJobTheme.primaryViolet,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackAvatar() {
    return Center(
      child: Text(
        widget.name.isNotEmpty
            ? widget.name.substring(0, 1).toUpperCase()
            : 'S',
        style: TextStyle(
          color: widget.avatarColor,
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
