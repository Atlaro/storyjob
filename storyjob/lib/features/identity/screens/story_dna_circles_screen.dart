// lib/features/identity/screens/story_dna_circles_screen.dart
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/story_level_tracker_widget.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';
import 'package:storyjob/features/record/screens/story_recording_screen.dart';

class StoryDnaCirclesScreen extends StatefulWidget {
  final VoidCallback? onOpenMatches;
  final bool isteam;

  const StoryDnaCirclesScreen({
    super.key,
    this.onOpenMatches,
    this.isteam = false,
  });

  @override
  State<StoryDnaCirclesScreen> createState() => _StoryDnaCirclesScreenState();
}

class _StoryDnaCirclesScreenState extends State<StoryDnaCirclesScreen>
    with SingleTickerProviderStateMixin {
  final StoryIdentityService _identityService = StoryIdentityService();
  bool _isPlayingAudioDna = false;
  bool _isLoading = true;
  bool _showDnaDetails = false;
  late StoryIdentity _identity;

  late final AnimationController _radarController;

  final StoryIdentity _fallbackIdentity = const StoryIdentity(
    interests: [
      'Ehrenamt & Hilfsorganisation',
      'Handwerk & Bauen',
      'Coding & Systeme',
    ],
    values: [
      'Augenhöhe',
      'Eigenverantwortung',
      'Verlässlichkeit',
      'Hands-on-Mentalität',
    ],
    goals: [
      'Etwas Sinnvolles bewegen',
      'Projekte mit echter Wirkung leiten',
    ],
    workstyle: [
      'Hands-on anpacken',
      'Autonom tüfteln',
      'Im Team auf Augenhöhe',
    ],
    motivators: [
      'Sinnstiftende Aufgaben',
      'Miteinander auf Augenhöhe',
      'Werte-Einklang',
    ],
    strengths: [
      'Analytisches Denken',
      'Einsatzbereitschaft',
      'Kommunikation',
    ],
    communities: [
      'Ehrenamt & Katastrophenschutz',
      'Regionale Macher',
    ],
    learningInterests: [
      'Zukunftstechnologien',
      'Praxis-Führung',
    ],
    impactVision: 'Arbeit, Menschlichkeit und echte Werte im Einklang gestalten.',
  );

  final _resonanceCircles = [
    {
      'title': 'Nachhaltigkeit & Energie',
      'tag': '🌱',
      'reason': 'Werte, Wirkung & nachhaltiges Handeln',
      'joined': true,
      'color': StoryJobTheme.emeraldGreen,
    },
    {
      'title': 'Ehrenamt, Einsatz & Vereine',
      'tag': '🚒',
      'reason': 'Verlässlichkeit, Schutz & Zusammenhalt',
      'joined': true,
      'color': StoryJobTheme.champagneGold,
    },
    {
      'title': 'Zukunftstechnologie & Handwerk',
      'tag': '⚡',
      'reason': 'Praxis, Technik & Weiterentwicklung',
      'joined': false,
      'color': StoryJobTheme.cyanAccent,
    },
    {
      'title': 'Regionale Initiativen & Macher',
      'tag': '🏡',
      'reason': 'Lokale Verwurzelung & gemeinsame Projekte',
      'joined': false,
      'color': StoryJobTheme.primaryViolet,
    },
  ];

  @override
  void initState() {
    super.initState();
    _identity = _fallbackIdentity;

    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat();

    _loadUserIdentity();
  }

  @override
  void dispose() {
    _radarController.dispose();
    if (_isPlayingAudioDna) {
      AudioService.stopAudio();
    }
    super.dispose();
  }

  Future<void> _loadUserIdentity() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final loaded = await _identityService.loadIdentity(uid);
      if (loaded != null && mounted) {
        setState(() {
          _identity = loaded;
        });
      }
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAudioDna() async {
    HapticFeedback.selectionClick();
    if (_isPlayingAudioDna) {
      await AudioService.stopAudio();
      if (mounted) setState(() => _isPlayingAudioDna = false);
      return;
    }

    await AudioService.stopAudio();
    if (mounted) setState(() => _isPlayingAudioDna = true);

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Audio-Impuls aktiv – nimm bei Bedarf deine eigene Stimme auf.',
          style: TextStyle(
            color: StoryJobTheme.textPrimary,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        backgroundColor: StoryJobTheme.cardSurfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: StoryJobTheme.cardBorder, width: 0.8),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _shareStoryResume() {
    HapticFeedback.selectionClick();
    final user = FirebaseAuth.instance.currentUser;
    final handle = user?.displayName != null && user!.displayName!.isNotEmpty
        ? user.displayName!.toLowerCase().replaceAll(' ', '')
        : (widget.isteam ? 'team' : 'macher');

    Clipboard.setData(ClipboardData(text: 'https://storyjob.de/@$handle'));

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Profil-Link kopiert: storyjob.de/@$handle',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: StoryJobTheme.textPrimary,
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
  }

  Future<void> _toggleTagInList(
    List<String> currentList,
    String tag,
    void Function(List<String>) onUpdate,
  ) async {
    HapticFeedback.selectionClick();
    final updated = List<String>.from(currentList);
    if (updated.contains(tag)) {
      if (updated.length > 1) {
        updated.remove(tag);
      }
    } else {
      updated.add(tag);
    }
    onUpdate(updated);

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      await _identityService.saveIdentity(uid, _identity);
    }
  }

  void _showAddCustomTagSheet() {
    HapticFeedback.selectionClick();
    final controller = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: StoryJobTheme.cardSurfaceElevated,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            18,
            22,
            MediaQuery.of(ctx).viewInsets.bottom + 26,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 34,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.isteam
                    ? 'Eigenen Kultur-Anker ergänzen'
                    : 'Eigenen Werte-Anker ergänzen',
                style: const TextStyle(
                  color: StoryJobTheme.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.isteam
                    ? 'Ergänzt, was euer Team als Gruppe oder Unternehmen trägt.'
                    : 'Benenne eine Facette, die dich als Einzelperson ausmacht.',
                style: const TextStyle(
                  color: StoryJobTheme.textSecondary,
                  fontSize: 12.5,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autofocus: true,
                style: const TextStyle(color: StoryJobTheme.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Z. B. Krisenfestigkeit',
                  hintStyle: const TextStyle(color: StoryJobTheme.textMuted),
                  filled: true,
                  fillColor: StoryJobTheme.cardSurface,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: StoryJobTheme.cardBorder,
                      width: 0.8,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                      color: StoryJobTheme.cyanAccent.withValues(alpha: 0.7),
                      width: 1.0,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () {
                    final text = controller.text.trim();
                    if (text.isNotEmpty) {
                      _toggleTagInList(_identity.values, text, (vals) {
                        setState(() => _identity = _identity.copyWith(values: vals));
                      });
                      Navigator.pop(ctx);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: StoryJobTheme.primaryViolet,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Anker sichern',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() => controller.dispose());
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: StoryJobTheme.backgroundBase,
        body: Center(
          child: CircularProgressIndicator(
            color: StoryJobTheme.cyanAccent,
            strokeWidth: 2,
          ),
        ),
      );
    }

    final completeness = _identity.completenessPercent;

    final radarTitle = widget.isteam ? 'Team-Kultur-Radar' : 'Stärken-DNA-Radar';
    final chip1 = widget.isteam ? 'Zusammenhalt' : 'Verlässlichkeit';
    final chip2 = widget.isteam ? 'Praxis & Wirkung' : 'Eigenverantwortung';
    final toggleLabelLeft = widget.isteam ? 'Team-Stimme' : 'Audio-Impuls';
    final toggleLabelRight = widget.isteam ? 'Kultur-Facetten' : 'DNA-Facetten';

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundBase,
      body: SafeArea(
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18.0, 14.0, 18.0, 110.0),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: StoryJobTheme.textPrimary,
                        size: 18,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: StoryJobTheme.cardSurfaceElevated,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: StoryJobTheme.cardBorder,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.isteam
                                ? Icons.groups_outlined
                                : Icons.fingerprint_rounded,
                            color: widget.isteam
                                ? StoryJobTheme.primaryViolet
                                : StoryJobTheme.cyanAccent,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            radarTitle,
                            style: const TextStyle(
                              color: StoryJobTheme.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: _shareStoryResume,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: StoryJobTheme.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: StoryJobTheme.cardBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(
                          Icons.share_outlined,
                          color: StoryJobTheme.cyanAccent,
                          size: 15,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Teilen',
                          style: TextStyle(
                            color: StoryJobTheme.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedBuilder(
                      animation: _radarController,
                      builder: (context, child) {
                        return CustomPaint(
                          size: const Size(300, 300),
                          painter: _RadarCirclesPainter(
                            rotationAngle: _radarController.value * 2 * math.pi,
                            isTeam: widget.isteam,
                          ),
                        );
                      },
                    ),
                    Positioned(
                      top: 126,
                      right: 26,
                      child: _buildRadarTag(chip1, StoryJobTheme.cyanAccent),
                    ),
                    Positioned(
                      bottom: 88,
                      left: 20,
                      child: _buildRadarTag(chip2, StoryJobTheme.primaryViolet),
                    ),
                    Positioned(
                      bottom: 52,
                      right: 36,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: StoryJobTheme.cardSurfaceElevated,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: StoryJobTheme.cardBorder,
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Resonanz',
                              style: TextStyle(
                                color: StoryJobTheme.cyanAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            CustomPaint(
                              size: const Size(54, 14),
                              painter: _MiniSineWavePainter(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              borderRadius: 22,
              borderGradient: StoryJobTheme.dnaCardBorder,
              hasNeonGlow: false,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.isteam ? 'Team-Audio-Impuls' : 'Stimmen-Profil',
                        style: const TextStyle(
                          color: StoryJobTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: const Icon(
                          Icons.mic_none_rounded,
                          color: StoryJobTheme.textSecondary,
                          size: 19,
                        ),
                        tooltip: 'Neu aufnehmen',
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const StoryRecordingScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        StoryJobTheme.soundWaveGradient.createShader(bounds),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(24, (i) {
                        const h = [
                          6, 12, 18, 28, 14, 22, 34, 18, 24, 12, 16, 26,
                          32, 18, 10, 22, 14, 18, 24, 12, 8, 14, 10, 6,
                        ];
                        return Container(
                          width: 2.5,
                          height: h[i % h.length].toDouble(),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '30 s',
                        style: TextStyle(
                          color: StoryJobTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                      GestureDetector(
                        onTap: _toggleAudioDna,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isPlayingAudioDna
                                ? StoryJobTheme.cyanAccent.withValues(alpha: 0.22)
                                : StoryJobTheme.cyanAccent.withValues(alpha: 0.12),
                            border: Border.all(
                              color: StoryJobTheme.cyanAccent.withValues(alpha: 0.45),
                              width: 0.9,
                            ),
                          ),
                          child: Icon(
                            _isPlayingAudioDna
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: StoryJobTheme.cyanAccent,
                            size: 21,
                          ),
                        ),
                      ),
                      const Text(
                        '30 s',
                        style: TextStyle(
                          color: StoryJobTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.graphic_eq_rounded,
                      color: StoryJobTheme.cyanAccent,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      toggleLabelLeft,
                      style: TextStyle(
                        color: !_showDnaDetails
                            ? StoryJobTheme.textPrimary
                            : StoryJobTheme.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                Switch.adaptive(
                  value: _showDnaDetails,
                  activeThumbColor: StoryJobTheme.primaryViolet,
                  activeTrackColor:
                      StoryJobTheme.primaryViolet.withValues(alpha: 0.30),
                  inactiveThumbColor: StoryJobTheme.cyanAccent,
                  inactiveTrackColor:
                      StoryJobTheme.cyanAccent.withValues(alpha: 0.22),
                  onChanged: (val) {
                    HapticFeedback.selectionClick();
                    setState(() => _showDnaDetails = val);
                  },
                ),
                const SizedBox(width: 12),
                Text(
                  toggleLabelRight,
                  style: TextStyle(
                    color: _showDnaDetails
                        ? StoryJobTheme.textPrimary
                        : StoryJobTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (_showDnaDetails) ...[
              StoryLevelTrackerWidget(
                dnaCompleteness: completeness,
                storiesRecorded: _identity.interests.length,
                activeValuesCount: _identity.values.length,
                onDeepenStory: _showAddCustomTagSheet,
              ),
              const SizedBox(height: 18),
              _buildInteractivePillSection(
                title: widget.isteam
                    ? 'Team-Kultur & Haltung'
                    : 'Werte & menschliche Haltung',
                subtitle: widget.isteam
                    ? 'Wofür steht euer Team im Alltag?'
                    : 'Wonach entscheidest und handelst du als Einzelperson?',
                accentColor: StoryJobTheme.primaryViolet,
                currentItems: _identity.values,
                suggestions: const [
                  'Augenhöhe',
                  'Eigenverantwortung',
                  'Verlässlichkeit',
                  'Hands-on-Mentalität',
                  'Fehlerkultur',
                  'Transparenz',
                  'Echtheit',
                  'Krisenfestigkeit',
                ],
                onToggle: (tag) =>
                    _toggleTagInList(_identity.values, tag, (list) {
                  setState(() => _identity = _identity.copyWith(values: list));
                }),
                onAddCustom: _showAddCustomTagSheet,
              ),
              const SizedBox(height: 18),
              _buildInteractivePillSection(
                title: widget.isteam
                    ? 'Schwerpunkte & Zusammenarbeit'
                    : 'Echte Leidenschaften & Machen',
                subtitle: widget.isteam
                    ? 'Welche Themen & Aufgaben prägen eure Gruppe?'
                    : 'Wo brennt dein Feuer abseits von Zertifikaten?',
                accentColor: StoryJobTheme.cyanAccent,
                currentItems: _identity.interests,
                suggestions: const [
                  'Ehrenamt & Hilfsorganisation',
                  'Handwerk & Bauen',
                  'Coding & Systeme',
                  'Erneuerbare Energien',
                  'Teamführung im Verein',
                  'Kreatives Schaffen',
                  'Ausdauersport',
                  'Regionale Macher',
                ],
                onToggle: (tag) =>
                    _toggleTagInList(_identity.interests, tag, (list) {
                  setState(
                      () => _identity = _identity.copyWith(interests: list));
                }),
              ),
              const SizedBox(height: 18),
              _buildInteractivePillSection(
                title: 'Arbeitsstil & Wirkungsweise',
                subtitle: widget.isteam
                    ? 'Wie arbeitet ihr gemeinsam und trefft Entscheidungen?'
                    : 'In welchem Umfeld entfaltest du deine volle Energie?',
                accentColor: StoryJobTheme.champagneGold,
                currentItems: _identity.workstyle,
                suggestions: const [
                  'Hands-on anpacken',
                  'Autonom tüfteln',
                  'Im Team auf Augenhöhe',
                  'Flexible Arbeitsweise',
                  'Struktur schaffen',
                  'Verantwortung übernehmen',
                ],
                onToggle: (tag) =>
                    _toggleTagInList(_identity.workstyle, tag, (list) {
                  setState(
                      () => _identity = _identity.copyWith(workstyle: list));
                }),
              ),
              const SizedBox(height: 22),
              _buildSectionLabel('Resonanz-Kreise'),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: StoryJobTheme.cardSurfaceElevated,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: StoryJobTheme.cardBorder,
                    width: 0.8,
                  ),
                ),
                child: Column(
                  children: List.generate(_resonanceCircles.length, (index) {
                    final circle = _resonanceCircles[index];
                    final bool isJoined = circle['joined'] as bool;
                    final Color circleColor =
                        circle['color'] as Color? ?? StoryJobTheme.cyanAccent;
                    final bool isLast = index == _resonanceCircles.length - 1;

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              Text(
                                circle['tag'] as String,
                                style: const TextStyle(fontSize: 19),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      circle['title'] as String,
                                      style: const TextStyle(
                                        color: StoryJobTheme.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      circle['reason'] as String,
                                      style: const TextStyle(
                                        color: StoryJobTheme.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    circle['joined'] = !isJoined;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isJoined
                                        ? circleColor.withValues(alpha: 0.14)
                                        : StoryJobTheme.backgroundBase,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isJoined
                                          ? circleColor.withValues(alpha: 0.45)
                                          : StoryJobTheme.cardBorder,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    isJoined ? 'Aktiv' : 'Verbinden',
                                    style: TextStyle(
                                      color: isJoined
                                          ? circleColor
                                          : StoryJobTheme.textSecondary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isLast)
                          const Divider(
                            height: 1,
                            thickness: 0.8,
                            indent: 16,
                            endIndent: 16,
                            color: StoryJobTheme.cardBorder,
                          ),
                      ],
                    );
                  }),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRadarTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: StoryJobTheme.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: 0.9,
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: StoryJobTheme.textPrimary,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: StoryJobTheme.textSecondary,
        fontWeight: FontWeight.w600,
        fontSize: 13,
        letterSpacing: 0.2,
      ),
    );
  }

  Widget _buildInteractivePillSection({
    required String title,
    required String subtitle,
    required Color accentColor,
    required List<String> currentItems,
    required List<String> suggestions,
    required void Function(String) onToggle,
    VoidCallback? onAddCustom,
  }) {
    final allChips = {...currentItems, ...suggestions}.toList();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: StoryJobTheme.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: StoryJobTheme.cardBorder,
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: StoryJobTheme.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              color: StoryJobTheme.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ...allChips.map((chip) {
                final isSelected = currentItems.contains(chip);
                return GestureDetector(
                  onTap: () => onToggle(chip),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? accentColor.withValues(alpha: 0.16)
                          : StoryJobTheme.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? accentColor.withValues(alpha: 0.50)
                            : StoryJobTheme.cardBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (isSelected) ...[
                          Icon(Icons.check_rounded, size: 13, color: accentColor),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          chip,
                          style: TextStyle(
                            color: isSelected
                                ? StoryJobTheme.textPrimary
                                : StoryJobTheme.textSecondary,
                            fontSize: 12,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              if (onAddCustom != null)
                GestureDetector(
                  onTap: onAddCustom,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: StoryJobTheme.cardSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: StoryJobTheme.cardBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 14, color: accentColor),
                        const SizedBox(width: 4),
                        Text(
                          'Eigener Anker',
                          style: TextStyle(
                            color: accentColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadarCirclesPainter extends CustomPainter {
  final double rotationAngle;
  final bool isTeam;

  _RadarCirclesPainter({
    required this.rotationAngle,
    required this.isTeam,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final linePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    canvas.drawCircle(center, 55, linePaint);
    canvas.drawCircle(center, 95, linePaint);
    canvas.drawCircle(center, 132, linePaint);

    final ringPaint = Paint()
      ..shader = SweepGradient(
        colors: [
          isTeam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent,
          StoryJobTheme.primaryViolet.withValues(alpha: 0.45),
          StoryJobTheme.cyanAccent.withValues(alpha: 0.45),
          isTeam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent,
        ],
        transform: GradientRotation(rotationAngle),
      ).createShader(Rect.fromCircle(center: center, radius: 132))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    canvas.drawCircle(center, 132, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _RadarCirclesPainter oldDelegate) =>
      oldDelegate.rotationAngle != rotationAngle ||
      oldDelegate.isTeam != isTeam;
}

class _MiniSineWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = StoryJobTheme.cyanAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(0, size.height / 2);
    for (double x = 0; x <= size.width; x += 1) {
      final y = size.height / 2 + math.sin(x * 0.28) * (size.height / 2.4);
      path.lineTo(x, y);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}