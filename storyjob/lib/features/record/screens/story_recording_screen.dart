// lib/features/record/screens/story_recording_screen.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/app_services.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/record/screens/story_success_screen.dart';

class StoryRecordingScreen extends StatefulWidget {
  final bool isteam;

  const StoryRecordingScreen({
    super.key,
    this.isteam = false,
  });

  @override
  State<StoryRecordingScreen> createState() => _StoryRecordingScreenState();
}

class _StoryRecordingScreenState extends State<StoryRecordingScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  bool _isRecording = false;
  int _secondsElapsed = 0;
  static const int _recommendedMaxSeconds = 60;
  Timer? _timer;
  String? _recordedFilePath;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _waveAnimController;

  int _activePromptIndex = 0;
  List<String> _recordingPrompts = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _recordingPrompts = _defaultPromptsForRole(widget.isteam);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _waveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _enrichPromptsFromUserDna();
  }

  List<String> _defaultPromptsForRole(bool isteam) {
    if (isteam) {
      return const [
        '„Welche Ankerpunkte und Haltung prägen das Team im Alltag?“',
        '„Worauf ist das Team besonders stolz?“',
        '„Wie wird Zusammenarbeit auf Augenhöhe und Raum für Ideen gestaltet?“',
        '„Welche Menschen passen ins Team – gerade auch bei Neuorientierung?“',
      ];
    }
    return const [
      '„Was bewegt dich im Alltag, Ehrenamt oder Beruf?“',
      '„Auf welches Projekt oder Erlebnis mit anderen blickst du gern zurück?“',
      '„Welche Werte und welches Miteinander sind dir wichtig?“',
      '„Worin liegt deine Stärke, wenn du mit anderen anpackst?“',
      '„Was möchtest du in deiner nächsten Zusammenarbeit bewegen?“',
    ];
  }

  Future<void> _enrichPromptsFromUserDna() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return;

    try {
      final collection = widget.isteam ? 'team_dnas' : 'story_identities';
      final doc = await FirebaseFirestore.instance
          .collection(collection)
          .doc(uid)
          .get();
      final data = doc.data();
      if (data == null || !mounted) return;

      final values = ((data['values'] as List?) ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final goals = ((data['goals'] as List?) ?? const [])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final customPrompts = <String>[
        if (values.isNotEmpty)
          widget.isteam
              ? '„Wie wird ${values.first} im Team-Alltag gelebt?“'
              : '„Wann zeigt sich im Alltag, dass ${values.first} trägt?“',
        if (goals.isNotEmpty)
          widget.isteam
              ? '„Wie wird auf „${goals.first}“ hingearbeitet?“'
              : '„Was ist der nächste Schritt in Richtung „${goals.first}“?“',
        ..._defaultPromptsForRole(widget.isteam),
      ];

      if (mounted) {
        setState(() {
          _recordingPrompts = customPrompts;
          _activePromptIndex = 0;
        });
      }
    } catch (_) {}
  }

  bool _ensureAccountForRecording() {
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

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_isRecording) {
        _pauseRecordingOnAppBackground();
      }
    }
  }

  Future<void> _pauseRecordingOnAppBackground() async {
    _timer?.cancel();
    _pulseController.stop();
    _waveAnimController.stop();

    try {
      final path = await AppServices.stopRecording();
      if (mounted) {
        setState(() {
          _isRecording = false;
          if (path != null) _recordedFilePath = path;
        });
      }
    } catch (e) {
      debugPrint('Fehler beim Pausieren im Hintergrund: $e');
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isRecording && mounted) {
        final nextSeconds = _secondsElapsed + 1;
        setState(() {
          _secondsElapsed = nextSeconds;
          if (nextSeconds % 8 == 0 && _recordingPrompts.isNotEmpty) {
            _activePromptIndex =
                (_activePromptIndex + 1) % _recordingPrompts.length;
          }
        });

        if (nextSeconds >= _recommendedMaxSeconds) {
          _finishStory();
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _pulseController.dispose();
    _waveAnimController.dispose();
    super.dispose();
  }

  Future<void> _togglePauseRecording(StoryJobPalette palette) async {
    if (!_isRecording && !_ensureAccountForRecording()) return;
    HapticFeedback.selectionClick();

    if (_isRecording) {
      _timer?.cancel();
      _pulseController.stop();
      _waveAnimController.stop();

      try {
        final path = await AppServices.stopRecording();
        if (!mounted) return;
        setState(() {
          _isRecording = false;
          if (path != null) _recordedFilePath = path;
        });
      } catch (e) {
        debugPrint('Fehler beim Stoppen des Mikrofons: $e');
      }
    } else {
      try {
        await AppServices.startRecording();
        if (!mounted) return;
        setState(() {
          _isRecording = true;
        });
        _pulseController.repeat(reverse: true);
        _waveAnimController.repeat();
        _startTimer();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Mikrofon konnte nicht gestartet werden: $e',
              style: TextStyle(fontSize: 13, color: palette.textPrimary),
            ),
            backgroundColor: palette.cardSurfaceElevated,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _finishStory() async {
    if (!_ensureAccountForRecording()) return;

    if (_secondsElapsed < 3) {
      HapticFeedback.selectionClick();
      if (!mounted) return;
      final palette = StoryJobPalette.resolve(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bitte mindestens 3 Sekunden aufnehmen.',
            style: TextStyle(fontSize: 13, color: palette.textPrimary),
          ),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.borderSubtle, width: 0.8),
          ),
        ),
      );
      return;
    }

    HapticFeedback.selectionClick();
    _timer?.cancel();
    _pulseController.stop();
    _waveAnimController.stop();

    if (_isRecording) {
      try {
        final path = await AppServices.stopRecording();
        if (path != null) _recordedFilePath = path;
      } catch (e) {
        debugPrint('Fehler beim finalen Audio-Stopp: $e');
      }
    }

    if (!mounted) return;

    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => StorySuccessScreen(
          userId: currentUserId,
          audioFilePath: _recordedFilePath ?? '',
          durationSeconds: _secondsElapsed,
          isVideo: false,
        ),
      ),
    );
  }

  String _formatTime(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    const List<double> waveHeights = [
      14,
      22,
      34,
      20,
      48,
      64,
      82,
      58,
      42,
      28,
      44,
      20,
      12,
    ];
    final double progressRatio =
        (_secondsElapsed / _recommendedMaxSeconds).clamp(0.0, 1.0);

    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent =
            widget.isteam ? palette.primaryViolet : palette.cyanAccent;
        final primaryFill = palette.primaryViolet;
        final isBrightPrimary = primaryFill.computeLuminance() > 0.45;
        final buttonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.textPrimary,
                size: 18,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).pop();
              },
            ),
            title: Text(
              widget.isteam ? 'Team-Audio' : 'Audio-Story',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            centerTitle: true,
          ),
          body: Stack(
            children: [
              Positioned(
                top: -75,
                right: -50,
                child: GlowOrb(
                  color: accent,
                  size: 220,
                ),
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 22.0, vertical: 12.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GlassCard(
                            borderRadius: 22,
                            borderGradient: StoryJobTheme.dnaCardBorder,
                            hasNeonGlow: false,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 18,
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.graphic_eq_rounded,
                                      color: accent,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      widget.isteam
                                          ? 'IMPULS · TEAM-DNA'
                                          : 'IMPULS · STÄRKEN-DNA',
                                      style: TextStyle(
                                        color: accent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.7,
                                      ),
                                    ),
                                    if (_recordingPrompts.length > 1) ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        '${_activePromptIndex + 1}/${_recordingPrompts.length}',
                                        style: TextStyle(
                                          color: palette.textMuted,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _activePromptIndex =
                                                (_activePromptIndex + 1) %
                                                    _recordingPrompts.length;
                                          });
                                        },
                                        child: Icon(
                                          Icons.refresh_rounded,
                                          size: 16,
                                          color: accent,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 12),
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  child: Text(
                                    _recordingPrompts[_activePromptIndex],
                                    key: ValueKey<int>(_activePromptIndex),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              Text(
                                _formatTime(_secondsElapsed),
                                style: TextStyle(
                                  fontSize: 52,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                  letterSpacing: 1.0,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(
                                      color: _isRecording
                                          ? const Color(0xFFEF4444)
                                          : palette.textMuted,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _isRecording
                                        ? 'Aufnahme läuft...'
                                        : (_secondsElapsed > 0
                                            ? 'Pausiert'
                                            : 'Bereit (max. 60 Sek.)'),
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: SizedBox(
                                  width: 170,
                                  height: 5,
                                  child: LinearProgressIndicator(
                                    value: progressRatio,
                                    backgroundColor: palette.borderSubtle,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      progressRatio >= 1.0
                                          ? const Color(0xFFEF4444)
                                          : accent,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          AnimatedBuilder(
                            animation: _waveAnimController,
                            builder: (context, child) {
                              return Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: ShaderMask(
                                  shaderCallback: (bounds) => StoryJobTheme
                                      .soundWaveGradient
                                      .createShader(bounds),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: List.generate(waveHeights.length,
                                        (index) {
                                      final double baseHeight =
                                          waveHeights[index];
                                      double currentHeight = baseHeight;

                                      if (_isRecording) {
                                        final waveFactor = math.sin(
                                          (_waveAnimController.value *
                                                  2 *
                                                  math.pi) +
                                              (index * 0.5),
                                        );
                                        currentHeight = math.max(
                                          6.0,
                                          baseHeight + (waveFactor * 12.0),
                                        );
                                      }

                                      return AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 90),
                                        width: 3.5,
                                        height: currentHeight,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 3),
                                        decoration: BoxDecoration(
                                          color: _isRecording
                                              ? Colors.white
                                              : Colors.white
                                                  .withValues(alpha: 0.18),
                                          borderRadius:
                                              BorderRadius.circular(2),
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              );
                            },
                          ),
                          Column(
                            children: [
                              AnimatedBuilder(
                                animation: _pulseAnimation,
                                builder: (context, child) {
                                  return Transform.scale(
                                    scale: _isRecording
                                        ? _pulseAnimation.value
                                        : 1.0,
                                    child: GestureDetector(
                                      onTap: () =>
                                          _togglePauseRecording(palette),
                                      child: Container(
                                        width: 84,
                                        height: 84,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: palette.cardSurfaceElevated,
                                          border: Border.all(
                                            color: _isRecording
                                                ? const Color(0xFFEF4444)
                                                    .withValues(alpha: 0.75)
                                                : accent.withValues(
                                                    alpha: 0.55),
                                            width: 1.2,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: (_isRecording
                                                      ? const Color(0xFFEF4444)
                                                      : accent)
                                                  .withValues(alpha: 0.16),
                                              blurRadius: 20,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          _isRecording
                                              ? Icons.pause_rounded
                                              : (_secondsElapsed > 0
                                                  ? Icons.play_arrow_rounded
                                                  : Icons.mic_rounded),
                                          color: _isRecording
                                              ? const Color(0xFFEF4444)
                                              : accent,
                                          size: 35,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 22),
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryFill,
                                    foregroundColor: buttonFg,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                  onPressed: _finishStory,
                                  child: const Text(
                                    'Audio-Story abschließen',
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
