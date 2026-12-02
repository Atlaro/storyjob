// lib/core/widgets/storyjob_crown_header.dart
import 'package:flutter/material.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';

class StoryJobCrownHeader extends StatelessWidget {
  final bool isTeam;
  final String? label;

  const StoryJobCrownHeader({
    super.key,
    required this.isTeam,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final accent =
        isTeam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: StoryJobTheme.cardSurfaceElevated.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: accent.withValues(alpha: 0.45),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.18),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/splash/Branding.png',
            height: 18,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(
              Icons.auto_awesome_rounded,
              size: 16,
              color: accent,
            ),
          ),
          if (label != null && label!.trim().isNotEmpty) ...[
            const SizedBox(width: 7),
            Text(
              label!.trim(),
              style: TextStyle(
                color: accent,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
