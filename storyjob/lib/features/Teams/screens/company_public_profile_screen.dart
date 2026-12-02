// lib/features/Teams/screens/company_public_profile_screen.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'package:storyjob/core/matching/dna_canon_integration.dart';
import 'package:storyjob/core/matching/dna_signal_model.dart';
import 'package:storyjob/core/matching/explainable_resonance_card.dart';
import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/services/story_symbiosis_service.dart';
import 'package:storyjob/core/services/story_symbiosis_telemetry.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/values/story_values_canon.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';

class CompanyPublicProfileScreen extends StatefulWidget {
  final String companyId;
  final String teamId;
  final String talentUid;

  const CompanyPublicProfileScreen({
    super.key,
    required this.companyId,
    required this.teamId,
    required this.talentUid,
  });

  @override
  State<CompanyPublicProfileScreen> createState() =>
      _CompanyPublicProfileScreenState();
}

class _CompanyPublicProfileScreenState
    extends State<CompanyPublicProfileScreen> {
  bool _isSending = false;
  bool _hasRequested = false;
  bool _hasCelebratedProfileEncounter = false;

  final SubtleConfettiController _confettiController =
      SubtleConfettiController();

  VideoPlayerController? _videoController;
  Future<void>? _videoInitFuture;
  String? _activeVideoUrl;

  @override
  void dispose() {
    _confettiController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  bool _ensureAccountForContact() {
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

  void _showSubtleFeedback(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final palette = StoryJobPalette.resolve(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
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
        ),
      );
  }

  void _triggerCompletionCelebration(String message) {
    _confettiController.celebrate(haptic: true);
    _showSubtleFeedback(message);
  }

  void _maybeCelebrateEncounter(ExplainableMatchSnapshot snapshot) {
    if (_hasCelebratedProfileEncounter) return;
    if (!snapshot.encounterMoment.triggerSubtleConfetti) return;
    _hasCelebratedProfileEncounter = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _confettiController.celebrate(haptic: true);
      _showSubtleFeedback(snapshot.encounterMoment.feedbackToast);
    });
  }

  ExplainableMatchSnapshot _buildResonanceSnapshot({
    required Map<String, dynamic> profileData,
    required List<String> normalizedValues,
    required bool welcomesCareerChangers,
  }) {
    final effectiveTalentUid = widget.talentUid.trim().isNotEmpty
        ? widget.talentUid.trim()
        : (FirebaseAuth.instance.currentUser?.uid ?? '');

    final talentDeclaration = PartyDnaDeclaration(
      role: DnaPartyRole.talent,
      rawCoreValues: const [
        'Verantwortung',
        'Augenhöhe',
        'Teamgeist',
        'Lernbereitschaft',
      ],
      workStyleSignals: const [
        WorkStyleCondition.handsOnImplementation,
        WorkStyleCondition.collaborativeAlignment,
      ],
      paceStructureAxis: 0.62,
      autonomyAxis: 0.72,
      collaborationFocusAxis: 0.68,
      learningPreferences: const [
        LearningPreference.handsOnPraxis,
        LearningPreference.peerExchange,
      ],
      lateralEntryInterest: true,
      signalProvenances: [
        SignalProvenance(
          origin: SignalOriginType.selfDeclaration,
          capturedAt: DateTime.now(),
          sourceReferenceId:
              effectiveTalentUid.isNotEmpty ? effectiveTalentUid : null,
        ),
      ],
    );

    final teamDeclaration = PartyDnaDeclaration(
      role: DnaPartyRole.team,
      rawCoreValues: normalizedValues.isNotEmpty
          ? normalizedValues
          : const ['Verantwortung', 'Teamgeist', 'Augenhöhe'],
      workStyleSignals: const [
        WorkStyleCondition.collaborativeAlignment,
        WorkStyleCondition.structuredPlanning,
      ],
      paceStructureAxis:
          (profileData['paceStructureAxis'] as num?)?.toDouble() ?? 0.60,
      autonomyAxis: (profileData['autonomyAxis'] as num?)?.toDouble() ?? 0.70,
      collaborationFocusAxis:
          (profileData['collaborationFocusAxis'] as num?)?.toDouble() ?? 0.66,
      learningPreferences: const [
        LearningPreference.handsOnPraxis,
        LearningPreference.directFeedback,
      ],
      lateralEntryInterest: welcomesCareerChangers,
      signalProvenances: [
        SignalProvenance(
          origin: SignalOriginType.teamContextDefinition,
          capturedAt: DateTime.now(),
          sourceReferenceId:
              widget.teamId.isNotEmpty ? widget.teamId : widget.companyId,
        ),
      ],
    );

    return DnaCanonIntegration.evaluateWithCanon(
      talent: talentDeclaration,
      team: teamDeclaration,
    );
  }

  void _ensureVideoController(String url) {
    final cleanUrl = url.trim();
    if (cleanUrl.isEmpty) return;
    if (_activeVideoUrl == cleanUrl && _videoController != null) return;

    final previous = _videoController;
    _videoController = null;
    _activeVideoUrl = cleanUrl;
    if (previous != null) {
      unawaited(previous.dispose());
    }

    final uri = Uri.tryParse(cleanUrl);
    final controller =
        (uri != null && (uri.scheme == 'http' || uri.scheme == 'https'))
            ? VideoPlayerController.networkUrl(uri)
            : VideoPlayerController.asset(cleanUrl);

    _videoController = controller;
    _videoInitFuture = controller.initialize().then((_) async {
      await controller.setLooping(true);
      if (mounted) setState(() {});
    }).catchError((_) {
      if (mounted) setState(() {});
    });
  }

  void _toggleVideoPlayback() {
    final ctrl = _videoController;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    HapticFeedback.selectionClick();
    if (ctrl.value.isPlaying) {
      ctrl.pause();
    } else {
      ctrl.play();
    }
    setState(() {});
  }

  Future<Map<String, dynamic>> _loadTeamProfileData() async {
    try {
      final publicDoc = await FirebaseFirestore.instance
          .collection('company_public')
          .doc(widget.companyId)
          .get();

      if (publicDoc.exists && publicDoc.data() != null) {
        return Map<String, dynamic>.from(publicDoc.data()!);
      }

      final fallbackDoc = await FirebaseFirestore.instance
          .collection('companies')
          .doc(widget.companyId)
          .get();

      if (fallbackDoc.exists && fallbackDoc.data() != null) {
        return Map<String, dynamic>.from(fallbackDoc.data()!);
      }
    } catch (_) {}

    return <String, dynamic>{
      'name': 'StoryJob® Team',
      'tagline':
          'Potenzial sichtbar machen. Entfalte deine Story. Auf Augenhöhe.',
      'teamSpiritQuote':
          'Offene Zusammenarbeit, Lernfreude und Raum für Menschen, die etwas bewegen wollen.',
      'industry': 'Arbeitsweise & Alltag',
      'location': 'Vor Ort & Hybrid',
      'welcomesCareerChangers': true,
      'cultureValues': ['Verantwortung', 'Teamgeist', 'Augenhöhe'],
    };
  }

  List<String> _extractStringList(dynamic raw) {
    if (raw is! List) return <String>[];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _sendAccessRequest(
    BuildContext context,
    Map<String, dynamic> profileData,
  ) async {
    if (!_ensureAccountForContact()) return;
    if (_isSending || _hasRequested) return;
    HapticFeedback.selectionClick();
    setState(() => _isSending = true);

    final palette = StoryJobPalette.resolve(context);
    final authUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    final effectiveTalentUid =
        widget.talentUid.trim().isNotEmpty ? widget.talentUid.trim() : authUid;

    final rawName = profileData['name'];
    final teamName = (rawName is String && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'StoryJob® Team';
    final rawIndustry = profileData['industry'];
    final industry = (rawIndustry is String && rawIndustry.trim().isNotEmpty)
        ? rawIndustry.trim()
        : 'Arbeitsweise & Alltag';
    final welcomesCareerChangers =
        profileData['welcomesCareerChangers'] as bool? ?? true;
    final rawValues = profileData['cultureValues'] ?? profileData['values'];
    final sharedValues =
        StoryValuesCanon.normalizeLabelList(_extractStringList(rawValues));

    try {
      final requestDocId =
          '${effectiveTalentUid}_${widget.companyId}_${widget.teamId}';
      await FirebaseFirestore.instance
          .collection('access_requests')
          .doc(requestDocId)
          .set({
        'talentUid': effectiveTalentUid,
        'companyId': widget.companyId,
        'teamId': widget.teamId,
        'teamName': teamName,
        'status': 'pending',
        'isCareerChangerBridge': welcomesCareerChangers,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await StorySymbiosisService.sendStoryImpulse(
        recipientId: widget.companyId,
        targetName: teamName,
        storyTitle: industry,
        matchScore: 'Werte-Impuls',
        type: 'dialog_request',
      );

      await StorySymbiosisTelemetry.recordEcosystemEvent(
        eventName: 'company_profile_access_requested',
        roleContext: 'talent',
        targetId: widget.companyId,
        category: industry,
        sharedValues: sharedValues,
        isCareerChangerBridge: welcomesCareerChangers,
      );

      if (!context.mounted) return;
      setState(() => _hasRequested = true);
      _triggerCompletionCelebration(
        'Impuls an $teamName gesendet.',
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Impuls konnte gerade nicht gesendet werden: $e',
            style: TextStyle(color: palette.textPrimary, fontSize: 12.5),
          ),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _openDirectDialog(
    BuildContext context,
    Map<String, dynamic> profileData, {
    String? starterPrompt,
  }) async {
    if (!_ensureAccountForContact()) return;
    HapticFeedback.selectionClick();
    final rawName = profileData['name'];
    final teamName = (rawName is String && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'StoryJob® Team';
    final rawIndustry = profileData['industry'];
    final roleContext = (rawIndustry is String && rawIndustry.trim().isNotEmpty)
        ? rawIndustry.trim()
        : 'Arbeitsweise & Alltag';
    final welcomesCareerChangers =
        profileData['welcomesCareerChangers'] as bool? ?? true;

    await StorySymbiosisTelemetry.recordEcosystemEvent(
      eventName: 'company_profile_dialog_opened',
      roleContext: 'talent',
      targetId: widget.companyId,
      category: roleContext,
      isCareerChangerBridge: welcomesCareerChangers,
    );

    if (!context.mounted) return;
    _triggerCompletionCelebration(
      starterPrompt != null && starterPrompt.trim().isNotEmpty
          ? 'Gesprächsimpuls übernommen – Dialog startet.'
          : 'Dialog mit $teamName wird geöffnet.',
    );

    await StorySymbiosisService.openOrCreateDialog(
      context,
      recipientId: widget.companyId,
      targetName: teamName,
      roleContext: roleContext,
      matchScore: 'Dialog auf Augenhöhe',
    );
  }

  Widget _buildTeamLogoBadge(String? logoUrl, StoryJobPalette palette) {
    final cleanLogo = logoUrl?.trim() ?? '';
    final isDark = !palette.isLightAiry;
    final defaultAsset = isDark
        ? 'assets/images/splash/branding.png'
        : 'assets/images/splash/branding_dark.png';

    if (cleanLogo.startsWith('http://') || cleanLogo.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.network(
          cleanLogo,
          width: 72,
          height: 72,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _defaultTeamBadge(palette),
        ),
      );
    }
    if (cleanLogo.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Image.asset(
          cleanLogo,
          width: 72,
          height: 72,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => _defaultTeamBadge(palette),
        ),
      );
    }
    return Image.asset(
      defaultAsset,
      width: 150,
      height: 64,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => _defaultTeamBadge(palette),
    );
  }

  Widget _defaultTeamBadge(StoryJobPalette palette) {
    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.primaryViolet.withValues(alpha: 0.14),
        border: Border.all(
          color: palette.primaryViolet.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: Icon(
        Icons.groups_rounded,
        size: 32,
        color: palette.primaryViolet,
      ),
    );
  }

  Widget _buildOverviewSpectrum({
    required int valuesCount,
    required int spacesCount,
    required int benefitsCount,
    required StoryJobPalette palette,
  }) {
    final total = (valuesCount + spacesCount + benefitsCount).clamp(1, 99);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PROFIL-ÜBERSICHT',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '${valuesCount + spacesCount + benefitsCount} Angaben',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: (valuesCount + spacesCount + benefitsCount) == 0
                  ? ColoredBox(color: palette.borderSubtle)
                  : Row(
                      children: [
                        if (valuesCount > 0)
                          Expanded(
                            flex: ((valuesCount / total) * 100)
                                .round()
                                .clamp(1, 100),
                            child: ColoredBox(color: palette.primaryViolet),
                          ),
                        if (spacesCount > 0) ...[
                          if (valuesCount > 0) const SizedBox(width: 2),
                          Expanded(
                            flex: ((spacesCount / total) * 100)
                                .round()
                                .clamp(1, 100),
                            child: ColoredBox(color: palette.mintSuccess),
                          ),
                        ],
                        if (benefitsCount > 0) ...[
                          if (valuesCount > 0 || spacesCount > 0)
                            const SizedBox(width: 2),
                          Expanded(
                            flex: ((benefitsCount / total) * 100)
                                .round()
                                .clamp(1, 100),
                            child: ColoredBox(color: palette.amberEnergy),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildLegendItem(
                label: 'Werte',
                count: valuesCount,
                color: palette.primaryViolet,
                palette: palette,
              ),
              _buildLegendItem(
                label: 'Lernen',
                count: spacesCount,
                color: palette.mintSuccess,
                palette: palette,
              ),
              _buildLegendItem(
                label: 'Rahmen',
                count: benefitsCount,
                color: palette.amberEnergy,
                palette: palette,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem({
    required String label,
    required int count,
    required Color color,
    required StoryJobPalette palette,
  }) {
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              color: palette.primaryText,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.mutedText, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIntroVideoPitchCard({
    required String teamName,
    required String tagline,
    required String videoUrl,
    required StoryJobPalette palette,
  }) {
    if (videoUrl.trim().isNotEmpty) {
      _ensureVideoController(videoUrl);
    }

    final ctrl = _videoController;
    final hasVideo = videoUrl.trim().isNotEmpty && ctrl != null;

    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.cyanAccent.withValues(alpha: 0.14),
                ),
                child: Icon(
                  Icons.play_circle_outline_rounded,
                  color: palette.cyanAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Team-Einblick',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: palette.cyanAccent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasVideo)
            FutureBuilder<void>(
              future: _videoInitFuture,
              builder: (context, snap) {
                if (ctrl.value.isInitialized) {
                  final ratio = ctrl.value.aspectRatio;
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        AspectRatio(
                          aspectRatio: ratio > 0 ? ratio : 1.77,
                          child: VideoPlayer(ctrl),
                        ),
                        GestureDetector(
                          onTap: _toggleVideoPlayback,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withValues(alpha: 0.55),
                            ),
                            child: Icon(
                              ctrl.value.isPlaying
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                if (snap.connectionState == ConnectionState.waiting) {
                  return Container(
                    height: 170,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: CircularProgressIndicator(
                      color: palette.cyanAccent,
                      strokeWidth: 2,
                    ),
                  );
                }

                return _buildPitchFallbackStage(
                  teamName: teamName,
                  tagline: tagline,
                  palette: palette,
                );
              },
            )
          else
            _buildPitchFallbackStage(
              teamName: teamName,
              tagline: tagline,
              palette: palette,
            ),
        ],
      ),
    );
  }

  Widget _buildPitchFallbackStage({
    required String teamName,
    required String tagline,
    required StoryJobPalette palette,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: palette.cyanAccent.withValues(alpha: 0.25),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$teamName im Überblick',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            tagline.isNotEmpty
                ? '„$tagline“'
                : '„Potenzial sichtbar machen. Entfalte deine Story. Auf Augenhöhe.“',
            style: TextStyle(
              fontSize: 12.5,
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
        final primaryButtonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        return SubtleConfettiOverlay(
          controller: _confettiController,
          child: Scaffold(
            backgroundColor: palette.workspaceBackground,
            appBar: AppBar(
              title: Text(
                'Unternehmens-Vita',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: palette.textPrimary,
                  size: 18,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
            body: Stack(
              children: [
                Positioned(
                  top: -75,
                  right: -50,
                  child: GlowOrb(
                    color: palette.primaryViolet,
                    size: 220,
                  ),
                ),
                FutureBuilder<Map<String, dynamic>>(
                  future: _loadTeamProfileData(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(
                          color: palette.cyanAccent,
                          strokeWidth: 2,
                        ),
                      );
                    }

                    final raw = snapshot.data ?? <String, dynamic>{};

                    final rawName = raw['name'];
                    final name =
                        (rawName is String && rawName.trim().isNotEmpty)
                            ? rawName.trim()
                            : 'StoryJob® Team';
                    final rawTagline = raw['tagline'] ?? raw['missionQuote'];
                    final tagline = (rawTagline is String &&
                            rawTagline.trim().isNotEmpty)
                        ? rawTagline.trim()
                        : 'Potenzial sichtbar machen. Entfalte deine Story. Auf Augenhöhe.';
                    final rawSpirit =
                        raw['teamSpiritQuote'] ?? raw['purposeVision'];
                    final teamSpirit =
                        (rawSpirit is String && rawSpirit.trim().isNotEmpty)
                            ? rawSpirit.trim()
                            : '';
                    final location = raw['location'] as String? ?? '';
                    final industry = raw['industry'] as String? ?? '';
                    final logoUrl =
                        (raw['logoUrl'] ?? raw['brandingAsset']) as String?;
                    final videoUrl = (raw['introVideoUrl'] ??
                            raw['pitchVideoUrl'] ??
                            raw['videoUrl']) as String? ??
                        '';
                    final welcomesCareerChangers =
                        raw['welcomesCareerChangers'] as bool? ?? true;
                    final rawBridge = raw['careerChangerBridgeText'];
                    final bridgeText = (rawBridge is String &&
                            rawBridge.trim().isNotEmpty)
                        ? rawBridge.trim()
                        : 'Offen für Quereinstieg & neue Wege – Praxis und Lernbereitschaft zählen.';

                    final rawValues = raw['cultureValues'] ?? raw['values'];
                    final teamValues = StoryValuesCanon.normalizeLabelList(
                      _extractStringList(rawValues),
                    );

                    final learningSpaces =
                        _extractStringList(raw['learningSpaces']);
                    final benefits = _extractStringList(raw['benefits']);

                    final resonanceSnapshot = _buildResonanceSnapshot(
                      profileData: raw,
                      normalizedValues: teamValues,
                      welcomesCareerChangers: welcomesCareerChangers,
                    );
                    _maybeCelebrateEncounter(resonanceSnapshot);

                    return SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 960),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              GlassCard(
                                borderRadius: 22,
                                borderGradient: StoryJobTheme.dnaCardBorder,
                                hasNeonGlow: false,
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    _buildTeamLogoBadge(logoUrl, palette),
                                    const SizedBox(height: 14),
                                    Text(
                                      name,
                                      style: TextStyle(
                                        fontSize: 23,
                                        fontWeight: FontWeight.w800,
                                        color: palette.textPrimary,
                                        letterSpacing: -0.4,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    if (industry.isNotEmpty ||
                                        location.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        [industry, location]
                                            .where((e) => e.trim().isNotEmpty)
                                            .join(' · '),
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: palette.cyanAccent,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                    if (tagline.isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        '„$tagline“',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: palette.textSecondary,
                                          fontStyle: FontStyle.italic,
                                          height: 1.35,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                    const SizedBox(height: 14),
                                    _buildOverviewSpectrum(
                                      valuesCount: teamValues.length,
                                      spacesCount: learningSpaces.length,
                                      benefitsCount: benefits.length,
                                      palette: palette,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              _buildIntroVideoPitchCard(
                                teamName: name,
                                tagline: tagline,
                                videoUrl: videoUrl,
                                palette: palette,
                              ),
                              const SizedBox(height: 16),
                              ExplainableResonanceCard(
                                snapshot: resonanceSnapshot,
                                partyDisplayName: name,
                                onUseMessageStarter: (starter) {
                                  _openDirectDialog(
                                    context,
                                    raw,
                                    starterPrompt: starter,
                                  );
                                },
                              ),
                              const SizedBox(height: 16),
                              if (welcomesCareerChangers) ...[
                                GlassCard(
                                  borderRadius: 20,
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: palette.mintSuccess
                                              .withValues(alpha: 0.14),
                                        ),
                                        child: Icon(
                                          Icons.handshake_outlined,
                                          color: palette.mintSuccess,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Offen für Quereinstieg',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: palette.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              bridgeText,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color: palette.textSecondary,
                                                height: 1.35,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (teamSpirit.isNotEmpty ||
                                  teamValues.isNotEmpty) ...[
                                GlassCard(
                                  borderRadius: 20,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Arbeitsweise & Werte',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: palette.cyanAccent,
                                        ),
                                      ),
                                      if (teamSpirit.isNotEmpty) ...[
                                        const SizedBox(height: 8),
                                        Text(
                                          teamSpirit,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            color: palette.textPrimary,
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                      if (teamValues.isNotEmpty) ...[
                                        const SizedBox(height: 14),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: teamValues.map((value) {
                                            return Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 11,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: palette.primaryViolet
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: palette.primaryViolet
                                                      .withValues(alpha: 0.35),
                                                  width: 0.8,
                                                ),
                                              ),
                                              child: Text(
                                                value,
                                                style: TextStyle(
                                                  color: palette.textPrimary,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (learningSpaces.isNotEmpty) ...[
                                GlassCard(
                                  borderRadius: 20,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Lern- & Entwicklungsräume',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: palette.mintSuccess,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: learningSpaces.map((space) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: palette.mintSuccess
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: palette.mintSuccess
                                                    .withValues(alpha: 0.35),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              space,
                                              style: TextStyle(
                                                color: palette.textPrimary,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (benefits.isNotEmpty) ...[
                                GlassCard(
                                  borderRadius: 20,
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Rahmenbedingungen',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                          color: palette.amberEnergy,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: benefits.map((b) {
                                          return Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 11,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: palette.amberEnergy
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: palette.amberEnergy
                                                    .withValues(alpha: 0.35),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Text(
                                              b,
                                              style: TextStyle(
                                                color: palette.textPrimary,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),
                              ],
                              SizedBox(
                                height: 46,
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      _openDirectDialog(context, raw),
                                  icon: const Icon(Icons.forum_outlined,
                                      size: 18),
                                  label: const Text(
                                    'Dialog beginnen',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: palette.primaryViolet,
                                    foregroundColor: primaryButtonFg,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 46,
                                child: OutlinedButton.icon(
                                  onPressed: (_isSending || _hasRequested)
                                      ? null
                                      : () => _sendAccessRequest(context, raw),
                                  icon: _isSending
                                      ? SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: palette.cyanAccent,
                                          ),
                                        )
                                      : Icon(
                                          _hasRequested
                                              ? Icons
                                                  .check_circle_outline_rounded
                                              : Icons.bolt_rounded,
                                          size: 18,
                                        ),
                                  label: Text(
                                    _isSending
                                        ? 'Impuls wird gesendet...'
                                        : (_hasRequested
                                            ? 'Impuls gesendet'
                                            : 'Impuls senden'),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _hasRequested
                                        ? palette.mintSuccess
                                        : palette.cyanAccent,
                                    side: BorderSide(
                                      color: (_hasRequested
                                              ? palette.mintSuccess
                                              : palette.cyanAccent)
                                          .withValues(alpha: 0.40),
                                      width: 0.8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(24),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
