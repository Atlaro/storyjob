// lib/features/record/screens/story_recording_screen.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/app_services.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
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
        '„Welche Werte und Haltung prägen euer Team im täglichen Miteinander?“',
        '„Auf welchen gemeinsamen Erfolg oder Projekt seid ihr als Team stolz?“',
        '„Wie gestaltet ihr Zusammenarbeit auf Augenhöhe und Raum für neue Ideen?“',
        '„Welche Menschen passen zu euch – gerade auch bei Neuorientierung?“',
      ];
    }
    return const [
      '„Wer bist du und was bewegt dich im Alltag, Ehrenamt oder Beruf?“',
      '„Auf welches Erlebnis oder Projekt mit anderen bist du stolz?“',
      '„Welche Werte und welches Miteinander sind dir für deinen nächsten Schritt wichtig?“',
      '„Worin liegt deine Stärke, wenn du gemeinsam mit einem Team anpackst?“',
      '„Was möchtest du in deiner nächsten Zusammenarbeit wirklich bewegen?“',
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
              ? '„Wie lebt euer Team ${values.first} im Alltag – und woran merkt man das?“'
              : '„Wann hast du gespürt, dass ${values.first} für dich wirklich zählt?“',
        if (goals.isNotEmpty)
          widget.isteam
              ? '„Wie arbeitet ihr gemeinsam auf „${goals.first}“ hin?“'
              : '„Was ist dein nächster Schritt in Richtung „${goals.first}“?“',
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
      if (_isRecording) {
        setState(() {
          _secondsElapsed++;
          if (_secondsElapsed % 8 == 0 && _recordingPrompts.isNotEmpty) {
            _activePromptIndex =
                (_activePromptIndex + 1) % _recordingPrompts.length;
          }
        });

        if (_secondsElapsed >= _recommendedMaxSeconds) {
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

  Future<void> _togglePauseRecording() async {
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
              style: const TextStyle(fontSize: 13),
            ),
            backgroundColor: StoryJobTheme.cardSurfaceElevated,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _finishStory() async {
    if (_secondsElapsed < 3) {
      HapticFeedback.selectionClick();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Sprich bitte mindestens 3 Sekunden ein, damit deine Stimme spürbar wird.',
            style: TextStyle(fontSize: 13, color: StoryJobTheme.textPrimary),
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

    HapticFeedback.selectionClick();
    _timer?.cancel();

    if (_isRecording) {
      try {
        final path = await AppServices.stopRecording();
        if (path != null) _recordedFilePath = path;
      } catch (e) {
        debugPrint('Fehler beim finalen Audio-Stopp: $e');
      }
    }

    if (!mounted) return;

    final currentUserId =
        FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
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
    final accent =
        widget.isteam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundBase,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: StoryJobTheme.textPrimary,
            size: 18,
          ),
          onPressed: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).pop();
          },
        ),
        title: Text(
          widget.isteam ? 'Team-Audio-Studio' : 'Deine Audio-Story',
          style: const TextStyle(
            color: StoryJobTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 22.0, vertical: 12.0),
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
                              Icons.auto_awesome_rounded,
                              color: accent,
                              size: 15,
                            ),
                            const SizedBox(width: 7),
                            Text(
                              widget.isteam
                                  ? 'KI-IMPULS • TEAM-DNA'
                                  : 'KI-IMPULS • STÄRKEN-DNA',
                              style: TextStyle(
                                color: accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                              ),
                            ),
                            if (_recordingPrompts.length > 1) ...[
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _activePromptIndex = (_activePromptIndex + 1) %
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
                            style: const TextStyle(
                              color: StoryJobTheme.textPrimary,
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
                        style: const TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.w800,
                          color: StoryJobTheme.textPrimary,
                          letterSpacing: 1.0,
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
                                  : StoryJobTheme.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isRecording
                                ? 'Aufnahme läuft...'
                                : (_secondsElapsed > 0
                                    ? 'Pausiert'
                                    : 'Bereit für deine Aufnahme (max. 60 Sek.)'),
                            style: const TextStyle(
                              color: StoryJobTheme.textSecondary,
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
                          height: 4.5,
                          child: LinearProgressIndicator(
                            value: progressRatio,
                            backgroundColor:
                                Colors.white.withValues(alpha: 0.08),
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
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: ShaderMask(
                          shaderCallback: (bounds) => StoryJobTheme
                              .soundWaveGradient
                              .createShader(bounds),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children:
                                List.generate(waveHeights.length, (index) {
                              final double baseHeight = waveHeights[index];
                              double currentHeight = baseHeight;

                              if (_isRecording) {
                                final waveFactor = math.sin(
                                  (_waveAnimController.value * 2 * math.pi) +
                                      (index * 0.5),
                                );
                                currentHeight = math.max(
                                  6.0,
                                  baseHeight + (waveFactor * 12.0),
                                );
                              }

                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 90),
                                width: 3.5,
                                height: currentHeight,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                decoration: BoxDecoration(
                                  color: _isRecording
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(2),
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
                            scale: _isRecording ? _pulseAnimation.value : 1.0,
                            child: GestureDetector(
                              onTap: _togglePauseRecording,
                              child: Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: StoryJobTheme.cardSurfaceElevated,
                                  border: Border.all(
                                    color: _isRecording
                                        ? const Color(0xFFEF4444)
                                            .withValues(alpha: 0.75)
                                        : accent.withValues(alpha: 0.55),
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
                            backgroundColor: StoryJobTheme.primaryViolet,
                            foregroundColor: Colors.white,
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
    );
  }
}