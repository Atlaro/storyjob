// lib/features/match/widgets/story_match_card.dart
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';

enum MatchAura { culture, workstyle, vision }

class ResonanceMatchCard extends StatefulWidget {
  final String teamName;
  final String matchPercentage;
  final MatchAura auraType;
  final String voiceImpulseTitle;

  // Dynamische Felder fÃ¼r das Smart Reveal Panel (Hard-Facts / Details)
  final String locationStr;
  final String salaryStr;
  final String benefitsStr;
  final List<String> sharedValues;

  // Rollenlogik: Talent (DNA, anonym nach auÃŸen) vs. Team (Unternehmens-Vita)
  final bool isTalentProfile;
  final String? mediaPreviewLabel;
  final String? storySummary;

  final VoidCallback onMatch;
  final VoidCallback onPass;

  const ResonanceMatchCard({
    super.key,
    required this.teamName,
    required this.matchPercentage,
    required this.auraType,
    required this.voiceImpulseTitle,
    required this.locationStr,
    required this.salaryStr,
    required this.benefitsStr,
    required this.sharedValues,
    this.isTalentProfile = false,
    this.mediaPreviewLabel,
    this.storySummary,
    required this.onMatch,
    required this.onPass,
  });

  @override
  State<ResonanceMatchCard> createState() => _ResonanceMatchCardState();
}

class _ResonanceMatchCardState extends State<ResonanceMatchCard>
    with TickerProviderStateMixin {
  bool _isExpanded = false;
  bool _isPlaying = false;
  bool _isTranslated = false;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _resolveAuraColor(StoryJobPalette palette) {
    switch (widget.auraType) {
      case MatchAura.culture:
        return palette.primaryViolet;
      case MatchAura.workstyle:
        return palette.cyanAccent;
      case MatchAura.vision:
        return palette.amberEnergy;
    }
  }

  String _resolveAuraLabel() {
    if (widget.isTalentProfile) {
      switch (widget.auraType) {
        case MatchAura.culture:
          return 'Talent-DNA Â· Miteinander';
        case MatchAura.workstyle:
          return 'Talent-DNA Â· Arbeitsweise';
        case MatchAura.vision:
          return 'Talent-DNA Â· Werte';
      }
    }
    switch (widget.auraType) {
      case MatchAura.culture:
        return 'Unternehmens-Vita Â· Team';
      case MatchAura.workstyle:
        return 'Unternehmens-Vita Â· Kultur';
      case MatchAura.vision:
        return 'Unternehmens-Vita Â· Werte';
    }
  }

  String get _displayTitle {
    if (widget.isTalentProfile) {
      final cleaned = widget.teamName.trim();
      if (cleaned.isEmpty) return 'Anonymes Talent Â· DNA-Profil';
      if (cleaned.toLowerCase().startsWith('dna')) return cleaned;
      return 'DNA-Profil Â· StÃ¤rken & Haltung';
    }
    return widget.teamName;
  }

  String get _displaySubtitle {
    final base =
        widget.storySummary != null && widget.storySummary!.trim().isNotEmpty
            ? widget.storySummary!.trim()
            : widget.voiceImpulseTitle;
    if (!_isTranslated) return base;
    return '[EN] $base';
  }

  String get _mediaBadgeText {
    if (widget.mediaPreviewLabel != null &&
        widget.mediaPreviewLabel!.trim().isNotEmpty) {
      return widget.mediaPreviewLabel!.trim();
    }
    return widget.isTalentProfile
        ? 'Anonymes DNA-Visual Â· Voice & Video'
        : 'Firmenlogo Â· Intro-Video Â· Unternehmens-Vita';
  }

  double _parsePercentage(String raw) {
    final clean = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    final val = double.tryParse(clean) ?? 94.0;
    return val.clamp(0.0, 100.0);
  }

  void _togglePlay() {
    HapticFeedback.lightImpact();
    setState(() {
      _isPlaying = !_isPlaying;
    });
  }

  void _toggleExpand() {
    HapticFeedback.selectionClick();
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  void _toggleTranslation() {
    HapticFeedback.selectionClick();
    setState(() {
      _isTranslated = !_isTranslated;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = StoryJobPalette.resolve(context);
    final auraColor = _resolveAuraColor(palette);
    final double numericScore = _parsePercentage(widget.matchPercentage);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(28),
        gradient: StoryJobTheme.dnaCardBorder,
        boxShadow: [
          BoxShadow(
            color: auraColor.withValues(alpha: 0.20),
            blurRadius: 30,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(0.8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27.2),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              color: palette.cardSurface.withValues(alpha: 0.94),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // --- VORDERSEITE ---
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22.0, 20.0, 22.0, 18.0),
                    child: Column(
                      children: [
                        // Top-Bar: Rollen-/Passungs-Tag & Passungswert
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: auraColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: auraColor.withValues(alpha: 0.4),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  _resolveAuraLabel(),
                                  style: TextStyle(
                                    color: auraColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedBuilder(
                                  animation: _pulseAnimation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: _pulseAnimation.value,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: auraColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: auraColor.withValues(
                                                  alpha: 0.8),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${widget.matchPercentage} Passung',
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Anonymes DNA-Visual vs. Offenes Team-/Intro-Video-Signal
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.cardSurfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: palette.cardBorder,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.isTalentProfile
                                    ? Icons.fingerprint_rounded
                                    : Icons.play_circle_outline_rounded,
                                size: 15,
                                color: auraColor,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _mediaBadgeText,
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Neon-Halbbogen
                        SizedBox(
                          width: 110,
                          height: 60,
                          child: CustomPaint(
                            painter: _CardArcPainter(
                              progress: numericScore / 100.0,
                              accentColor: auraColor,
                              trackColor: palette.cardBorder,
                            ),
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: Text(
                                '${numericScore.toInt()}%',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: palette.textPrimary,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.isTalentProfile
                              ? 'DNA- & Werte-Passung'
                              : 'Unternehmens-Vita & Kultur-Passung',
                          style: TextStyle(
                            fontSize: 11,
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Titel & Story-/Impuls-Text
                        Text(
                          _displayTitle,
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _displaySubtitle,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 13,
                            fontWeight: FontWeight.w400,
                            height: 1.38,
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: _toggleTranslation,
                          child: Text(
                            _isTranslated ? 'Original anzeigen' : 'Ãœbersetzen',
                            style: TextStyle(
                              color: auraColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Integrierte Audio-/Video-Impuls Bar
                        GestureDetector(
                          onTap: _togglePlay,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: palette.cardSurfaceElevated,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color:
                                    _isPlaying ? auraColor : palette.cardBorder,
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: auraColor.withValues(alpha: 0.18),
                                  ),
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: auraColor,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ShaderMask(
                                    shaderCallback: (bounds) => StoryJobTheme
                                        .soundWaveGradient
                                        .createShader(bounds),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: List.generate(20, (i) {
                                        const h = [
                                          8,
                                          14,
                                          20,
                                          12,
                                          24,
                                          18,
                                          10,
                                          22,
                                          16,
                                          26,
                                          12,
                                          18,
                                          14,
                                          20,
                                          10,
                                          14,
                                          18,
                                          12,
                                          8,
                                          14,
                                        ];
                                        return Container(
                                          width: 2.5,
                                          height: h[i % h.length].toDouble(),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  widget.isTalentProfile
                                      ? 'Voice-Impuls'
                                      : 'Intro & Vita',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // --- AUFKLAPP-BEREICH (RAHMEN & WERTE) ---
                  AnimatedSize(
                    duration: const Duration(milliseconds: 350),
                    curve: Curves.easeOutCubic,
                    child: _isExpanded
                        ? Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: palette.cardSurfaceElevated,
                              border: Border(
                                top: BorderSide(
                                  color: palette.cardBorder,
                                  width: 0.8,
                                ),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildFactRow(
                                  Icons.location_on_rounded,
                                  widget.locationStr,
                                  palette,
                                ),
                                const SizedBox(height: 10),
                                _buildFactRow(
                                  Icons.work_outline_rounded,
                                  widget.salaryStr,
                                  palette,
                                ),
                                const SizedBox(height: 10),
                                _buildFactRow(
                                  Icons.auto_awesome_mosaic_rounded,
                                  widget.benefitsStr,
                                  palette,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Verbindende Werte & Schwerpunkte:',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: widget.sharedValues
                                      .map((v) => _buildValueChip(v, auraColor))
                                      .toList(),
                                ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),

                  // Smart Reveal Toggle Button
                  GestureDetector(
                    onTap: _toggleExpand,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: palette.cardBorder,
                            width: 0.8,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isExpanded
                                ? 'Details ausblenden'
                                : 'Rahmen & GrÃ¼nde ansehen',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            _isExpanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            color: palette.textSecondary,
                            size: 16,
                          ),
                        ],
                      ),
                    ),
                  ),

                  // --- WELLENLÃ„NGEN-TUNER ---
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                    decoration: BoxDecoration(
                      color: palette.backgroundBase.withValues(alpha: 0.65),
                      border: Border(
                        top: BorderSide(
                          color: palette.cardBorder,
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: _WavelengthTuner(
                      auraColor: auraColor,
                      palette: palette,
                      onMatchTriggered: widget.onMatch,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFactRow(
    IconData icon,
    String text,
    StoryJobPalette palette,
  ) {
    return Row(
      children: [
        Icon(icon, color: palette.textMuted, size: 16),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildValueChip(String label, Color auraColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: auraColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: auraColor.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: auraColor,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ============================================================================
// CUSTOM PAINTER: NEON-HALBBOGEN
// ============================================================================
class _CardArcPainter extends CustomPainter {
  final double progress;
  final Color accentColor;
  final Color trackColor;

  _CardArcPainter({
    required this.progress,
    required this.accentColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 5;
    const strokeWidth = 5.0;

    final bgPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi,
      false,
      bgPaint,
    );

    final sweepGradient = SweepGradient(
      startAngle: math.pi,
      endAngle: 2 * math.pi,
      colors: [
        StoryJobTheme.cyanAccent,
        accentColor,
        StoryJobTheme.pinkMagenta,
      ],
    );

    final activePaint = Paint()
      ..shader = sweepGradient
          .createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi,
      math.pi * progress.clamp(0.0, 1.0),
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CardArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.accentColor != accentColor ||
      oldDelegate.trackColor != trackColor;
}

// ============================================================================
// DER WELLENLÃ„NGEN-TUNER
// ============================================================================
class _WavelengthTuner extends StatefulWidget {
  final Color auraColor;
  final StoryJobPalette palette;
  final VoidCallback onMatchTriggered;

  const _WavelengthTuner({
    required this.auraColor,
    required this.palette,
    required this.onMatchTriggered,
  });

  @override
  State<_WavelengthTuner> createState() => _WavelengthTunerState();
}

class _WavelengthTunerState extends State<_WavelengthTuner>
    with SingleTickerProviderStateMixin {
  double _dragProgress = 0.0;
  bool _isMatched = false;
  late AnimationController _snapController;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(() {
        setState(() {
          _dragProgress = _snapController.value;
        });
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _onPanUpdate(DragUpdateDetails details, double maxWidth) {
    if (_isMatched) return;

    setState(() {
      _dragProgress += details.delta.dx / (maxWidth - 56);
      _dragProgress = _dragProgress.clamp(0.0, 1.0);
    });

    if (_dragProgress > 0.3 && _dragProgress < 0.32) {
      HapticFeedback.selectionClick();
    }
    if (_dragProgress > 0.6 && _dragProgress < 0.62) {
      HapticFeedback.selectionClick();
    }
    if (_dragProgress > 0.9 && _dragProgress < 0.92) {
      HapticFeedback.mediumImpact();
    }
  }

  void _onPanEnd(DragEndDetails details) {
    if (_isMatched) return;

    if (_dragProgress >= 0.85) {
      HapticFeedback.heavyImpact();
      _snapController.value = _dragProgress;
      _snapController.animateTo(
        1.0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
      setState(() {
        _isMatched = true;
      });
      Future.delayed(
          const Duration(milliseconds: 400), widget.onMatchTriggered);
    } else {
      HapticFeedback.lightImpact();
      _snapController.value = _dragProgress;
      _snapController.animateTo(0.0, curve: Curves.easeOutBack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        const thumbWidth = 54.0;
        final trackWidth = maxWidth - thumbWidth;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isMatched
                      ? 'Verbindung bestÃ¤tigt!'
                      : 'Stimmt die Richtung?',
                  style: TextStyle(
                    color:
                        _isMatched ? widget.auraColor : palette.textSecondary,
                    fontSize: 12,
                    fontWeight: _isMatched ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (!_isMatched)
                  Text(
                    'Ziehen zum Verbinden',
                    style: TextStyle(
                      color: palette.textMuted,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onPanUpdate: (details) => _onPanUpdate(details, maxWidth),
              onPanEnd: _onPanEnd,
              child: Container(
                width: maxWidth,
                height: 54,
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  borderRadius: BorderRadius.circular(27),
                  border: Border.all(
                    color: palette.cardBorder,
                    width: 0.8,
                  ),
                ),
                child: Stack(
                  children: [
                    FractionallySizedBox(
                      widthFactor: _dragProgress > 0
                          ? (_dragProgress * (trackWidth / maxWidth) +
                              (thumbWidth / maxWidth))
                          : 0,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(27),
                          gradient: LinearGradient(
                            colors: [
                              widget.auraColor.withValues(alpha: 0.1),
                              widget.auraColor.withValues(
                                alpha: 0.4 + (_dragProgress * 0.4),
                              ),
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: _dragProgress * trackWidth,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: thumbWidth,
                        height: thumbWidth,
                        decoration: BoxDecoration(
                          color: _isMatched
                              ? widget.auraColor
                              : palette.cardSurfaceElevated,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _isMatched
                                ? Colors.transparent
                                : widget.auraColor.withValues(
                                    alpha: 0.5 + (_dragProgress * 0.5),
                                  ),
                            width: 0.8,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: widget.auraColor
                                  .withValues(alpha: _dragProgress * 0.4),
                              blurRadius: 12,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Icon(
                            _isMatched
                                ? Icons.check_rounded
                                : Icons.graphic_eq_rounded,
                            color: _isMatched ? Colors.white : widget.auraColor,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
