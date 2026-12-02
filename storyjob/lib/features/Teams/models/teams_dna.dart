// lib/features/Teams/models/teams_dna.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:storyjob/core/values/story_values_canon.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';

class SymbiosisInsight {
  final List<String> sharedValues;
  final String teamContribution;
  final String talentContribution;
  final String headline;

  const SymbiosisInsight({
    required this.sharedValues,
    required this.teamContribution,
    required this.talentContribution,
    required this.headline,
  });
}

class TeamDna {
  final String teamId;
  final String name;
  final String website;
  final String industry;
  final String location;
  final String missionQuote;
  final String purposeVision;
  final String teamSpiritQuote;
  final List<String> values;
  final List<String> workstyle;
  final List<String> communities;
  final List<String> learningSpaces;
  final List<String> benefits;
  final bool welcomesCareerChangers;
  final String careerChangerBridgeText;
  final String introVideoTitle;
  final String? logoUrl;
  final String? videoStoryUrl;
  final String? audioStoryUrl;
  final bool isVerified;

  const TeamDna({
    required this.teamId,
    required this.name,
    required this.website,
    required this.industry,
    this.location = '',
    required this.missionQuote,
    required this.purposeVision,
    this.teamSpiritQuote = '',
    this.values = const [],
    this.workstyle = const [],
    this.communities = const [],
    this.learningSpaces = const [],
    this.benefits = const [],
    this.welcomesCareerChangers = true,
    this.careerChangerBridgeText = '',
    this.introVideoTitle = '',
    this.logoUrl,
    this.videoStoryUrl,
    this.audioStoryUrl,
    this.isVerified = false,
  });

  bool get hasIntroVideo =>
      videoStoryUrl != null && videoStoryUrl!.trim().isNotEmpty;

  bool get hasAudioStory =>
      audioStoryUrl != null && audioStoryUrl!.trim().isNotEmpty;

  bool get hasMediaStory => hasIntroVideo || hasAudioStory;

  List<String> sharedValuesWith(StoryIdentity identity) {
    final teamKeys = StoryValuesCanon.toKeySet(values);
    final seen = <String>{};
    final result = <String>[];

    for (final raw in identity.values) {
      final key = StoryValuesCanon.toKey(raw);
      if (key.isEmpty || !teamKeys.contains(key)) continue;
      if (seen.add(key)) {
        result.add(StoryValuesCanon.toLabel(raw));
      }
    }
    return result;
  }

  List<String> sharedCommunitiesWith(StoryIdentity identity) {
    final teamSet = communities
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();
    return identity.communities
        .where((c) => teamSet.contains(c.trim().toLowerCase()))
        .toList();
  }

  List<String> sharedWorkstyleWith(StoryIdentity identity) {
    final teamKeys = StoryValuesCanon.toKeySet(workstyle);
    final teamRaw = workstyle
        .map((e) => e.trim().toLowerCase())
        .where((e) => e.isNotEmpty)
        .toSet();

    return identity.workstyle.where((w) {
      final lower = w.trim().toLowerCase();
      if (lower.isEmpty) return false;
      final key = StoryValuesCanon.toKey(w);
      return teamRaw.contains(lower) ||
          (key.isNotEmpty && teamKeys.contains(key));
    }).toList();
  }

  int resonanceScoreWith(StoryIdentity identity) {
    final teamKeys = StoryValuesCanon.toKeySet(values);
    final talentKeys = StoryValuesCanon.toKeySet(identity.values);
    final sharedKeys = teamKeys.intersection(talentKeys);

    double matchedWeight = 0.0;
    double totalPossibleWeight = 0.0;

    for (final key in teamKeys) {
      final w = StoryValuesCanon.weightOf(key);
      totalPossibleWeight += w;
      if (sharedKeys.contains(key)) {
        matchedWeight += w;
      }
    }

    final sharedComms = sharedCommunitiesWith(identity).length;
    final sharedWork = sharedWorkstyleWith(identity).length;
    final totalSecondary = communities.length + workstyle.length;

    if (totalPossibleWeight <= 0 && totalSecondary <= 0) {
      return 50;
    }

    final valueRatio =
        totalPossibleWeight > 0 ? (matchedWeight / totalPossibleWeight) : 0.0;
    final secondaryRatio = totalSecondary > 0
        ? ((sharedComms + sharedWork) / totalSecondary)
        : 0.0;

    final combinedRatio = (totalPossibleWeight > 0 && totalSecondary > 0)
        ? ((valueRatio * 0.75) + (secondaryRatio * 0.25))
        : (totalPossibleWeight > 0 ? valueRatio : secondaryRatio);

    final rawScore = 50 + (combinedRatio * 49).round();
    return rawScore.clamp(50, 99);
  }

  StoryBridgeAssessment bridgeAssessmentFor(StoryIdentity identity) {
    return StoryValuesCanon.evaluateBridge(
      teamWelcomesCareerChangers: welcomesCareerChangers,
      talentValues: identity.values,
      talentExplicitlyOpenForChange: identity.isOpenForNewPaths,
      customBridgeNote: careerChangerBridgeText,
    );
  }

  String bridgeSummaryFor(StoryIdentity identity) {
    final sharedVals = sharedValuesWith(identity);
    final bridge = bridgeAssessmentFor(identity);

    if (sharedVals.isNotEmpty) {
      final joined = sharedVals.take(3).join(' • ');
      if (bridge.isActive) {
        return 'Gemeinsame Werte: $joined – ${bridge.reason}';
      }
      return 'Gemeinsame Werte: $joined – starke Basis für Zusammenarbeit.';
    }

    if (bridge.isActive) {
      return bridge.reason;
    }

    return missionQuote.trim().isNotEmpty
        ? missionQuote.trim()
        : 'Kultur & Zusammenarbeit auf Augenhöhe.';
  }

  SymbiosisInsight symbiosisSummaryFor({
    required List<String> talentValues,
    List<String> talentStrengths = const [],
  }) {
    final teamKeys = StoryValuesCanon.toKeySet(values);
    final seenShared = <String>{};
    final shared = <String>[];

    for (final raw in talentValues) {
      final key = StoryValuesCanon.toKey(raw);
      if (key.isEmpty || !teamKeys.contains(key)) continue;
      if (seenShared.add(key)) {
        shared.add(StoryValuesCanon.toLabel(raw));
      }
    }

    final teamPart = learningSpaces.isNotEmpty
        ? learningSpaces.take(2).join(', ')
        : (careerChangerBridgeText.trim().isNotEmpty
            ? careerChangerBridgeText.trim()
            : 'Praxis & Begleitung im Alltag');

    final talentPart = talentStrengths.isNotEmpty
        ? talentStrengths.take(2).join(', ')
        : 'Haltung & eigene Impulse';

    final sharedText = shared.isNotEmpty
        ? 'Teilt: ${shared.take(3).join(', ')}'
        : 'Werte-Abgleich offen';

    return SymbiosisInsight(
      sharedValues: shared,
      teamContribution: 'Team-Raum: $teamPart',
      talentContribution: 'Macher-Beitrag: $talentPart',
      headline:
          '$sharedText · Team-Raum: $teamPart · Macher-Beitrag: $talentPart',
    );
  }

  TeamDna copyWith({
    String? teamId,
    String? name,
    String? website,
    String? industry,
    String? location,
    String? missionQuote,
    String? purposeVision,
    String? teamSpiritQuote,
    List<String>? values,
    List<String>? workstyle,
    List<String>? communities,
    List<String>? learningSpaces,
    List<String>? benefits,
    bool? welcomesCareerChangers,
    String? careerChangerBridgeText,
    String? introVideoTitle,
    String? logoUrl,
    String? videoStoryUrl,
    String? audioStoryUrl,
    bool? isVerified,
  }) {
    return TeamDna(
      teamId: teamId ?? this.teamId,
      name: name ?? this.name,
      website: website ?? this.website,
      industry: industry ?? this.industry,
      location: location ?? this.location,
      missionQuote: missionQuote ?? this.missionQuote,
      purposeVision: purposeVision ?? this.purposeVision,
      teamSpiritQuote: teamSpiritQuote ?? this.teamSpiritQuote,
      values: values ?? this.values,
      workstyle: workstyle ?? this.workstyle,
      communities: communities ?? this.communities,
      learningSpaces: learningSpaces ?? this.learningSpaces,
      benefits: benefits ?? this.benefits,
      welcomesCareerChangers:
          welcomesCareerChangers ?? this.welcomesCareerChangers,
      careerChangerBridgeText:
          careerChangerBridgeText ?? this.careerChangerBridgeText,
      introVideoTitle: introVideoTitle ?? this.introVideoTitle,
      logoUrl: logoUrl ?? this.logoUrl,
      videoStoryUrl: videoStoryUrl ?? this.videoStoryUrl,
      audioStoryUrl: audioStoryUrl ?? this.audioStoryUrl,
      isVerified: isVerified ?? this.isVerified,
    );
  }

  static String _parseString(dynamic raw, {String fallback = ''}) {
    if (raw is String) return raw;
    if (raw == null) return fallback;
    return raw.toString();
  }

  static String? _parseNullableString(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) return raw;
    return null;
  }

  static List<String> _parseList(dynamic raw) {
    if (raw is List) {
      return raw
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory TeamDna.fromMap(Map<String, dynamic> map, String id) {
    final parsedValues = _parseList(map['values']);
    final fallbackValues =
        parsedValues.isNotEmpty ? parsedValues : _parseList(map['cultureTags']);
    final normalizedValues =
        StoryValuesCanon.normalizeLabelList(fallbackValues);

    return TeamDna(
      teamId: id,
      name: _parseString(map['name']),
      website: _parseString(map['website']),
      industry: _parseString(map['industry']),
      location: _parseString(map['location']),
      missionQuote: _parseString(map['missionQuote']),
      purposeVision: _parseString(map['purposeVision']),
      teamSpiritQuote: _parseString(map['teamSpiritQuote']),
      values: normalizedValues,
      workstyle: _parseList(map['workstyle']),
      communities: _parseList(map['communities']),
      learningSpaces: _parseList(map['learningSpaces']),
      benefits: _parseList(map['benefits']),
      welcomesCareerChangers: map['welcomesCareerChangers'] as bool? ?? true,
      careerChangerBridgeText: _parseString(map['careerChangerBridgeText']),
      introVideoTitle: _parseString(map['introVideoTitle']),
      logoUrl: _parseNullableString(map['logoUrl']),
      videoStoryUrl: _parseNullableString(map['videoStoryUrl']),
      audioStoryUrl: _parseNullableString(map['audioStoryUrl']),
      isVerified: map['isVerified'] as bool? ?? false,
    );
  }

  factory TeamDna.fromFirestore(DocumentSnapshot doc) {
    final rawData = doc.data();
    final Map<String, dynamic> data =
        (rawData is Map<String, dynamic>) ? rawData : {};
    return TeamDna.fromMap(data, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'website': website,
      'industry': industry,
      'location': location,
      'missionQuote': missionQuote,
      'purposeVision': purposeVision,
      'teamSpiritQuote': teamSpiritQuote,
      'values': values,
      'valueKeys': StoryValuesCanon.toKeySet(values).toList(),
      'workstyle': workstyle,
      'communities': communities,
      'learningSpaces': learningSpaces,
      'benefits': benefits,
      'welcomesCareerChangers': welcomesCareerChangers,
      'careerChangerBridgeText': careerChangerBridgeText,
      'introVideoTitle': introVideoTitle,
      'logoUrl': logoUrl,
      'videoStoryUrl': videoStoryUrl,
      'audioStoryUrl': audioStoryUrl,
      'isVerified': isVerified,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }
}
