// lib/core/matching/dna_signal_model.dart

enum DnaPartyRole { talent, team }

enum SignalOriginType {
  selfDeclaration, // Direkte Angabe der Person oder des Teams
  concreteStoryExample, // Konkretes Praxisbeispiel aus einer Story
  teamContextDefinition, // Beschriebener Arbeitskontext des Teams
  systemCanonMapping, // Versionierte Kanon-Zuordnung (vorläufige Interpretation)
}

enum LearningPreference {
  handsOnPraxis, // Durch Tun & konkrete Aufgaben
  clearStructure, // Über klare Struktur & Leitplanken
  directFeedback, // Über regelmäßiges Feedback
  peerExchange, // Im gemeinsamen Austausch
}

enum WorkStyleCondition {
  handsOnImplementation,
  structuredPlanning,
  exploratoryProblemSolving,
  collaborativeAlignment,
  calmFocusedExecution,
}

/// Herkunft, Zeitpunkt, Einwilligung und Modellversion jedes Signals.
class SignalProvenance {
  final SignalOriginType origin;
  final DateTime capturedAt;
  final bool consentGranted;
  final String schemaVersion;
  final String? sourceReferenceId;

  const SignalProvenance({
    required this.origin,
    required this.capturedAt,
    this.consentGranted = true,
    this.schemaVersion = 'v2.0.0-explainable-dna',
    this.sourceReferenceId,
  });
}

/// Verständliche Beschreibung einer 0..1-Achse inkl. Endpunkten.
class AxisDescriptor {
  final String key;
  final String title;
  final String lowEndLabel;
  final String highEndLabel;
  final String neutralExplanation;

  const AxisDescriptor({
    required this.key,
    required this.title,
    required this.lowEndLabel,
    required this.highEndLabel,
    required this.neutralExplanation,
  });
}

class DnaAxisCatalog {
  const DnaAxisCatalog._();

  static const AxisDescriptor paceStructure = AxisDescriptor(
    key: 'paceStructureAxis',
    title: 'Tempo & Struktur',
    lowEndLabel: 'Ruhig, vertiefend & explorativ',
    highEndLabel: 'Dynamisch, getaktet & klar strukturiert',
    neutralExplanation:
        'Erfasst die bevorzugte Arbeitsweise – keine Leistungsfähigkeit.',
  );

  static const AxisDescriptor autonomy = AxisDescriptor(
    key: 'autonomyAxis',
    title: 'Eigenständigkeit & Rahmen',
    lowEndLabel: 'Klare Orientierung & enge Abstimmung',
    highEndLabel: 'Hoher eigener Entscheidungs- & Gestaltungsspielraum',
    neutralExplanation:
        'Beschreibt erwartete Entscheidungsräume im Alltag.',
  );

  static const AxisDescriptor collaborationFocus = AxisDescriptor(
    key: 'collaborationFocusAxis',
    title: 'Austausch & Fokus',
    lowEndLabel: 'Ungestörte Einzelarbeit & Tiefe',
    highEndLabel: 'Häufiger Austausch & gemeinsame Abstimmung',
    neutralExplanation:
        'Hilft, Kommunikations- und Fokusphasen aufeinander abzustimmen.',
  );
}

/// Konkreter Qualifikations- oder Praxisbeleg (ersetzt starre Abschluss-Filter).
class QualificationEvidence {
  final String title;
  final String contextDescription;
  final bool isFormalCertificate;
  final SignalProvenance provenance;

  const QualificationEvidence({
    required this.title,
    required this.contextDescription,
    required this.isFormalCertificate,
    required this.provenance,
  });
}

/// 1. EBENE: ANGABE (Was Person oder Team selbst mitteilt – unverfälscht & korrigierbar).
class PartyDnaDeclaration {
  final DnaPartyRole role;
  final List<String> rawCoreValues;
  final List<WorkStyleCondition> workStyleSignals;

  /// Null bedeutet ausdrücklich „unbekannt / nicht angegeben“ – niemals „niedrig ausgeprägt“.
  final double? paceStructureAxis;
  final double? autonomyAxis;
  final double? collaborationFocusAxis;

  final List<LearningPreference> learningPreferences;
  final List<String> growthInterests;
  final List<QualificationEvidence> qualificationEvidence;
  final bool lateralEntryInterest;
  final List<SignalProvenance> signalProvenances;

  const PartyDnaDeclaration({
    required this.role,
    this.rawCoreValues = const [],
    this.workStyleSignals = const [],
    this.paceStructureAxis,
    this.autonomyAxis,
    this.collaborationFocusAxis,
    this.learningPreferences = const [],
    this.growthInterests = const [],
    this.qualificationEvidence = const [],
    this.lateralEntryInterest = true,
    this.signalProvenances = const [],
  });

  /// Anzahl konkreter Praxis-/Erfahrungsbelege (nicht bloße Beitragsmenge).
  int get evidenceCount => qualificationEvidence.length;
}

/// 2. EBENE: INTERPRETATION (Vorläufige System-Zuordnung – einsehbar & korrigierbar).
class DnaSystemInterpretation {
  final List<String> rawCoreValues;
  final List<String> canonicalCoreValues;
  final int unknownValueCount;
  final String canonVersion;
  final double signalConfidence; // 0.0 .. 1.0 (Belastbarkeit der Daten, nicht Wert der Person)
  final List<String> missingContextNotes;
  final bool isPreliminaryAndEditable;

  const DnaSystemInterpretation({
    required this.rawCoreValues,
    required this.canonicalCoreValues,
    required this.unknownValueCount,
    required this.canonVersion,
    required this.signalConfidence,
    required this.missingContextNotes,
    this.isPreliminaryAndEditable = true,
  });
}