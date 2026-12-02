// lib/core/matching/dna_canon_integration.dart
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:storyjob/core/matching/dna_signal_model.dart';
import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/values/story_values_canon.dart';

/// Verbindet eure bestehende Werte-Kanonisierung und Audit-Logik
/// (`StoryValuesCanon` & `auditUnknownValueCounts`) mit der `MatchingBlackbox`.
class DnaCanonIntegration {
  const DnaCanonIntegration._();

  static const String currentCanonVersion = 'story-values-canon-v1';

  static List<String> normalizeValues(List<String> rawValues) {
    return StoryValuesCanon.normalizeLabelList(rawValues);
  }

  static Set<String> toCanonicalKeySet(Iterable<String> rawValues) {
    return StoryValuesCanon.toKeySet(rawValues);
  }

  static List<String> findUnknownValues(Iterable<String> rawValues) {
    return StoryValuesCanon.findUnknownValues(rawValues);
  }

  static int auditUnknownValueCount(List<String> rawValues) {
    final Map<String, UnknownValueAuditEntry> auditMap =
        StoryValuesCanon.auditUnknownValueCounts([rawValues]);

    int totalUnknowns = 0;
    for (final entry in auditMap.values) {
      totalUnknowns += entry.count;
    }
    return totalUnknowns;
  }

  static Map<String, UnknownValueAuditEntry> auditAcrossProfiles(
    Iterable<Iterable<String>> profileValueLists,
  ) {
    return StoryValuesCanon.auditUnknownValueCounts(profileValueLists);
  }

  static DnaSystemInterpretation interpretWithCanon({
    required PartyDnaDeclaration declaration,
    DateTime? referenceTime,
  }) {
    return MatchingBlackbox.interpretDeclaration(
      declaration: declaration,
      normalizeValues: normalizeValues,
      countUnknownValues: auditUnknownValueCount,
      canonVersion: currentCanonVersion,
      referenceTime: referenceTime,
    );
  }

  static ExplainableMatchSnapshot evaluateWithCanon({
    DocumentSnapshot? doc,
    required PartyDnaDeclaration talent,
    required PartyDnaDeclaration team,
    DateTime? referenceTime,
  }) {
    final StoryBridgeAssessment bridge = StoryValuesCanon.evaluateBridge(
      teamWelcomesCareerChangers: team.lateralEntryInterest,
      talentValues: talent.rawCoreValues,
      talentExplicitlyOpenForChange: talent.lateralEntryInterest,
    );

    final ExplainableMatchSnapshot baseSnapshot =
        MatchingBlackbox.evaluateMatch(
      talent: talent,
      team: team,
      normalizeValues: normalizeValues,
      countUnknownValues: auditUnknownValueCount,
      canonVersion: currentCanonVersion,
      referenceTime: referenceTime ?? doc?.get('updatedAt') as DateTime?,
    );

    if (!bridge.isActive) {
      return baseSnapshot;
    }

    final alreadyHasBridgeFinding = baseSnapshot.complementarities.any(
      (finding) => finding.dimensionKey == 'story_bridge',
    );

    if (alreadyHasBridgeFinding) {
      return baseSnapshot;
    }

    final bridgeFinding = MatchDialogueFinding(
      category: MatchFindingCategory.complementarity,
      dimensionKey: 'story_bridge',
      title: bridge.isMutual
          ? 'Beidseitige BrÃ¼cke fÃ¼r Quereinstieg & Wandel'
          : 'BrÃ¼cke fÃ¼r Quereinstieg & Wandel',
      explanation: bridge.reason,
      conversationPrompt:
          'Welche konkreten Praxisaufgaben helfen zum Start am besten, um gemeinsam in den Rhythmus zu kommen?',
    );

    return ExplainableMatchSnapshot(
      engineVersion: baseSnapshot.engineVersion,
      talentInterpretation: baseSnapshot.talentInterpretation,
      teamInterpretation: baseSnapshot.teamInterpretation,
      commonalities: baseSnapshot.commonalities,
      complementarities: [
        ...baseSnapshot.complementarities,
        bridgeFinding,
      ],
      clarifications: baseSnapshot.clarifications,
      combinedSignalConfidence: baseSnapshot.combinedSignalConfidence,
      explainableSummary: baseSnapshot.explainableSummary,
      suggestedMessageStarter: baseSnapshot.suggestedMessageStarter,
      encounterMoment: baseSnapshot.encounterMoment,
    );
  }
}
