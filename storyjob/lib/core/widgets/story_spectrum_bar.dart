// lib/core/widgets/story_spectrum_bar.dart
import 'package:flutter/material.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';

class StorySpectrumSegment {
  final String label;
  final int count;
  final Color color;

  const StorySpectrumSegment({
    required this.label,
    required this.count,
    required this.color,
  });
}

class StorySpectrumBar extends StatelessWidget {
  const StorySpectrumBar({
    super.key,
    required this.title,
    required this.segments,
    this.trailingLabel,
  });

  final String title;
  final List<StorySpectrumSegment> segments;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final total = segments.fold<int>(0, (sum, item) => sum + item.count);
        final safeTotal = total <= 0 ? 1 : total;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: palette.surfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: palette.borderSubtle, width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title.toUpperCase(),
                    style: TextStyle(
                      color: palette.mutedText,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                    ),
                  ),
                  if (trailingLabel != null)
                    Text(
                      trailingLabel!,
                      style: TextStyle(
                        color: palette.accentSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  height: 6,
                  child: total == 0
                      ? ColoredBox(color: palette.borderSubtle)
                      : Row(
                          children: [
                            for (int i = 0; i < segments.length; i++)
                              if (segments[i].count > 0) ...[
                                if (i > 0) const SizedBox(width: 2),
                                Expanded(
                                  flex: ((segments[i].count / safeTotal) * 100)
                                      .round()
                                      .clamp(1, 100),
                                  child: ColoredBox(color: segments[i].color),
                                ),
                              ],
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: segments
                    .map(
                      (seg) => Expanded(
                        child: Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: seg.color,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${seg.count}',
                              style: TextStyle(
                                color: palette.primaryText,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                seg.label,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.mutedText,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
