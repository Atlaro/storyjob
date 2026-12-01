// lib/core/widgets/glass_card.dart
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Gradient? borderGradient;
  final Color? borderColor;
  final bool hasNeonGlow;
  final VoidCallback? onTap;

  /// Behält im hellen/luftigen Modus den markanten dunklen Akzent-Charakter bei,
  /// wenn true gesetzt ist.
  final bool forceDarkCard;

  const GlassCard({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.borderGradient,
    this.borderColor,
    this.hasNeonGlow = false,
    this.onTap,
    this.forceDarkCard = true,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final useDarkSurface = forceDarkCard || !palette.isLightAiry;

        final Color surfaceColor = useDarkSurface
            ? StoryJobTheme.cardSurface
            : palette.surfaceStandard;
        final Color effectiveBorderColor = borderColor ??
            (useDarkSurface
                ? StoryJobTheme.cardBorder
                : palette.borderSubtle);

        final Widget innerContent = Container(
          padding: padding,
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: borderGradient != null
                ? null
                : Border.all(
                    color: effectiveBorderColor,
                    width: 0.8,
                  ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: useDarkSurface
                  ? [
                      StoryJobTheme.cardSurfaceElevated.withValues(alpha: 0.72),
                      StoryJobTheme.cardSurface.withValues(alpha: 0.88),
                    ]
                  : [
                      palette.surfaceStandard,
                      palette.surfaceElevated,
                    ],
            ),
          ),
          child: child,
        );

        final Widget framedContent = borderGradient != null
            ? Container(
                padding: const EdgeInsets.all(0.9),
                decoration: BoxDecoration(
                  gradient: borderGradient,
                  borderRadius: BorderRadius.circular(borderRadius),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    (borderRadius - 0.9).clamp(0.0, borderRadius),
                  ),
                  child: innerContent,
                ),
              )
            : innerContent;

        final Widget cardBody = AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: hasNeonGlow
                ? [
                    BoxShadow(
                      color: StoryJobTheme.primaryViolet.withValues(
                        alpha: useDarkSurface ? 0.12 : 0.05,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(borderRadius),
                  onTap: onTap == null
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          onTap!.call();
                        },
                  child: framedContent,
                ),
              ),
            ),
          ),
        );

        if (margin != null) {
          return Padding(
            padding: margin!,
            child: cardBody,
          );
        }
        return cardBody;
      },
    );
  }
}