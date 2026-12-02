// lib/core/widgets/story_media_showcase_section.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/features/feed/models/story_model.dart';

class StoryMediaShowcaseSection extends StatelessWidget {
  final bool isteam;
  final List<StoryModel> stories;
  final String? playingStoryId;
  final ValueChanged<StoryModel> onPlayStory;
  final ValueChanged<StoryModel> onOpenStory;
  final VoidCallback? onSeeAll;

  const StoryMediaShowcaseSection({
    super.key,
    required this.isteam,
    required this.stories,
    required this.playingStoryId,
    required this.onPlayStory,
    required this.onOpenStory,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    if (stories.isEmpty) return const SizedBox.shrink();

    final accent =
        isteam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;
    final primaryStory = stories.first;
    final previewStories = stories.skip(1).take(2).toList();
    final isPrimaryPlaying = playingStoryId == primaryStory.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isteam
                  ? 'Unternehmens-Vita & Voice-Intro'
                  : 'Stimmen & Kultur-Vorschau',
              style: const TextStyle(
                color: StoryJobTheme.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
              ),
            ),
            if (onSeeAll != null)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSeeAll!();
                },
                child: Text(
                  'Alle ansehen',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        GlassCard(
          borderRadius: 22,
          borderGradient: StoryJobTheme.dnaCardBorder,
          hasNeonGlow: false,
          padding: const EdgeInsets.all(16),
          onTap: () => onOpenStory(primaryStory),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: accent.withValues(alpha: 0.18),
                    backgroundImage: primaryStory.userAvatarUrl.isNotEmpty
                        ? NetworkImage(primaryStory.userAvatarUrl)
                        : null,
                    child: primaryStory.userAvatarUrl.isEmpty
                        ? Text(
                            primaryStory.userName.isNotEmpty
                                ? primaryStory.userName
                                    .substring(0, 1)
                                    .toUpperCase()
                                : 'S',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          primaryStory.organizationName != null &&
                                  primaryStory.organizationName!
                                      .trim()
                                      .isNotEmpty
                              ? '${primaryStory.organizationName} • ${primaryStory.userName}'
                              : primaryStory.userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: StoryJobTheme.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          primaryStory.category.isNotEmpty
                              ? primaryStory.category
                              : 'Audio-Impuls',
                          style: const TextStyle(
                            color: StoryJobTheme.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      primaryStory.formattedDuration,
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: StoryJobTheme.cardSurfaceElevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isPrimaryPlaying
                        ? accent.withValues(alpha: 0.50)
                        : StoryJobTheme.cardBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => onPlayStory(primaryStory),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              StoryJobTheme.cyanAccent.withValues(alpha: 0.25),
                              StoryJobTheme.primaryViolet
                                  .withValues(alpha: 0.25),
                            ],
                          ),
                        ),
                        child: Icon(
                          isPrimaryPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ShaderMask(
                        shaderCallback: (bounds) => StoryJobTheme
                            .soundWaveGradient
                            .createShader(bounds),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(26, (i) {
                            const heights = [
                              6,
                              12,
                              18,
                              10,
                              24,
                              16,
                              28,
                              20,
                              12,
                              26,
                              18,
                              10,
                              22,
                              14,
                              26,
                              18,
                              10,
                              16,
                              22,
                              12,
                              18,
                              10,
                              14,
                              8,
                              16,
                              10,
                            ];
                            final factor = isPrimaryPlaying ? 1.0 : 0.65;
                            return Container(
                              width: 2.5,
                              height: (heights[i % heights.length] * factor)
                                  .toDouble(),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (previewStories.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Voice- & Story-Vorschau',
            style: TextStyle(
              color: StoryJobTheme.textPrimary,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: List.generate(previewStories.length, (index) {
              final item = previewStories[index];
              final isPlaying = playingStoryId == item.id;
              final hasAvatar = item.userAvatarUrl.trim().isNotEmpty;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == 0 && previewStories.length > 1 ? 10 : 0,
                  ),
                  child: GestureDetector(
                    onTap: () => onOpenStory(item),
                    child: Container(
                      decoration: BoxDecoration(
                        color: StoryJobTheme.cardSurfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isPlaying
                              ? accent.withValues(alpha: 0.55)
                              : StoryJobTheme.cardBorder,
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(18),
                            ),
                            child: Container(
                              height: 104,
                              width: double.infinity,
                              color: StoryJobTheme.cardSurface,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (hasAvatar)
                                    Image.network(
                                      item.userAvatarUrl,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) =>
                                          _buildMediaFallback(item, accent),
                                    )
                                  else
                                    _buildMediaFallback(item, accent),
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: 0.65),
                                        ],
                                      ),
                                    ),
                                  ),
                                  Center(
                                    child: GestureDetector(
                                      onTap: () => onPlayStory(item),
                                      child: Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.black
                                              .withValues(alpha: 0.60),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.35),
                                            width: 1,
                                          ),
                                        ),
                                        child: Icon(
                                          isPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 8,
                                    bottom: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.65),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.mic_rounded,
                                            size: 11,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 4),
                                          const Text(
                                            'Voice',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(11),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.userName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: StoryJobTheme.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.values.isNotEmpty
                                      ? item.values.take(2).join(' • ')
                                      : item.category,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: StoryJobTheme.textSecondary,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildMediaFallback(StoryModel item, Color accent) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.22),
            StoryJobTheme.cardSurfaceElevated,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.graphic_eq_rounded,
          color: accent.withValues(alpha: 0.75),
          size: 28,
        ),
      ),
    );
  }
}
