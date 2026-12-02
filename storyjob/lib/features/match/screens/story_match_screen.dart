// lib/features/match/screens/story_match_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/matching/dna_canon_integration.dart';
import 'package:storyjob/core/matching/dna_signal_model.dart';
import 'package:storyjob/core/matching/explainable_resonance_card.dart';
import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/services/audio_cache_service.dart';
import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/match/screens/match_screen.dart';
import 'package:storyjob/features/messages/screens/story_dialog_screen.dart';
import 'package:storyjob/features/teams/screens/company_public_profile_screen.dart';

typedef MatchItem = Map<String, dynamic>;

class StoryMatchScreen extends StatefulWidget {
  final int initialFilterIndex;
  final bool isteam;
  final VoidCallback? onOpenDna;

  const StoryMatchScreen({
    super.key,
    this.initialFilterIndex = 0,
    this.isteam = false,
    this.onOpenDna,
  });

  @override
  State<StoryMatchScreen> createState() => _StoryMatchScreenState();
}

class _StoryMatchScreenState extends State<StoryMatchScreen>
    with SingleTickerProviderStateMixin {
  late int _selectedFilterIndex;
  final Set<String> _savedMatchIds = <String>{};
  final SubtleConfettiController _confettiController =
      SubtleConfettiController();
  bool _hasCelebratedInitialEncounter = false;

  String? _playingMatchId;
  bool _isAudioLoading = false;
  late AnimationController _waveController;

  PartyDnaDeclaration _myDeclaration = const PartyDnaDeclaration(
    role: DnaPartyRole.talent,
    rawCoreValues: [],
    workStyleSignals: [],
    paceStructureAxis: 0.5,
    autonomyAxis: 0.5,
    collaborationFocusAxis: 0.5,
    learningPreferences: [],
    lateralEntryInterest: true,
    signalProvenances: [],
  );

  List<String> get _filters => widget.isteam
      ? const ['Für euer Team', 'Hohe Resonanz', 'Arbeitsweise', 'Region']
      : const ['Für dich', 'Hohe Resonanz', 'Arbeitsweise', 'Flexibel'];

  @override
  void initState() {
    super.initState();
    _selectedFilterIndex = widget.initialFilterIndex;
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _myDeclaration = PartyDnaDeclaration(
      role: widget.isteam ? DnaPartyRole.team : DnaPartyRole.talent,
      rawCoreValues: const [],
      workStyleSignals: const [],
      paceStructureAxis: 0.5,
      autonomyAxis: 0.5,
      collaborationFocusAxis: 0.5,
      learningPreferences: const [],
      lateralEntryInterest: true,
      signalProvenances: const [],
    );
    _loadOwnDnaDeclaration();
  }

  @override
  void dispose() {
    _waveController.dispose();
    AudioService.stopAudio();
    _confettiController.dispose();
    super.dispose();
  }

  bool _ensureAccountForDialog() {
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

  Future<void> _toggleMatchAudio(
      MatchItem match, StoryJobPalette palette) async {
    final matchId = (match['id'] as String?) ?? '';
    final audioUrl = ((match['audioUrl'] as String?) ?? '').trim();

    if (audioUrl.isEmpty) {
      _showCompletionFeedback(
        palette,
        'Für dieses Profil liegt aktuell noch kein Voice-Intro vor.',
      );
      return;
    }

    HapticFeedback.selectionClick();

    if (_playingMatchId == matchId) {
      await AudioService.stopAudio();
      _waveController.stop();
      if (mounted) {
        setState(() {
          _playingMatchId = null;
          _isAudioLoading = false;
        });
      }
      return;
    }

    setState(() {
      _playingMatchId = matchId;
      _isAudioLoading = true;
    });

    try {
      await AudioService.stopAudio();
      final cachedPath = await AudioCacheService.getOrFetchAudioPath(audioUrl);
      await AudioService.playAudio(cachedPath);
      if (mounted) {
        setState(() => _isAudioLoading = false);
        _waveController.repeat(reverse: true);
      }
    } catch (_) {
      _waveController.stop();
      if (mounted) {
        setState(() {
          _playingMatchId = null;
          _isAudioLoading = false;
        });
        _showCompletionFeedback(
          palette,
          'Audio-Vorschau konnte gerade nicht gestartet werden.',
        );
      }
    }
  }

  Future<void> _loadOwnDnaDeclaration() async {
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
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
      final interests = ((data['interests'] as List?) ?? const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();

      setState(() {
        _myDeclaration = PartyDnaDeclaration(
          role: widget.isteam ? DnaPartyRole.team : DnaPartyRole.talent,
          rawCoreValues: values.isNotEmpty ? values : interests,
          workStyleSignals: const [],
          paceStructureAxis:
              ((data['paceAxis'] as num?) ?? 50).toDouble() / 100.0,
          autonomyAxis:
              ((data['autonomyAxis'] as num?) ?? 50).toDouble() / 100.0,
          collaborationFocusAxis:
              ((data['collaborationAxis'] as num?) ?? 50).toDouble() / 100.0,
          learningPreferences: const [],
          growthInterests: interests,
          lateralEntryInterest: (data['welcomesCareerChangers'] as bool?) ??
              (data['isOpenForNewPaths'] as bool?) ??
              true,
          signalProvenances: [
            SignalProvenance(
              origin: widget.isteam
                  ? SignalOriginType.teamContextDefinition
                  : SignalOriginType.selfDeclaration,
              capturedAt: DateTime.now(),
            ),
          ],
        );
      });
    } catch (_) {}
  }

  List<MatchItem> _mapDocsToMatches(
     snap,
  ) {
    if (snap == null || snap.docs.isEmpty) return const [];

    return snap.docs.map((doc) {
      final data = doc.data();

      final values = ((data['values'] as List?) ??
              (data['teamValues'] as List?) ??
              const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
      final tags =
          ((data['tags'] as List?) ?? (data['interests'] as List?) ?? values)
              .map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .take(3)
              .toList();
      final benefits = ((data['benefits'] as List?) ??
              (data['workstyle'] as List?) ??
              const [])
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .take(3)
          .toList();

      final teamName = (data['teamName'] as String?) ??
          (data['organizationName'] as String?) ??
          (data['displayName'] as String?) ??
          (data['name'] as String?) ??
          (widget.isteam ? 'Profil' : 'Team');
      final roleTitle = (data['role'] as String?) ??
          (data['headline'] as String?) ??
          (data['impactVision'] as String?) ??
          (data['category'] as String?) ??
          'Zusammenarbeit & Alltag';
      final location = (data['location'] as String?) ??
          (data['region'] as String?) ??
          'Region';
      final rawScore = (data['score'] as num?)?.toInt();

      return <String, dynamic>{
        'id': doc.id,
        'companyId': (data['companyId'] as String?) ?? doc.id,
        'teamId': (data['teamId'] as String?) ?? doc.id,
        'team': teamName,
        'role': roleTitle,
        'location': location,
        'timeAgo': (data['timeAgo'] as String?) ?? 'Aktuell',
        'score': rawScore ?? 85,
        'matchScore': rawScore != null ? '$rawScore%' : 'Resonanz',
        'tags': tags,
        'resonanceReason': (data['resonanceReason'] as String?) ??
            (data['impactVision'] as String?) ??
            'Gemeinsame Ankerpunkte in Arbeitsweise und Zielen.',
        'resonancePillars': values.isNotEmpty ? values : tags,
        'benefits': benefits,
        'category': (data['category'] as String?) ?? 'arbeitsweise',
        'isRemote': (data['isRemote'] as bool?) ?? false,
        'saved': _savedMatchIds.contains(doc.id),
        'teamValues': values,
        'paceAxis': ((data['paceAxis'] as num?) ?? 50).toDouble() / 100.0,
        'autonomyAxis':
            ((data['autonomyAxis'] as num?) ?? 50).toDouble() / 100.0,
        'collaborationAxis':
            ((data['collaborationAxis'] as num?) ?? 50).toDouble() / 100.0,
        'audioUrl': (data['audioUrl'] as String?) ??
            (data['audioPitchUrl'] as String?) ??
            '',
        'cultureAudioSnippet': (data['cultureAudioSnippet'] as String?) ?? '',
        'cultureAudioDuration':
            (data['cultureAudioDuration'] as String?) ?? '0:35',
      };
    }).toList();
  }

  PartyDnaDeclaration _counterpartyDeclarationForMatch(MatchItem match) {
    final values = ((match['teamValues'] as List?) ?? const [])
        .map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();

    return PartyDnaDeclaration(
      role: widget.isteam ? DnaPartyRole.talent : DnaPartyRole.team,
      rawCoreValues: values,
      workStyleSignals: const [],
      paceStructureAxis: (match['paceAxis'] as double?) ?? 0.5,
      autonomyAxis: (match['autonomyAxis'] as double?) ?? 0.5,
      collaborationFocusAxis: (match['collaborationAxis'] as double?) ?? 0.5,
      learningPreferences: const [],
      lateralEntryInterest: true,
      signalProvenances: [
        SignalProvenance(
          origin: widget.isteam
              ? SignalOriginType.selfDeclaration
              : SignalOriginType.teamContextDefinition,
          capturedAt: DateTime.now(),
        ),
      ],
    );
  }

  ExplainableMatchSnapshot _snapshotForMatch(MatchItem match) {
    final counter = _counterpartyDeclarationForMatch(match);
    return widget.isteam
        ? DnaCanonIntegration.evaluateWithCanon(
            talent: counter,
            team: _myDeclaration,
          )
        : DnaCanonIntegration.evaluateWithCanon(
            talent: _myDeclaration,
            team: counter,
          );
  }

  void _showCompletionFeedback(StoryJobPalette palette, String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2200),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: palette.cardBorder,
              width: 0.8,
            ),
          ),
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: palette.cyanAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _triggerSuccessPulse(StoryJobPalette palette, String message) {
    _confettiController.celebrate(haptic: true);
    _showCompletionFeedback(palette, message);
  }

  List<MatchItem> _getFilteredMatches(List<MatchItem> source) {
    if (_selectedFilterIndex == 1) {
      return source.where((m) => ((m['score'] as int?) ?? 0) >= 85).toList();
    } else if (_selectedFilterIndex == 2) {
      return source.where((m) => m['category'] == 'arbeitsweise').toList();
    } else if (_selectedFilterIndex == 3) {
      if (widget.isteam) {
        return source
            .where((m) =>
                (m['location'] as String? ?? '')
                    .toLowerCase()
                    .contains('münchen') ||
                (m['tags'] as List<String>? ?? []).contains('Region'))
            .toList();
      }
      return source
          .where((m) =>
              (m['isRemote'] as bool? ?? false) ||
              (m['tags'] as List<String>? ?? []).contains('Flexibel'))
          .toList();
    }
    return source;
  }

  void _openDetail(MatchItem match, StoryJobPalette palette) {
    HapticFeedback.selectionClick();

    final snapshot = _snapshotForMatch(match);
    if (snapshot.encounterMoment.triggerSubtleConfetti) {
      _confettiController.celebrate(haptic: true);
    }

    final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    final String companyId = match['companyId'] as String? ?? '';
    final String teamId = match['teamId'] as String? ?? '';
    final String teamName = match['team'] as String? ?? 'Team';
    final String roleTitle = match['role'] as String? ?? 'Zusammenarbeit';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.backgroundBase,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          minChildSize: 0.50,
          builder: (_, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: palette.borderSubtle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ExplainableResonanceCard(
                    snapshot: snapshot,
                    partyDisplayName: teamName,
                    onUseMessageStarter: (starter) {
                      if (!_ensureAccountForDialog()) return;
                      Navigator.of(ctx).pop();
                      final cleanChatId =
                          'chat_${teamName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_')}';
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoryDialogScreen(
                            chatId: cleanChatId,
                            targetName: teamName,
                            roleContext: '$roleTitle · Impuls: $starter',
                            matchScore:
                                (match['matchScore'] as String?) ?? 'Resonanz',
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StoryMatchDetailScreen(
                              matchData: match,
                            ),
                          ),
                        );
                      },
                      icon: Icon(
                        Icons.tune_rounded,
                        color: palette.primaryViolet,
                        size: 18,
                      ),
                      label: Text(
                        'Angaben & Audio ansehen',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: palette.primaryViolet.withValues(alpha: 0.45),
                          width: 0.9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                    ),
                  ),
                  if (!widget.isteam && companyId.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => CompanyPublicProfileScreen(
                                companyId: companyId,
                                teamId: teamId,
                                talentUid: currentUserId,
                              ),
                            ),
                          );
                        },
                        icon: Icon(
                          Icons.storefront_outlined,
                          color: palette.cyanAccent,
                          size: 18,
                        ),
                        label: Text(
                          'Team-Profil öffnen',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: palette.cyanAccent.withValues(alpha: 0.4),
                            width: 0.9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAudioWaveStage(MatchItem audioMatch, StoryJobPalette palette) {
    final matchId = (audioMatch['id'] as String?) ?? '';
    final isPlaying = _playingMatchId == matchId && !_isAudioLoading;
    final isLoading = _playingMatchId == matchId && _isAudioLoading;
    final accent = widget.isteam ? palette.primaryViolet : palette.cyanAccent;
    final name = (audioMatch['team'] as String?) ?? 'Profil';
    final role = (audioMatch['role'] as String?) ?? 'Voice-Intro';
    final duration = (audioMatch['cultureAudioDuration'] as String?) ?? '0:35';
    final isBrightAccent = accent.computeLuminance() > 0.45;
    final iconFg = isBrightAccent ? const Color(0xFF0A0B10) : Colors.white;

    return GlassCard(
      borderRadius: 22,
      borderGradient: StoryJobTheme.dnaCardBorder,
      hasNeonGlow: false,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.graphic_eq_rounded, color: accent, size: 16),
              const SizedBox(width: 8),
              Text(
                widget.isteam ? 'PROFIL-STIMME HÖREN' : 'TEAM-STIMME HÖREN',
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  duration,
                  style: TextStyle(
                    color: accent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '$name · $role',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () => _toggleMatchAudio(audioMatch, palette),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isPlaying
                    ? accent.withValues(alpha: 0.12)
                    : palette.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isPlaying
                      ? accent.withValues(alpha: 0.45)
                      : palette.cardBorder,
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                    ),
                    child: isLoading
                        ? Padding(
                            padding: const EdgeInsets.all(10),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: iconFg,
                            ),
                          )
                        : Icon(
                            isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: iconFg,
                            size: 21,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _waveController,
                      builder: (context, _) {
                        return ShaderMask(
                          shaderCallback: (bounds) => StoryJobTheme
                              .soundWaveGradient
                              .createShader(bounds),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: List.generate(26, (i) {
                              const heights = [
                                8,
                                14,
                                22,
                                12,
                                26,
                                18,
                                28,
                                20,
                                12,
                                26,
                                18,
                                10,
                                24,
                                14,
                                28,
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
                              final double base =
                                  heights[i % heights.length].toDouble();
                              final double dynamicFactor = isPlaying
                                  ? (0.65 +
                                      0.35 *
                                          ((i + (_waveController.value * 10))
                                                  .round() %
                                              3 /
                                              2))
                                  : 0.62;
                              return Container(
                                width: 2.5,
                                height: base * dynamicFactor,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              );
                            }),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineCardWave(MatchItem match, StoryJobPalette palette) {
    final audioUrl = ((match['audioUrl'] as String?) ?? '').trim();
    if (audioUrl.isEmpty) return const SizedBox.shrink();

    final matchId = (match['id'] as String?) ?? '';
    final isPlaying = _playingMatchId == matchId && !_isAudioLoading;
    final accent = widget.isteam ? palette.primaryViolet : palette.cyanAccent;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: InkWell(
        onTap: () => _toggleMatchAudio(match, palette),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isPlaying
                ? accent.withValues(alpha: 0.12)
                : palette.cardSurfaceElevated,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPlaying
                  ? accent.withValues(alpha: 0.42)
                  : palette.cardBorder,
              width: 0.8,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isPlaying
                    ? Icons.pause_circle_filled_rounded
                    : Icons.play_circle_fill_rounded,
                color: accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ShaderMask(
                  shaderCallback: (bounds) =>
                      StoryJobTheme.soundWaveGradient.createShader(bounds),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(18, (i) {
                      const h = [6, 12, 16, 10, 18, 12, 8, 16, 12, 10, 14, 8];
                      return Container(
                        width: 2.2,
                        height: (h[i % h.length] * (isPlaying ? 1.0 : 0.7))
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
              const SizedBox(width: 8),
              Text(
                (match['cultureAudioDuration'] as String?) ?? '0:35',
                style: TextStyle(
                  color: palette.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScoreMeter(int score, StoryJobPalette palette) {
    final normalized = (score.clamp(0, 100)) / 100.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Resonanz-Linie',
              style: TextStyle(
                color: palette.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '$score %',
              style: TextStyle(
                color: palette.cyanAccent,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: normalized,
            minHeight: 5,
            backgroundColor: palette.borderSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(palette.cyanAccent),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final screenTitle = widget.isteam ? 'Team-Resonanz' : 'Resonanz';
        final dnaChipLabel = widget.isteam ? 'Team-DNA' : 'DNA';
        final sourceCollection =
            widget.isteam ? 'story_identities' : 'team_dnas';
        final isBrightCyan = palette.cyanAccent.computeLuminance() > 0.45;
        final ctaFg = isBrightCyan ? const Color(0xFF0A0B10) : Colors.white;
        final orbColor =
            widget.isteam ? palette.primaryViolet : palette.cyanAccent;

        return SubtleConfettiOverlay(
          controller: _confettiController,
          child: Scaffold(
            backgroundColor: palette.backgroundBase,
            body: Stack(
              children: [
                Positioned(
                  top: -75,
                  right: -50,
                  child: GlowOrb(
                    color: orbColor,
                    size: 220,
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 780),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  screenTitle,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: palette.textPrimary,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Semantics(
                                  label: '$dnaChipLabel öffnen',
                                  button: true,
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      widget.onOpenDna?.call();
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            palette.primaryViolet
                                                .withValues(alpha: 0.22),
                                            palette.cyanAccent
                                                .withValues(alpha: 0.12),
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: palette.primaryViolet
                                              .withValues(alpha: 0.42),
                                          width: 0.9,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.fingerprint_rounded,
                                            color: palette.cyanAccent,
                                            size: 15,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            dnaChipLabel,
                                            style: TextStyle(
                                              color: palette.textPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: palette.cardBorder,
                                  width: 0.8,
                                ),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceAround,
                              children: List.generate(_filters.length, (index) {
                                final isSelected =
                                    _selectedFilterIndex == index;
                                return Semantics(
                                  label: 'Filter ${_filters[index]}',
                                  selected: isSelected,
                                  button: true,
                                  child: GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      setState(
                                          () => _selectedFilterIndex = index);
                                    },
                                    behavior: HitTestBehavior.opaque,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 12,
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          bottom: BorderSide(
                                            color: isSelected
                                                ? palette.cyanAccent
                                                : Colors.transparent,
                                            width: 2.0,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        _filters[index],
                                        style: TextStyle(
                                          color: isSelected
                                              ? palette.cyanAccent
                                              : palette.textSecondary,
                                          fontSize: 13,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w400,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ),
                          Expanded(
                            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                                  stream: FirebaseFirestore.instance
                                      .collection(sourceCollection)
                                      .limit(30)
                                      .snapshots(),
                                  builder: (context, snapshot) {
                                    if (snapshot.connectionState ==
                                            ConnectionState.waiting &&
                                        !snapshot.hasData) {
                                      return Center(
                                        child: CircularProgressIndicator(
                                          color: palette.cyanAccent,
                                          strokeWidth: 2,
                                        ),
                                      );
                                    }

                                    final mapped =
                                        _mapDocsToMatches(snapshot.data);
                                    final filteredMatches =
                                        _getFilteredMatches(mapped);

                                    if (filteredMatches.isEmpty) {
                                      return _buildEmptyState(palette);
                                    }

                                    final featuredMatch = filteredMatches.first;
                                    final featuredSnapshot =
                                        _snapshotForMatch(featuredMatch);

                                    MatchItem? firstAudioMatch;
                                    for (final m in filteredMatches) {
                                      if (((m['audioUrl'] as String?) ?? '')
                                          .trim()
                                          .isNotEmpty) {
                                        firstAudioMatch = m;
                                        break;
                                      }
                                    }

                                    if (!_hasCelebratedInitialEncounter &&
                                        featuredSnapshot.encounterMoment
                                            .triggerSubtleConfetti) {
                                      _hasCelebratedInitialEncounter = true;
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                        if (mounted) {
                                          _confettiController.celebrate(
                                              haptic: true);
                                        }
                                      });
                                    }

                                    final extraHeaderCount =
                                        firstAudioMatch != null ? 2 : 1;

                                    return ListView.separated(
                                      physics: const ClampingScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(
                                          16, 14, 16, 120),
                                      itemCount: filteredMatches.length +
                                          extraHeaderCount,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 14),
                                      itemBuilder: (context, index) {
                                        if (index == 0) {
                                          return ExplainableResonanceCard(
                                            snapshot: featuredSnapshot,
                                            partyDisplayName:
                                                featuredMatch['team'] as String,
                                            onUseMessageStarter: (starter) {
                                              if (!_ensureAccountForDialog()) {
                                                return;
                                              }
                                              _triggerSuccessPulse(
                                                palette,
                                                'Gesprächsimpuls übernommen.',
                                              );
                                              final teamName =
                                                  featuredMatch['team']
                                                      as String;
                                              final cleanChatId =
                                                  'chat_${teamName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_')}';
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) =>
                                                      StoryDialogScreen(
                                                    chatId: cleanChatId,
                                                    targetName: teamName,
                                                    roleContext:
                                                        '${featuredMatch['role']} · $starter',
                                                    matchScore: (featuredMatch[
                                                                'matchScore']
                                                            as String?) ??
                                                        'Resonanz',
                                                  ),
                                                ),
                                              );
                                            },
                                            onOpenFullDetails: () =>
                                                _openDetail(
                                                    featuredMatch, palette),
                                          );
                                        }

                                        if (firstAudioMatch != null &&
                                            index == 1) {
                                          return _buildAudioWaveStage(
                                              firstAudioMatch, palette);
                                        }

                                        final match = filteredMatches[
                                            index - extraHeaderCount];
                                        final matchId =
                                            (match['id'] as String?) ??
                                                '$index';
                                        final matchSnapshot =
                                            _snapshotForMatch(match);
                                        final int score =
                                            (match['score'] as int?) ?? 0;
                                        final bool isSaved =
                                            _savedMatchIds.contains(matchId);
                                        final List<String> tags =
                                            (match['tags'] as List<String>?) ??
                                                const [];
                                        final String teamName =
                                            (match['team'] as String?) ??
                                                'Team';

                                        return InkWell(
                                          onTap: () =>
                                              _openDetail(match, palette),
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          child: Container(
                                            padding: const EdgeInsets.all(16),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: [
                                                  palette.surfaceElevated
                                                      .withValues(alpha: 0.94),
                                                  palette.surfaceStandard
                                                      .withValues(alpha: 0.92),
                                                ],
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                color: palette.borderSubtle,
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            teamName,
                                                            style: TextStyle(
                                                              color: palette
                                                                  .primaryViolet,
                                                              fontSize: 12.5,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 3),
                                                          Text(
                                                            (match['role']
                                                                    as String?) ??
                                                                'Zusammenarbeit',
                                                            style: TextStyle(
                                                              color: palette
                                                                  .textPrimary,
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              height: 1.25,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 3),
                                                          Text(
                                                            (match['location']
                                                                    as String?) ??
                                                                'Region',
                                                            style: TextStyle(
                                                              color: palette
                                                                  .textSecondary,
                                                              fontSize: 11.5,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                    Semantics(
                                                      label: isSaved
                                                          ? 'Aus Merkliste entfernen'
                                                          : 'Merken',
                                                      button: true,
                                                      child: IconButton(
                                                        onPressed: () {
                                                          setState(() {
                                                            if (isSaved) {
                                                              _savedMatchIds
                                                                  .remove(
                                                                      matchId);
                                                            } else {
                                                              _savedMatchIds
                                                                  .add(matchId);
                                                            }
                                                          });
                                                          if (!isSaved) {
                                                            _triggerSuccessPulse(
                                                              palette,
                                                              '$teamName gemerkt.',
                                                            );
                                                          } else {
                                                            HapticFeedback
                                                                .selectionClick();
                                                          }
                                                        },
                                                        icon: Icon(
                                                          isSaved
                                                              ? Icons
                                                                  .bookmark_rounded
                                                              : Icons
                                                                  .bookmark_border_rounded,
                                                          color: isSaved
                                                              ? palette
                                                                  .amberEnergy
                                                              : palette
                                                                  .textMuted,
                                                          size: 22,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 12),
                                                _buildScoreMeter(
                                                    score, palette),
                                                _buildInlineCardWave(
                                                    match, palette),
                                                if (tags.isNotEmpty) ...[
                                                  const SizedBox(height: 10),
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    children: tags.map((tag) {
                                                      return Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 8,
                                                          vertical: 3,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: palette
                                                              .surfaceElevated,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                        ),
                                                        child: Text(
                                                          tag,
                                                          style: TextStyle(
                                                            color: palette
                                                                .textSecondary,
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                      );
                                                    }).toList(),
                                                  ),
                                                ],
                                                const SizedBox(height: 10),
                                                Text(
                                                  matchSnapshot
                                                      .explainableSummary,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color:
                                                        palette.textSecondary,
                                                    fontSize: 12,
                                                    height: 1.35,
                                                  ),
                                                ),
                                                const SizedBox(height: 14),
                                                Semantics(
                                                  label:
                                                      'Einblick zu $teamName öffnen',
                                                  button: true,
                                                  child: SizedBox(
                                                    width: double.infinity,
                                                    height: 42,
                                                    child: ElevatedButton.icon(
                                                      onPressed: () =>
                                                          _openDetail(
                                                              match, palette),
                                                      icon: const Icon(
                                                        Icons
                                                            .chat_bubble_outline_rounded,
                                                        size: 15,
                                                      ),
                                                      label: const Text(
                                                        'Einblick öffnen',
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 13.5,
                                                        ),
                                                      ),
                                                      style: ElevatedButton
                                                          .styleFrom(
                                                        backgroundColor:
                                                            palette.cyanAccent,
                                                        foregroundColor: ctaFg,
                                                        elevation: 0,
                                                        shape:
                                                            RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(21),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(StoryJobPalette palette) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.tune_rounded,
              size: 40,
              color: palette.cyanAccent,
            ),
            const SizedBox(height: 14),
            Text(
              widget.isteam
                  ? 'Noch keine passenden Profile in dieser Ansicht'
                  : 'Noch keine passenden Teams in dieser Ansicht',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Passe die DNA an oder wechsle den Filter, sobald neue Profile aktiv sind.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
