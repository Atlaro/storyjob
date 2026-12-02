// lib/features/Teams/screens/team_talent_pool_screen.dart
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/matching/dna_canon_integration.dart';
import 'package:storyjob/core/matching/dna_signal_model.dart';
import 'package:storyjob/core/matching/explainable_resonance_card.dart';
import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/values/story_values_canon.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';
import 'package:storyjob/features/Teams/models/teams_dna.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/messages/screens/story_dialog_screen.dart';

class TeamTalentPoolScreen extends StatefulWidget {
  final String? teamId;

  const TeamTalentPoolScreen({
    super.key,
    this.teamId,
  });

  @override
  State<TeamTalentPoolScreen> createState() => _TeamTalentPoolScreenState();
}

class _TeamTalentPoolScreenState extends State<TeamTalentPoolScreen> {
  String? _selectedValueKey;
  bool _onlyHighResonance = false;
  bool _onlyBridgeOrEngagement = false;

  final SubtleConfettiController _confettiController =
      SubtleConfettiController();
  bool _hasCelebratedPoolEncounter = false;

  String get _effectiveTeamId {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (uid.isNotEmpty) return uid;
    return widget.teamId?.trim() ?? '';
  }

  @override
  void dispose() {
    _confettiController.dispose();
    AudioService.stopAudio();
    super.dispose();
  }

  bool _ensureAuthenticatedForAction() {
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

  void _triggerSuccessPulse(String message) {
    _confettiController.celebrate(haptic: true);
    _showSubtleFeedback(message);
  }

  List<String> _extractStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  PartyDnaDeclaration _buildTeamDeclaration({
    required TeamDna? currentTeam,
    required List<String> fallbackValues,
  }) {
    final rawValues = fallbackValues.isNotEmpty
        ? fallbackValues
        : const ['Augenhöhe', 'Teamgeist', 'Verantwortung'];

    return PartyDnaDeclaration(
      role: DnaPartyRole.team,
      rawCoreValues: rawValues,
      workStyleSignals: const [
        WorkStyleCondition.collaborativeAlignment,
        WorkStyleCondition.handsOnImplementation,
      ],
      paceStructureAxis: 0.60,
      autonomyAxis: 0.72,
      collaborationFocusAxis: 0.68,
      learningPreferences: const [
        LearningPreference.handsOnPraxis,
        LearningPreference.peerExchange,
      ],
      lateralEntryInterest: true,
      signalProvenances: [
        SignalProvenance(
          origin: SignalOriginType.teamContextDefinition,
          capturedAt: DateTime.now(),
          sourceReferenceId: currentTeam?.teamId,
        ),
      ],
    );
  }

  PartyDnaDeclaration _buildTalentDeclaration({
    required StoryIdentity identity,
    required List<String> normalizedValues,
    required bool hasBridgeOrEngagement,
  }) {
    final valuesForDna = normalizedValues.isNotEmpty
        ? normalizedValues
        : _extractStringList(identity.values);

    return PartyDnaDeclaration(
      role: DnaPartyRole.talent,
      rawCoreValues: valuesForDna,
      workStyleSignals: const [
        WorkStyleCondition.handsOnImplementation,
        WorkStyleCondition.exploratoryProblemSolving,
      ],
      paceStructureAxis: 0.62,
      autonomyAxis: 0.75,
      collaborationFocusAxis: 0.66,
      learningPreferences: const [
        LearningPreference.handsOnPraxis,
        LearningPreference.directFeedback,
      ],
      lateralEntryInterest: hasBridgeOrEngagement || identity.isOpenForNewPaths,
      signalProvenances: [
        SignalProvenance(
          origin: SignalOriginType.selfDeclaration,
          capturedAt: DateTime.now(),
        ),
      ],
    );
  }

  Map<String, dynamic> _buildTalentEntry({
    required DocumentSnapshot<Map<String, dynamic>> doc,
    required TeamDna? currentTeam,
    required StoryJobPalette palette,
  }) {
    final data = doc.data() ?? <String, dynamic>{};
    final identity = StoryIdentity.fromMap(data);

    final rawName = data['name'] ?? data['displayName'];
    final name = (rawName is String && rawName.trim().isNotEmpty)
        ? rawName.trim()
        : 'Profil';
    final rawHandle = data['handle'];
    final handle = (rawHandle is String && rawHandle.trim().isNotEmpty)
        ? rawHandle.trim()
        : doc.id;

    final rawRole = data['roleFocus'] ?? data['headline'];
    final roleFocus =
        (rawRole is String && rawRole.trim().isNotEmpty) ? rawRole.trim() : '';

    final location = data['location'] as String? ?? '';
    final isProtected = data['isProtected'] as bool? ?? false;

    final rawValues = _extractStringList(
      data['values'] ?? data['cultureValues'] ?? identity.values,
    );
    final normalizedValues = StoryValuesCanon.normalizeLabelList(rawValues);
    final valueKeys = StoryValuesCanon.toKeySet(normalizedValues);

    final engagement = _extractStringList(
      data['engagement'] ?? identity.communities,
    );
    final strengths = _extractStringList(
      data['pillars'] ?? data['strengths'] ?? identity.workstyle,
    );

    final sharedValues = currentTeam != null
        ? currentTeam.sharedValuesWith(identity)
        : <String>[];
    final sharedValueKeys = StoryValuesCanon.toKeySet(sharedValues);

    final rawScore = data['matchScoreValue'] ?? data['matchScore'];
    final int scoreValue = currentTeam != null
        ? currentTeam.resonanceScoreWith(identity)
        : ((rawScore is num) ? rawScore.toInt().clamp(0, 100) : 0);

    final String matchScoreLabel =
        scoreValue > 0 ? '$scoreValue%' : 'Anker-Check';

    final SymbiosisInsight? symbiosis = currentTeam?.symbiosisSummaryFor(
      talentValues: normalizedValues,
      talentStrengths: strengths,
    );

    final bool hasBridgeOrEngagement =
        identity.isOpenForNewPaths || engagement.isNotEmpty;

    final ExplainableMatchSnapshot resonanceSnapshot =
        DnaCanonIntegration.evaluateWithCanon(
      doc: doc,
      talent: _buildTalentDeclaration(
        identity: identity,
        normalizedValues: normalizedValues,
        hasBridgeOrEngagement: hasBridgeOrEngagement,
      ),
      team: _buildTeamDeclaration(
        currentTeam: currentTeam,
        fallbackValues: sharedValues,
      ),
    );

    final explicitReason = data['matchReason'] as String? ?? '';
    final String matchReason = explicitReason.trim().isNotEmpty
        ? explicitReason.trim()
        : (resonanceSnapshot.explainableSummary.isNotEmpty
            ? resonanceSnapshot.explainableSummary
            : (symbiosis?.headline ?? ''));

    final audioDuration = data['audioDuration'] as String? ?? '';
    final audioPitchSnippet = data['audioPitchSnippet'] as String? ?? '';
    final rawAudioUrl = data['audioUrl'] ?? data['audioStoryUrl'];
    final audioUrl = (rawAudioUrl is String && rawAudioUrl.trim().isNotEmpty)
        ? rawAudioUrl.trim()
        : null;

    Color accentColor = palette.cyanAccent;
    if (sharedValues.isNotEmpty) {
      accentColor = palette.primaryViolet;
    } else if (hasBridgeOrEngagement) {
      accentColor = palette.mintSuccess;
    }

    return <String, dynamic>{
      'uid': doc.id,
      'name': name,
      'handle': handle,
      'roleFocus': roleFocus,
      'location': location,
      'isProtected': isProtected,
      'values': normalizedValues,
      'valueKeys': valueKeys,
      'sharedValues': sharedValues,
      'sharedValueKeys': sharedValueKeys,
      'engagement': engagement,
      'pillars': strengths,
      'scoreValue': scoreValue,
      'matchScore': matchScoreLabel,
      'matchReason': matchReason,
      'resonanceSnapshot': resonanceSnapshot,
      'teamContribution': symbiosis?.teamContribution ?? '',
      'talentContribution': symbiosis?.talentContribution ?? '',
      'audioDuration': audioDuration,
      'audioPitchSnippet': audioPitchSnippet,
      'audioUrl': audioUrl,
      'hasBridgeOrEngagement': hasBridgeOrEngagement,
      'accentColor': accentColor,
    };
  }

  List<Map<String, String>> _collectDynamicValueFilters(
    List<Map<String, dynamic>> talents,
  ) {
    final seenKeys = <String>{};
    final filters = <Map<String, String>>[];

    for (final talent in talents) {
      final rawValues = talent['values'];
      if (rawValues is! List) continue;
      for (final item in rawValues) {
        final rawVal = item.toString();
        final key = StoryValuesCanon.toKey(rawVal);
        if (key.isEmpty || !seenKeys.add(key)) continue;
        filters.add(<String, String>{
          'key': key,
          'label': StoryValuesCanon.toLabel(rawVal),
        });
      }
    }

    filters.sort(
      (a, b) => (a['label'] ?? '').compareTo(b['label'] ?? ''),
    );
    return filters;
  }

  List<Map<String, dynamic>> _applyFilters(List<Map<String, dynamic>> talents) {
    final result = <Map<String, dynamic>>[];
    for (final item in talents) {
      if (_onlyHighResonance) {
        final score = item['scoreValue'] as int? ?? 0;
        if (score < 85) continue;
      }

      if (_onlyBridgeOrEngagement) {
        final hasFlag = item['hasBridgeOrEngagement'] as bool? ?? false;
        if (!hasFlag) continue;
      }

      final selectedKey = _selectedValueKey;
      if (selectedKey != null && selectedKey.isNotEmpty) {
        final rawKeys = item['valueKeys'];
        final hasKey = rawKeys is Set && rawKeys.contains(selectedKey);
        if (!hasKey) continue;
      }

      result.add(item);
    }
    return result;
  }

  void _maybeCelebrateEncounter(List<Map<String, dynamic>> filteredTalents) {
    if (_hasCelebratedPoolEncounter || filteredTalents.isEmpty) return;
    final topSnapshot =
        filteredTalents.first['resonanceSnapshot'] as ExplainableMatchSnapshot?;
    if (topSnapshot != null &&
        topSnapshot.encounterMoment.triggerSubtleConfetti) {
      _hasCelebratedPoolEncounter = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _confettiController.celebrate(haptic: true);
        _showSubtleFeedback(topSnapshot.encounterMoment.feedbackToast);
      });
    }
  }

  Widget _buildPoolRatioBar(
    StoryJobPalette palette,
    int filteredCount,
    int totalCount,
  ) {
    final ratio =
        totalCount <= 0 ? 0.0 : (filteredCount / totalCount).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(12),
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
                'POOL-ANSICHT',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$filteredCount / $totalCount',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: palette.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(palette.cyanAccent),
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
        final topInset =
            MediaQuery.of(context).padding.top + kToolbarHeight + 8;
        final teamId = _effectiveTeamId;

        return SubtleConfettiOverlay(
          controller: _confettiController,
          child: ColoredBox(
            color: palette.backgroundBase,
            child: Stack(
              children: [
                Positioned(
                  top: -75,
                  right: -50,
                  child: GlowOrb(
                    color: palette.primaryViolet,
                    size: 220,
                  ),
                ),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: teamId.isNotEmpty
                      ? FirebaseFirestore.instance
                          .collection('companies')
                          .doc(teamId)
                          .snapshots()
                      : null,
                  builder: (context, teamSnapshot) {
                    final teamDoc = teamSnapshot.data;
                    final safeTeamMap = (teamDoc != null &&
                            teamDoc.exists &&
                            teamDoc.data() != null)
                        ? teamDoc.data()!
                        : null;
                    final TeamDna? currentTeam =
                        (teamDoc != null && safeTeamMap != null)
                            ? TeamDna.fromMap(safeTeamMap, teamDoc.id)
                            : null;

                    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('story_identities')
                          .snapshots(),
                      builder: (context, snapshot) {
                        final rawDocs = snapshot.data?.docs;
                        final allTalents = rawDocs != null
                            ? rawDocs
                                .map(
                                  (doc) => _buildTalentEntry(
                                    doc: doc,
                                    currentTeam: currentTeam,
                                    palette: palette,
                                  ),
                                )
                                .toList()
                            : <Map<String, dynamic>>[];

                        final dynamicValueFilters =
                            _collectDynamicValueFilters(allTalents);
                        final filteredTalents = _applyFilters(allTalents);
                        _maybeCelebrateEncounter(filteredTalents);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                  20.0, topInset, 20.0, 8.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.cardSurfaceElevated,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: palette.cardBorder,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.shield_outlined,
                                          color: palette.cyanAccent,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'Anonymitätsschutz aktiv',
                                          style: TextStyle(
                                            color: palette.textPrimary,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: palette.primaryViolet
                                          .withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: palette.primaryViolet
                                            .withValues(alpha: 0.35),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      'Resonanz-Pool',
                                      style: TextStyle(
                                        color: palette.textPrimary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                  20.0, 8.0, 20.0, 10.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TALENT-POOL · RESONANZ',
                                    style: TextStyle(
                                      color: palette.cyanAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    allTalents.isEmpty
                                        ? 'Profile entdecken'
                                        : 'Profile entdecken (${filteredTalents.length})',
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      color: palette.textPrimary,
                                      letterSpacing: -0.5,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _buildPoolRatioBar(
                                    palette,
                                    filteredTalents.length,
                                    allTalents.length,
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20.0,
                                vertical: 4.0,
                              ),
                              child: SizedBox(
                                height: 38,
                                child: ListView(
                                  scrollDirection: Axis.horizontal,
                                  physics: const ClampingScrollPhysics(),
                                  children: [
                                    ChoiceChip(
                                      label: const Text('Alle'),
                                      selected: !_onlyHighResonance &&
                                          !_onlyBridgeOrEngagement &&
                                          _selectedValueKey == null,
                                      onSelected: (selected) {
                                        if (selected) {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _onlyHighResonance = false;
                                            _onlyBridgeOrEngagement = false;
                                            _selectedValueKey = null;
                                          });
                                        }
                                      },
                                      selectedColor: palette.primaryViolet,
                                      backgroundColor:
                                          palette.cardSurfaceElevated,
                                      labelStyle: TextStyle(
                                        color: (!_onlyHighResonance &&
                                                !_onlyBridgeOrEngagement &&
                                                _selectedValueKey == null)
                                            ? Colors.white
                                            : palette.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: BorderSide(
                                          color: (!_onlyHighResonance &&
                                                  !_onlyBridgeOrEngagement &&
                                                  _selectedValueKey == null)
                                              ? palette.primaryViolet
                                              : palette.cardBorder,
                                          width: 0.8,
                                        ),
                                      ),
                                      showCheckmark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    ChoiceChip(
                                      label: const Text('Hohe Resonanz (85%+)'),
                                      selected: _onlyHighResonance,
                                      onSelected: (selected) {
                                        HapticFeedback.selectionClick();
                                        setState(() =>
                                            _onlyHighResonance = selected);
                                      },
                                      selectedColor: palette.primaryViolet,
                                      backgroundColor:
                                          palette.cardSurfaceElevated,
                                      labelStyle: TextStyle(
                                        color: _onlyHighResonance
                                            ? Colors.white
                                            : palette.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: BorderSide(
                                          color: _onlyHighResonance
                                              ? palette.primaryViolet
                                              : palette.cardBorder,
                                          width: 0.8,
                                        ),
                                      ),
                                      showCheckmark: false,
                                    ),
                                    const SizedBox(width: 8),
                                    ChoiceChip(
                                      label: const Text('Wandel & Praxis'),
                                      selected: _onlyBridgeOrEngagement,
                                      onSelected: (selected) {
                                        HapticFeedback.selectionClick();
                                        setState(() =>
                                            _onlyBridgeOrEngagement = selected);
                                      },
                                      selectedColor: palette.primaryViolet,
                                      backgroundColor:
                                          palette.cardSurfaceElevated,
                                      labelStyle: TextStyle(
                                        color: _onlyBridgeOrEngagement
                                            ? Colors.white
                                            : palette.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: BorderSide(
                                          color: _onlyBridgeOrEngagement
                                              ? palette.primaryViolet
                                              : palette.cardBorder,
                                          width: 0.8,
                                        ),
                                      ),
                                      showCheckmark: false,
                                    ),
                                    for (final filterMap
                                        in dynamicValueFilters) ...[
                                      const SizedBox(width: 8),
                                      Builder(
                                        builder: (context) {
                                          final filterKey =
                                              filterMap['key'] ?? '';
                                          final filterLabel =
                                              filterMap['label'] ?? '';
                                          return ChoiceChip(
                                            label: Text(filterLabel),
                                            selected:
                                                _selectedValueKey == filterKey,
                                            onSelected: (selected) {
                                              HapticFeedback.selectionClick();
                                              setState(() {
                                                _selectedValueKey =
                                                    selected ? filterKey : null;
                                              });
                                            },
                                            selectedColor:
                                                palette.primaryViolet,
                                            backgroundColor:
                                                palette.cardSurfaceElevated,
                                            labelStyle: TextStyle(
                                              color:
                                                  _selectedValueKey == filterKey
                                                      ? Colors.white
                                                      : palette.textSecondary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              side: BorderSide(
                                                color: _selectedValueKey ==
                                                        filterKey
                                                    ? palette.primaryViolet
                                                    : palette.cardBorder,
                                                width: 0.8,
                                              ),
                                            ),
                                            showCheckmark: false,
                                          );
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: _buildPoolBody(
                                snapshot: snapshot,
                                filteredTalents: filteredTalents,
                                palette: palette,
                              ),
                            ),
                          ],
                        );
                      },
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

  Widget _buildPoolBody({
    required AsyncSnapshot<QuerySnapshot<Map<String, dynamic>>> snapshot,
    required List<Map<String, dynamic>> filteredTalents,
    required StoryJobPalette palette,
  }) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return Center(
        child: CircularProgressIndicator(
          color: palette.cyanAccent,
          strokeWidth: 2,
        ),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Profile konnten aktuell nicht geladen werden.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    if (filteredTalents.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            'Keine passenden Profile für die aktuelle Auswahl vorhanden.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final topEntry = filteredTalents.first;
    final topSnapshot =
        topEntry['resonanceSnapshot'] as ExplainableMatchSnapshot?;
    final topName = (topEntry['name'] as String?) ?? 'Profil';
    final topUidOrHandle = topEntry['uid'] ?? topEntry['handle'] ?? '';
    final topRole = (topEntry['roleFocus'] as String?) ?? '';
    final topScore = (topEntry['matchScore'] as String?) ?? '';
    final hasFeaturedCard = topSnapshot != null;

    return ListView.separated(
      physics: const ClampingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 110.0),
      itemCount: filteredTalents.length + (hasFeaturedCard ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: 16),
      itemBuilder: (context, index) {
        if (hasFeaturedCard && index == 0) {
          return ExplainableResonanceCard(
            snapshot: topSnapshot,
            partyDisplayName: topName,
            onUseMessageStarter: (starterText) {
              if (!_ensureAuthenticatedForAction()) return;
              _triggerSuccessPulse(
                'Gesprächsimpuls für $topName übernommen.',
              );
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StoryDialogScreen(
                    chatId: 'chat_$topUidOrHandle',
                    targetName: topName,
                    roleContext: topRole,
                    matchScore: topScore,
                  ),
                ),
              );
            },
          );
        }

        final talentIndex = hasFeaturedCard ? index - 1 : index;
        final entryMap = filteredTalents[talentIndex];
        return TeamTalentCard(
          talentData: entryMap,
          onCompletedAction: _triggerSuccessPulse,
          onEnsureAuth: _ensureAuthenticatedForAction,
        );
      },
    );
  }
}

class TeamTalentCard extends StatefulWidget {
  final Map<String, dynamic> talentData;
  final ValueChanged<String>? onCompletedAction;
  final bool Function()? onEnsureAuth;

  const TeamTalentCard({
    super.key,
    required this.talentData,
    this.onCompletedAction,
    this.onEnsureAuth,
  });

  @override
  State<TeamTalentCard> createState() => _TeamTalentCardState();
}

class _TeamTalentCardState extends State<TeamTalentCard> {
  bool _isPlaying = false;
  bool _isBookmarked = false;

  Future<void> _toggleAudio(String? audioUrl) async {
    HapticFeedback.selectionClick();
    if (_isPlaying) {
      await AudioService.stopAudio();
      if (!mounted) return;
      setState(() => _isPlaying = false);
    } else {
      if (audioUrl != null && audioUrl.isNotEmpty) {
        await AudioService.playAudio(audioUrl);
        if (!mounted) return;
        setState(() => _isPlaying = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = StoryJobPalette.resolve(context);
    final bool isProtected = widget.talentData['isProtected'] as bool? ?? false;
    final name = isProtected
        ? 'Geschütztes Profil'
        : (widget.talentData['name'] as String? ?? 'Profil');
    final handle =
        isProtected ? 'anonym' : (widget.talentData['handle'] as String? ?? '');
    final roleFocus = widget.talentData['roleFocus'] as String? ?? '';
    final matchScore = widget.talentData['matchScore'] as String? ?? '';
    final int numericScore = widget.talentData['scoreValue'] as int? ?? 0;
    final matchReason = widget.talentData['matchReason'] as String? ?? '';
    final rawPillars = widget.talentData['pillars'];
    final pillars = rawPillars is List
        ? rawPillars.map((e) => e.toString()).toList()
        : <String>[];
    final rawEngagement = widget.talentData['engagement'];
    final engagement = rawEngagement is List
        ? rawEngagement.map((e) => e.toString()).toList()
        : <String>[];
    final rawValues = widget.talentData['values'];
    final values = rawValues is List
        ? rawValues.map((e) => e.toString()).toList()
        : <String>[];
    final rawSharedKeys = widget.talentData['sharedValueKeys'];
    final audioDuration = widget.talentData['audioDuration'] as String? ?? '';
    final audioPitchSnippet =
        widget.talentData['audioPitchSnippet'] as String? ?? '';
    final audioUrl = widget.talentData['audioUrl'] as String?;
    final location = widget.talentData['location'] as String? ?? '';
    final accentColor =
        widget.talentData['accentColor'] as Color? ?? palette.cyanAccent;

    final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
    final primaryButtonFg =
        isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

    return GlassCard(
      borderRadius: 22,
      borderGradient: isProtected ? null : StoryJobTheme.dnaCardBorder,
      hasNeonGlow: false,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isProtected
                      ? palette.cardSurfaceElevated
                      : accentColor.withValues(alpha: 0.16),
                  border: Border.all(
                    color: isProtected ? palette.cyanAccent : accentColor,
                    width: 0.8,
                  ),
                ),
                child: Center(
                  child: Icon(
                    isProtected ? Icons.shield_rounded : Icons.person_rounded,
                    color: isProtected ? palette.cyanAccent : accentColor,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        if (handle.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            '@$handle',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (roleFocus.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        roleFocus,
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.cyanAccent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (location.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        location,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (numericScore > 0)
                Column(
                  children: [
                    SizedBox(
                      width: 48,
                      height: 26,
                      child: CustomPaint(
                        painter: _MiniCardArcPainter(
                          progress: numericScore / 100.0,
                          trackColor: palette.cardBorder,
                          startColor: palette.cyanAccent,
                          endColor: palette.primaryViolet,
                        ),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Text(
                            matchScore,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: palette.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Anker',
                      style: TextStyle(
                        fontSize: 9,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              IconButton(
                padding: const EdgeInsets.only(left: 6),
                constraints: const BoxConstraints(),
                icon: Icon(
                  _isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: _isBookmarked
                      ? palette.amberEnergy
                      : palette.textSecondary,
                  size: 22,
                ),
                onPressed: () {
                  final nextSaved = !_isBookmarked;
                  setState(() => _isBookmarked = nextSaved);
                  if (nextSaved) {
                    widget.onCompletedAction?.call('$name gemerkt.');
                  } else {
                    HapticFeedback.selectionClick();
                  }
                },
              ),
            ],
          ),
          if (matchReason.isNotEmpty || pillars.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.primaryViolet.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: palette.primaryViolet.withValues(alpha: 0.30),
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: palette.cyanAccent,
                        size: 14,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Ankerpunkte für das Team',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: palette.cyanAccent,
                        ),
                      ),
                    ],
                  ),
                  if (matchReason.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      matchReason,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ],
                  if (pillars.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: pillars.map((pillar) {
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_rounded,
                              size: 12,
                              color: palette.cyanAccent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              pillar,
                              style: TextStyle(
                                color: palette.cyanAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ],
          if (audioUrl != null && audioUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _toggleAudio(audioUrl),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.cardSurfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _isPlaying ? palette.cyanAccent : palette.cardBorder,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                      color: palette.cyanAccent,
                      size: 26,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        audioPitchSnippet.isNotEmpty
                            ? audioPitchSnippet
                            : 'Audio-Story anhören',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (audioDuration.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text(
                        audioDuration,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (engagement.isNotEmpty || values.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...engagement.map(
                  (eng) => Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: palette.mintSuccess.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: palette.mintSuccess.withValues(alpha: 0.35),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      eng,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.mintSuccess,
                      ),
                    ),
                  ),
                ),
                ...values.map((valText) {
                  final bool isShared = rawSharedKeys is Set &&
                      rawSharedKeys.contains(StoryValuesCanon.toKey(valText));
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: isShared
                          ? palette.cyanAccent.withValues(alpha: 0.16)
                          : palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isShared
                            ? palette.cyanAccent.withValues(alpha: 0.55)
                            : palette.cardBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      isShared ? '✓ $valText' : valText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            isShared ? FontWeight.w700 : FontWeight.w500,
                        color: isShared
                            ? palette.cyanAccent
                            : palette.textSecondary,
                      ),
                    ),
                  );
                }),
              ],
            ),
          ],
          const SizedBox(height: 16),
          if (isProtected)
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: () {
                  if (widget.onEnsureAuth != null && !widget.onEnsureAuth!()) {
                    return;
                  }
                  widget.onCompletedAction?.call(
                    'Freigabe-Anfrage gesendet.',
                  );
                },
                icon: const Icon(Icons.lock_open_rounded, size: 16),
                label: const Text(
                  'Profil-Freigabe anfragen',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: palette.cyanAccent.withValues(alpha: 0.18),
                  foregroundColor: palette.cyanAccent,
                  elevation: 0,
                  side: BorderSide(
                    color: palette.cyanAccent,
                    width: 0.8,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (widget.onEnsureAuth != null &&
                          !widget.onEnsureAuth!()) {
                        return;
                      }
                      final uidOrHandle = widget.talentData['uid'] ?? handle;
                      widget.onCompletedAction?.call('Dialog mit $name.');
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => StoryDialogScreen(
                            chatId: 'chat_$uidOrHandle',
                            targetName: name,
                            roleContext: roleFocus,
                            matchScore: matchScore,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.forum_rounded, size: 15),
                    label: const Text(
                      'Dialog starten',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primaryViolet,
                      foregroundColor: primaryButtonFg,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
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

class _MiniCardArcPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color startColor;
  final Color endColor;

  _MiniCardArcPainter({
    required this.progress,
    required this.trackColor,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height);
    final radius = size.width / 2 - 3;
    const strokeWidth = 3.0;

    final bgPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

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
      colors: [startColor, endColor],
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
      math.pi * progress,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniCardArcPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.startColor != startColor ||
      oldDelegate.endColor != endColor;
}
