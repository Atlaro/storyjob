// lib/features/voice/screens/voice_story_recorder_screen.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';

enum VoiceRecordState { idle, countdown, recording, paused, review }

class VoiceStoryRecorderScreen extends StatefulWidget {
  final bool isTeam;

  const VoiceStoryRecorderScreen({
    super.key,
    this.isTeam = false,
  });

  @override
  State<VoiceStoryRecorderScreen> createState() =>
      _VoiceStoryRecorderScreenState();
}

class _VoiceStoryRecorderScreenState extends State<VoiceStoryRecorderScreen>
    with TickerProviderStateMixin {
  VoiceRecordState _currentState = VoiceRecordState.idle;

  int _impulseIndex = 0;
  late final List<String> _impulses;

  int _countdownNumber = 3;
  Timer? _countdownTimer;

  bool _showTranscript = false;
  bool _isPlayingReview = false;

  late final AnimationController _recordDurationController;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final AnimationController _waveAnimController;
  late final AnimationController _playbackController;
  final TextEditingController _transcriptController = TextEditingController();

  @override
  void initState() {
    super.initState();

    _impulses = widget.isTeam
        ? const [
            '„Was macht eure Zusammenarbeit im Alltag wirklich besonders?“',
            '„Wofür steht euer Team, wenn es mal anspruchsvoll wird?“',
            '„Welchen Menschen gebt ihr Raum, euch kennenzulernen?“',
            '„Wie tickt euer Team im Alltag – und was verbindet euch?“',
          ]
        : const [
            '„Erzähl von einem prägenden Moment und was dich im Alltag antreibt.“',
            '„Was ist dir im Miteinander und im Alltag besonders wichtig?“',
            '„Was hast du aus einem anspruchsvollen Projekt für dich mitgenommen?“',
            '„Wie sieht ein Arbeitsalltag aus, in dem du gern Verantwortung übernimmst?“',
          ];

    _recordDurationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..addListener(() {
        if (!mounted) return;
        setState(() {});
        if (_recordDurationController.isCompleted) {
          _stopRecording();
        }
      });

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.08).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

    _waveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    _playbackController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 60),
    )..addListener(() {
        if (!mounted) return;
        setState(() {});
        if (_playbackController.isCompleted) {
          setState(() => _isPlayingReview = false);
          _playbackController.reset();
        }
      });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _recordDurationController.dispose();
    _pulseController.dispose();
    _waveAnimController.dispose();
    _playbackController.dispose();
    _transcriptController.dispose();
    super.dispose();
  }

  bool _ensureAccountForVoice() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      HapticFeedback.lightImpact();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => const GuestUpgradeScreen(),
        ),
      );
      return false;
    }
    return true;
  }

  void _shuffleImpulse() {
    HapticFeedback.lightImpact();
    setState(() {
      _impulseIndex = (_impulseIndex + 1) % _impulses.length;
    });
  }

  void _startCountdown() {
    if (!_ensureAccountForVoice()) return;
    _countdownTimer?.cancel();
    HapticFeedback.selectionClick();
    setState(() {
      _currentState = VoiceRecordState.countdown;
      _countdownNumber = 3;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdownNumber <= 1) {
        timer.cancel();
        _startRecording(resume: false);
      } else {
        HapticFeedback.selectionClick();
        setState(() => _countdownNumber--);
      }
    });
  }

  void _startRecording({required bool resume}) {
    if (!resume && !_ensureAccountForVoice()) return;
    HapticFeedback.heavyImpact();
    setState(() {
      _currentState = VoiceRecordState.recording;
    });
    _pulseController.repeat(reverse: true);
    _waveAnimController.repeat();
    if (resume) {
      _recordDurationController.forward();
    } else {
      _recordDurationController.forward(from: 0.0);
    }
  }

  void _pauseRecording() {
    HapticFeedback.selectionClick();
    _pulseController.stop();
    _waveAnimController.stop();
    _recordDurationController.stop();
    setState(() {
      _currentState = VoiceRecordState.paused;
    });
  }

  void _stopRecording() {
    HapticFeedback.mediumImpact();
    _pulseController.stop();
    _pulseController.value = 0.0;
    _waveAnimController.stop();
    _playbackController.stop();
    _playbackController.reset();

    final recordedFraction = _recordDurationController.value.clamp(0.05, 1.0);
    _playbackController.duration =
        _recordDurationController.duration! * recordedFraction;
    _recordDurationController.stop();

    setState(() {
      _isPlayingReview = false;
      _currentState = VoiceRecordState.review;
    });
  }

  void _retake() {
    HapticFeedback.lightImpact();
    _countdownTimer?.cancel();
    _playbackController.stop();
    _playbackController.reset();
    _recordDurationController.reset();
    _waveAnimController.stop();
    _waveAnimController.reset();
    setState(() {
      _isPlayingReview = false;
      _currentState = VoiceRecordState.idle;
    });
  }

  void _togglePlayback() {
    HapticFeedback.selectionClick();
    setState(() {
      _isPlayingReview = !_isPlayingReview;
      if (_isPlayingReview) {
        if (_playbackController.isCompleted) _playbackController.reset();
        _waveAnimController.repeat();
        _playbackController.forward();
      } else {
        _waveAnimController.stop();
        _playbackController.stop();
      }
    });
  }

  String _formatDuration(Duration duration) {
    final m = duration.inMinutes.toString().padLeft(2, '0');
    final s = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final isRecording = _currentState == VoiceRecordState.recording;
    final isPaused = _currentState == VoiceRecordState.paused;
    final isReview = _currentState == VoiceRecordState.review;
    final isCountdown = _currentState == VoiceRecordState.countdown;

    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent = widget.isTeam
            ? (palette.isLightAiry
                ? const Color(0xFF2563EB)
                : StoryJobTheme.primaryViolet)
            : (palette.isLightAiry
                ? const Color(0xFF0E7490)
                : StoryJobTheme.cyanAccent);
        final secondaryAccent = palette.isLightAiry
            ? const Color(0xFF2563EB)
            : StoryJobTheme.primaryViolet;
        final isBrightAccent = accent.computeLuminance() > 0.45;
        final actionFg =
            isBrightAccent ? const Color(0xFF0A0B10) : Colors.white;

        Duration currentDuration = Duration.zero;
        if (isRecording || isPaused) {
          currentDuration = _recordDurationController.duration! *
              _recordDurationController.value;
        } else if (isReview) {
          currentDuration =
              _playbackController.duration! * _playbackController.value;
        }

        final activeWave = (isRecording || _isPlayingReview) && !reduceMotion;
        final stageColor = isRecording ? const Color(0xFFDC2626) : accent;

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          appBar: AppBar(
            backgroundColor: palette.workspaceBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              tooltip: 'Zurück',
              icon: Icon(
                Icons.close_rounded,
                color: palette.primaryText,
                size: 22,
              ),
              onPressed: () {
                HapticFeedback.lightImpact();
                Navigator.pop(context);
              },
            ),
            centerTitle: true,
            title: Text(
              widget.isTeam
                  ? 'StoryJob\u2122 Teams · Stimme'
                  : 'StoryJob\u2122 DNA · Stimme',
              style: TextStyle(
                color: palette.primaryText,
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'Darstellung wechseln',
                icon: Icon(
                  palette.isLightAiry
                      ? Icons.dark_mode_outlined
                      : Icons.light_mode_outlined,
                  color: palette.secondaryText,
                  size: 20,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  StoryJobThemeController.instance.cycleMode();
                },
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Offener Impuls-Anker ohne schweren Kasten
                      AnimatedOpacity(
                        opacity: (isRecording || isCountdown) ? 0.55 : 1.0,
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.auto_awesome_rounded,
                                  color: accent,
                                  size: 14,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  widget.isTeam
                                      ? 'WER SIND WIR? · IMPULS'
                                      : 'WER BIN ICH? · IMPULS',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${_impulseIndex + 1}/${_impulses.length}',
                                  style: TextStyle(
                                    color: palette.mutedText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (!isRecording && !isCountdown) ...[
                                  const SizedBox(width: 6),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: _shuffleImpulse,
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.refresh_rounded,
                                        color: palette.secondaryText,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 10),
                            AnimatedSwitcher(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                              child: Text(
                                _impulses[_impulseIndex],
                                key: ValueKey<int>(_impulseIndex),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.primaryText,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  height: 1.38,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 28),

                      // 2. Zentrale Stimm-Bühne mit weicher Klangwelle & Haupt-Button
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              palette.surfaceElevated.withValues(alpha: 0.72),
                              palette.surfaceStandard.withValues(alpha: 0.92),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: isRecording
                                ? const Color(0xFFDC2626)
                                    .withValues(alpha: 0.55)
                                : palette.borderSubtle,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              isCountdown
                                  ? 'Gleich geht’s los …'
                                  : isRecording
                                      ? 'Sprich frei · Max. 60 Sek.'
                                      : isPaused
                                          ? 'Kurz pausiert'
                                          : isReview
                                              ? 'Aufnahme bereit'
                                              : 'Tippe zum Einsprechen',
                              style: TextStyle(
                                color: palette.secondaryText,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${_formatDuration(currentDuration)} / 01:00',
                              style: TextStyle(
                                color: palette.primaryText,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Weiche, reaktive Klangwelle
                            SizedBox(
                              height: 68,
                              width: double.infinity,
                              child: AnimatedBuilder(
                                animation: _waveAnimController,
                                builder: (context, _) {
                                  return CustomPaint(
                                    painter: _SmoothWavePainter(
                                      phase: activeWave
                                          ? _waveAnimController.value
                                          : 0.0,
                                      isActive: activeWave,
                                      primaryColor: stageColor,
                                      secondaryColor: secondaryAccent,
                                      trackColor: palette.borderSubtle,
                                    ),
                                  );
                                },
                              ),
                            ),

                            const SizedBox(height: 22),

                            // Zentrale Steuerungs-Reihe
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 104,
                                  child: (isRecording || isPaused)
                                      ? TextButton.icon(
                                          onPressed: isRecording
                                              ? _pauseRecording
                                              : () =>
                                                  _startRecording(resume: true),
                                          icon: Icon(
                                            isRecording
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            size: 18,
                                            color: palette.primaryText,
                                          ),
                                          label: Text(
                                            isRecording ? 'Pause' : 'Weiter',
                                            style: TextStyle(
                                              color: palette.primaryText,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      : isReview
                                          ? TextButton.icon(
                                              onPressed: _retake,
                                              icon: Icon(
                                                Icons.refresh_rounded,
                                                size: 18,
                                                color: palette.secondaryText,
                                              ),
                                              label: Text(
                                                'Neu',
                                                style: TextStyle(
                                                  color: palette.secondaryText,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            )
                                          : const SizedBox.shrink(),
                                ),
                                const SizedBox(width: 8),
                                AnimatedBuilder(
                                  animation: _pulseAnimation,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: activeWave
                                          ? _pulseAnimation.value
                                          : 1.0,
                                      child: child,
                                    );
                                  },
                                  child: GestureDetector(
                                    onTap: () {
                                      if (_currentState ==
                                          VoiceRecordState.idle) {
                                        _startCountdown();
                                      } else if (isRecording || isPaused) {
                                        _stopRecording();
                                      } else if (isReview) {
                                        _togglePlayback();
                                      }
                                    },
                                    child: Container(
                                      width: 74,
                                      height: 74,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: (isRecording || isPaused)
                                            ? const Color(0xFFDC2626)
                                            : accent,
                                        boxShadow: [
                                          BoxShadow(
                                            color: stageColor.withValues(
                                              alpha: 0.32,
                                            ),
                                            blurRadius: 22,
                                            spreadRadius: 1,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Center(
                                        child: _buildCenterIcon(palette),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 104,
                                  child: isReview
                                      ? FilledButton.icon(
                                          onPressed: () {
                                            if (!_ensureAccountForVoice()) {
                                              return;
                                            }
                                            HapticFeedback.mediumImpact();
                                            Navigator.pop(
                                              context,
                                              _transcriptController.text.trim(),
                                            );
                                          },
                                          style: FilledButton.styleFrom(
                                            backgroundColor: accent,
                                            foregroundColor: actionFg,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                          ),
                                          icon: const Icon(
                                            Icons.check_rounded,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Fertig',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),

                            if (_currentState == VoiceRecordState.idle) ...[
                              const SizedBox(height: 16),
                              Text(
                                'Sprich frei und ungeschönt – deine Stimme zählt mehr als ein Skript.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: palette.mutedText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 3. Schlanker Toggle für optionale Kernaussage
                      Center(
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() => _showTranscript = !_showTranscript);
                          },
                          icon: Icon(
                            _showTranscript
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.edit_note_rounded,
                            size: 19,
                            color: palette.secondaryText,
                          ),
                          label: Text(
                            _showTranscript
                                ? 'Kernaussage ausblenden'
                                : 'Kernaussage kurz notieren (optional)',
                            style: TextStyle(
                              color: palette.secondaryText,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),

                      if (_showTranscript) ...[
                        const SizedBox(height: 6),
                        TextField(
                          controller: _transcriptController,
                          maxLines: 3,
                          style: TextStyle(
                            color: palette.primaryText,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText:
                                'Kurz notieren, was dir wichtig ist oder zum Mitlesen ergänzen …',
                            hintStyle: TextStyle(
                              color: palette.mutedText,
                              fontSize: 13,
                            ),
                            filled: true,
                            fillColor: palette.surfaceStandard,
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide:
                                  BorderSide(color: palette.borderSubtle),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide(color: accent, width: 1.2),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCenterIcon(StoryJobPalette palette) {
    final iconColor = palette.isLightAiry
        ? Colors.white
        : StoryJobTheme.backgroundFor(context);

    switch (_currentState) {
      case VoiceRecordState.countdown:
        return Text(
          '$_countdownNumber',
          style: TextStyle(
            color: iconColor,
            fontSize: 26,
            fontWeight: FontWeight.w900,
          ),
        );
      case VoiceRecordState.recording:
      case VoiceRecordState.paused:
        return const Icon(
          Icons.stop_rounded,
          color: Colors.white,
          size: 30,
        );
      case VoiceRecordState.review:
        return Icon(
          _isPlayingReview ? Icons.pause_rounded : Icons.play_arrow_rounded,
          color: iconColor,
          size: 32,
        );
      case VoiceRecordState.idle:
        return Icon(
          Icons.mic_rounded,
          color: iconColor,
          size: 30,
        );
    }
  }
}

class _SmoothWavePainter extends CustomPainter {
  final double phase;
  final bool isActive;
  final Color primaryColor;
  final Color secondaryColor;
  final Color trackColor;

  const _SmoothWavePainter({
    required this.phase,
    required this.isActive,
    required this.primaryColor,
    required this.secondaryColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerY = size.height / 2;
    final baseLinePaint = Paint()
      ..color = trackColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(8, centerY),
      Offset(size.width - 8, centerY),
      baseLinePaint,
    );

    final wavePaint = Paint()
      ..shader = LinearGradient(
        colors: [primaryColor, secondaryColor, primaryColor],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path();
    const steps = 64;
    final amplitude = isActive ? size.height * 0.36 : size.height * 0.10;
    final theta = phase * 2 * math.pi;

    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = 8 + t * (size.width - 16);
      final envelope = math.sin(t * math.pi);
      final wave = math.sin((t * 4.5 * math.pi) + theta) +
          0.45 * math.cos((t * 2.5 * math.pi) - theta * 1.4);
      final y = centerY + (wave * amplitude * envelope);

      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant _SmoothWavePainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.isActive != isActive ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.secondaryColor != secondaryColor ||
        oldDelegate.trackColor != trackColor;
  }
}