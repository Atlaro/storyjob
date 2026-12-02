// lib/core/matching/matching_blackbox.dart
import 'package:storyjob/core/matching/dna_signal_model.dart';

const String kExplainableMatchingVersion = 'v2.1.0-resonance-wow-flow';

typedef CanonNormalizeFn = List<String> Function(List<String> rawValues);
typedef CanonUnknownCountFn = int Function(List<String> rawValues);

enum MatchFindingCategory {
  commonality,
  complementarity,
  clarificationNeeded,
}

enum EncounterMomentKind {
  firstResonanceEncounter,
  complementaryDiscovery,
  dialogueSparkReady,
}

/// Steuert den unterbewusst erlebbaren Erfolgsmoment beim Zusammentreffen
/// von Talent und Team sowie bei Erledigungen (ohne Noten-Logik).
class EncounterMomentPlan {
  final EncounterMomentKind kind;
  final bool triggerSubtleConfetti;
  final String milestoneLabel;
  final String feedbackToast;

  const EncounterMomentPlan({
    required this.kind,
    required this.triggerSubtleConfetti,
    required this.milestoneLabel,
    required this.feedbackToast,
  });
}

/// 3. EBENE: EMPFEHLUNG (Nachvollziehbarer Hinweis & Gesprächsimpuls).
class MatchDialogueFinding {
  final MatchFindingCategory category;
  final String dimensionKey;
  final String title;
  final String explanation;
  final String conversationPrompt;

  const MatchDialogueFinding({
    required this.category,
    required this.dimensionKey,
    required this.title,
    required this.explanation,
    required this.conversationPrompt,
  });
}

/// Vollständige, erklärbare Ergebnis-Struktur für Matches, DNA-Darstellung & Dialoge.
class ExplainableMatchSnapshot {
  final String engineVersion;
  final DnaSystemInterpretation talentInterpretation;
  final DnaSystemInterpretation teamInterpretation;
  final List<MatchDialogueFinding> commonalities;
  final List<MatchDialogueFinding> complementarities;
  final List<MatchDialogueFinding> clarifications;
  final double combinedSignalConfidence;
  final String explainableSummary;
  final String suggestedMessageStarter;
  final EncounterMomentPlan encounterMoment;

  const ExplainableMatchSnapshot({
    required this.engineVersion,
    required this.talentInterpretation,
    required this.teamInterpretation,
    required this.commonalities,
    required this.complementarities,
    required this.clarifications,
    required this.combinedSignalConfidence,
    required this.explainableSummary,
    required this.suggestedMessageStarter,
    required this.encounterMoment,
  });
}

/// Erklärbare Resonanz- & Dialog-Engine:
/// - Trennt Angabe, Interpretation und Empfehlung.
/// - Behandelt fehlende Angaben neutral und macht Unsicherheit transparent.
/// - Weist Gemeinsamkeiten, Ergänzungen und Klärungsbedarf getrennt aus.
/// - Erzeugt unterbewusst erlebbare Erfolgsmomente beim Zusammentreffen.
class MatchingBlackbox {
  const MatchingBlackbox._();

  static const double _clarificationDeltaThreshold = 0.35;
  static const double _harmonyDeltaThreshold = 0.20;

  static DnaSystemInterpretation interpretDeclaration({
    required PartyDnaDeclaration declaration,
    CanonNormalizeFn? normalizeValues,
    CanonUnknownCountFn? countUnknownValues,
    String canonVersion = 'canon-v1',
    DateTime? referenceTime,
  }) {
    final now = referenceTime ?? DateTime.now();
    final raw = declaration.rawCoreValues
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final canonical =
        normalizeValues != null ? normalizeValues(raw) : List<String>.from(raw);
    final unknownCount =
        countUnknownValues != null ? countUnknownValues(raw) : 0;

    final missing = <String>[];
    final partyLabel = declaration.role == DnaPartyRole.team
        ? 'beim Teamprofil'
        : 'beim Talentprofil';

    if (canonical.isEmpty) {
      missing.add('$partyLabel fehlen noch Angaben zu zentralen Werten');
    }
    if (declaration.paceStructureAxis == null) {
      missing.add('$partyLabel fehlen noch Angaben zu Tempo & Struktur');
    }
    if (declaration.autonomyAxis == null) {
      missing.add('$partyLabel fehlen noch Angaben zu Entscheidungsräumen');
    }
    if (declaration.collaborationFocusAxis == null) {
      missing.add('$partyLabel fehlen noch Angaben zum Abstimmungsrhythmus');
    }

    int answeredDimensions = 0;
    if (canonical.isNotEmpty) answeredDimensions++;
    if (declaration.paceStructureAxis != null) answeredDimensions++;
    if (declaration.autonomyAxis != null) answeredDimensions++;
    if (declaration.collaborationFocusAxis != null) answeredDimensions++;
    if (declaration.learningPreferences.isNotEmpty ||
        declaration.workStyleSignals.isNotEmpty) {
      answeredDimensions++;
    }

    final completeness = answeredDimensions / 5.0;
    final evidenceBoost = (declaration.evidenceCount / 2.0).clamp(0.0, 1.0);

    double recencyScore = 0.75;
    if (declaration.signalProvenances.isNotEmpty) {
      final latest = declaration.signalProvenances
          .map((p) => p.capturedAt)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      final ageDays = now.difference(latest).inDays;
      if (ageDays <= 30) {
        recencyScore = 1.0;
      } else if (ageDays <= 180) {
        recencyScore = 0.80;
      } else {
        recencyScore = 0.55;
      }
    }

    final confidence =
        ((completeness * 0.50) + (evidenceBoost * 0.30) + (recencyScore * 0.20))
            .clamp(0.0, 1.0);

    return DnaSystemInterpretation(
      rawCoreValues: raw,
      canonicalCoreValues: canonical,
      unknownValueCount: unknownCount,
      canonVersion: canonVersion,
      signalConfidence: double.parse(confidence.toStringAsFixed(2)),
      missingContextNotes: missing,
      isPreliminaryAndEditable: true,
    );
  }

  static ExplainableMatchSnapshot evaluateMatch({
    required PartyDnaDeclaration talent,
    required PartyDnaDeclaration team,
    CanonNormalizeFn? normalizeValues,
    CanonUnknownCountFn? countUnknownValues,
    String canonVersion = 'canon-v1',
    DateTime? referenceTime,
  }) {
    final talentInterp = interpretDeclaration(
      declaration: talent,
      normalizeValues: normalizeValues,
      countUnknownValues: countUnknownValues,
      canonVersion: canonVersion,
      referenceTime: referenceTime,
    );
    final teamInterp = interpretDeclaration(
      declaration: team,
      normalizeValues: normalizeValues,
      countUnknownValues: countUnknownValues,
      canonVersion: canonVersion,
      referenceTime: referenceTime,
    );

    final commonalities = <MatchDialogueFinding>[];
    final complementarities = <MatchDialogueFinding>[];
    final clarifications = <MatchDialogueFinding>[];

    // 1. Gemeinsamkeiten bei Werten
    final sharedValues = talentInterp.canonicalCoreValues
        .where(
          (tv) => teamInterp.canonicalCoreValues
              .any((mv) => mv.toLowerCase() == tv.toLowerCase()),
        )
        .toList();

    if (sharedValues.isNotEmpty) {
      commonalities.add(
        MatchDialogueFinding(
          category: MatchFindingCategory.commonality,
          dimensionKey: 'coreValues',
          title: 'Gemeinsame Wertebasis',
          explanation:
              'Beide Seiten benennen ${sharedValues.take(3).join(', ')} als wichtige Leitplanke.',
          conversationPrompt:
              'Woran merkt man bei euch im Alltag, dass „${sharedValues.first}“ gelebt wird?',
        ),
      );
    }

    // 2. Achsen-Auswertung (nur wenn beide Seiten Angaben gemacht haben)
    _evaluateAxis(
      descriptor: DnaAxisCatalog.paceStructure,
      talentVal: talent.paceStructureAxis,
      teamVal: team.paceStructureAxis,
      commonalities: commonalities,
      clarifications: clarifications,
      harmonyPrompt:
          'Wie gestaltet ihr den Wechsel zwischen ruhigen Fokusphasen und schnellem Tempo?',
      clarificationPrompt:
          'Der bevorzugte Arbeitsrhythmus unterscheidet sich möglicherweise – wie läuft ein typischer Arbeitstag bei euch ab?',
    );

    _evaluateAxis(
      descriptor: DnaAxisCatalog.autonomy,
      talentVal: talent.autonomyAxis,
      teamVal: team.autonomyAxis,
      commonalities: commonalities,
      clarifications: clarifications,
      harmonyPrompt:
          'Wie teilt ihr Verantwortung und Entscheidungsräume im Team auf?',
      clarificationPrompt:
          'Wo gibt es bei euch feste Leitplanken und wo entscheidet jeder eigenständig?',
    );

    _evaluateAxis(
      descriptor: DnaAxisCatalog.collaborationFocus,
      talentVal: talent.collaborationFocusAxis,
      teamVal: team.collaborationFocusAxis,
      commonalities: commonalities,
      clarifications: clarifications,
      harmonyPrompt:
          'Welche Form der Abstimmung hält euch im Alltag gut auf dem Laufenden?',
      clarificationPrompt:
          'Wie viel Raum gibt es für ungestörte Einzelarbeit im Verhältnis zu gemeinsamen Abstimmungen?',
    );

    // 3. Lernweise
    final sharedLearning = talent.learningPreferences
        .toSet()
        .intersection(team.learningPreferences.toSet())
        .toList();
    if (sharedLearning.isNotEmpty) {
      commonalities.add(
        const MatchDialogueFinding(
          category: MatchFindingCategory.commonality,
          dimensionKey: 'learningPreferences',
          title: 'Passende Lern- und Einarbeitungsweise',
          explanation:
              'Die bevorzugte Art, sich in neue Aufgaben einzuarbeiten, stimmt überein.',
          conversationPrompt:
              'Wie begleitet ihr neue Teammitglieder in den ersten Wochen am liebsten?',
        ),
      );
    }

    // 4. Ergänzungen & Quereinstiegs-/Entwicklungsbrücken
    final distinctTalentStyles = talent.workStyleSignals
        .where((s) => !team.workStyleSignals.contains(s))
        .toList();
    if (distinctTalentStyles.isNotEmpty && team.workStyleSignals.isNotEmpty) {
      complementarities.add(
        const MatchDialogueFinding(
          category: MatchFindingCategory.complementarity,
          dimensionKey: 'workStyleSignals',
          title: 'Ergänzende Arbeitsweise im Team',
          explanation:
              'Das Talent bringt eine zusätzliche Perspektive in die bestehende Teamstruktur ein.',
          conversationPrompt:
              'Welche Arbeitsweise würde euer aktuelles Team besonders gut ergänzen?',
        ),
      );
    }

    final hasFormalCert =
        talent.qualificationEvidence.any((e) => e.isFormalCertificate);
    if (!hasFormalCert &&
        talent.lateralEntryInterest &&
        team.lateralEntryInterest) {
      complementarities.add(
        const MatchDialogueFinding(
          category: MatchFindingCategory.complementarity,
          dimensionKey: 'lateralEntry',
          title: 'Offener Zugang über Praxis & Entwicklung',
          explanation:
              'Beide Seiten sind offen für einen Einstieg über konkrete Erfahrungen statt rein formaler Abschlüsse.',
          conversationPrompt:
              'Welche konkreten Aufgaben oder Lernfelder stehen zum Start im Mittelpunkt?',
        ),
      );
    }

    final combinedConfidence = double.parse(
      ((talentInterp.signalConfidence + teamInterp.signalConfidence) / 2.0)
          .clamp(0.0, 1.0)
          .toStringAsFixed(2),
    );

    final summary = _buildExplainableSummary(
      commonalities: commonalities,
      clarifications: clarifications,
      talent: talent,
      talentInterp: talentInterp,
      teamInterp: teamInterp,
    );

    final starter = clarifications.isNotEmpty
        ? clarifications.first.conversationPrompt
        : (commonalities.isNotEmpty
            ? commonalities.first.conversationPrompt
            : 'Spannend, eure Perspektive kennenzulernen – was macht die Zusammenarbeit in eurem Team besonders aus?');

    final encounterMoment = _buildEncounterMoment(
      commonalities: commonalities,
      complementarities: complementarities,
    );

    return ExplainableMatchSnapshot(
      engineVersion: kExplainableMatchingVersion,
      talentInterpretation: talentInterp,
      teamInterpretation: teamInterp,
      commonalities: commonalities,
      complementarities: complementarities,
      clarifications: clarifications,
      combinedSignalConfidence: combinedConfidence,
      explainableSummary: summary,
      suggestedMessageStarter: starter,
      encounterMoment: encounterMoment,
    );
  }

  static EncounterMomentPlan _buildEncounterMoment({
    required List<MatchDialogueFinding> commonalities,
    required List<MatchDialogueFinding> complementarities,
  }) {
    if (commonalities.isNotEmpty) {
      return const EncounterMomentPlan(
        kind: EncounterMomentKind.firstResonanceEncounter,
        triggerSubtleConfetti: true,
        milestoneLabel: 'Resonanz-Moment',
        feedbackToast:
            'Echte Anknüpfungspunkte gefunden – bereit für den Austausch auf Augenhöhe.',
      );
    }

    if (complementarities.isNotEmpty) {
      return const EncounterMomentPlan(
        kind: EncounterMomentKind.complementaryDiscovery,
        triggerSubtleConfetti: true,
        milestoneLabel: 'Ergänzungs-Impuls',
        feedbackToast:
            'Spannende Ergänzung entdeckt – ein Gespräch öffnet neue Perspektiven.',
      );
    }

    return const EncounterMomentPlan(
      kind: EncounterMomentKind.dialogueSparkReady,
      triggerSubtleConfetti: false,
      milestoneLabel: 'Gesprächs-Start',
      feedbackToast: 'Gesprächsimpuls bereit – ein offener Einstieg zählt.',
    );
  }

  static void _evaluateAxis({
    required AxisDescriptor descriptor,
    required double? talentVal,
    required double? teamVal,
    required List<MatchDialogueFinding> commonalities,
    required List<MatchDialogueFinding> clarifications,
    required String harmonyPrompt,
    required String clarificationPrompt,
  }) {
    if (talentVal == null || teamVal == null) return;

    final diff = (talentVal.clamp(0.0, 1.0) - teamVal.clamp(0.0, 1.0)).abs();
    if (diff <= _harmonyDeltaThreshold) {
      commonalities.add(
        MatchDialogueFinding(
          category: MatchFindingCategory.commonality,
          dimensionKey: descriptor.key,
          title: 'Gute Passung bei ${descriptor.title}',
          explanation:
              'Vorstellungen zu ${descriptor.title} liegen nahe beieinander.',
          conversationPrompt: harmonyPrompt,
        ),
      );
    } else if (diff >= _clarificationDeltaThreshold) {
      clarifications.add(
        MatchDialogueFinding(
          category: MatchFindingCategory.clarificationNeeded,
          dimensionKey: descriptor.key,
          title: 'Klärungsbedarf bei ${descriptor.title}',
          explanation:
              'Die Angaben zu ${descriptor.title} unterscheiden sich. Das ist kein Ausschlusskriterium, sollte aber im Gespräch geklärt werden.',
          conversationPrompt: clarificationPrompt,
        ),
      );
    }
  }

  static String _buildExplainableSummary({
    required List<MatchDialogueFinding> commonalities,
    required List<MatchDialogueFinding> clarifications,
    required PartyDnaDeclaration talent,
    required DnaSystemInterpretation talentInterp,
    required DnaSystemInterpretation teamInterp,
  }) {
    final buffer = StringBuffer();

    if (commonalities.isNotEmpty) {
      final titles = commonalities
          .map((c) => c.title.replaceFirst('Gute Passung bei ', ''))
          .take(2)
          .join(' und ');
      buffer.write('Gute Passung bei $titles. ');
    } else {
      buffer.write(
          'Erste Anknüpfungspunkte für ein Kennenlernen sind vorhanden. ');
    }

    if (clarifications.isNotEmpty) {
      buffer.write('${clarifications.first.explanation} ');
    }

    final evidencePart = talent.evidenceCount > 0
        ? 'und ${talent.evidenceCount} konkreten Praxisbeispielen'
        : 'ohne hinterlegte Praxisbeispiele';
    buffer.write(
      'Die Einschätzung basiert auf den bisherigen Angaben zu Arbeitsweise $evidencePart',
    );

    final allMissing = [
      ...teamInterp.missingContextNotes,
      ...talentInterp.missingContextNotes,
    ];
    if (allMissing.isNotEmpty) {
      buffer.write('; ${allMissing.first}.');
    } else {
      buffer.write('.');
    }

    return buffer.toString().trim();
  }
}
