// lib/core/values/story_values_canon.dart

enum StoryValueDimension {
  coreValue,
  cultureWorkstyle,
  bridgeContext,
  unknown,
}

class StoryValueDefinition {
  final String key;
  final String label;
  final StoryValueDimension dimension;
  final double weight;
  final List<String> aliases;

  const StoryValueDefinition({
    required this.key,
    required this.label,
    required this.dimension,
    required this.weight,
    this.aliases = const [],
  });
}

class StoryBridgeAssessment {
  final bool isActive;
  final bool isMutual;
  final String reason;
  final bool teamWelcomesCareerChangers;
  final bool talentSignalsChange;

  const StoryBridgeAssessment({
    required this.isActive,
    required this.isMutual,
    required this.reason,
    required this.teamWelcomesCareerChangers,
    required this.talentSignalsChange,
  });
}

typedef UnknownValueAuditEntry = ({int count, String example});

class StoryValuesCanon {
  StoryValuesCanon._();

  static const List<StoryValueDefinition> definitions = [
    StoryValueDefinition(
      key: 'verantwortung',
      label: 'Verantwortung',
      dimension: StoryValueDimension.coreValue,
      weight: 2.0,
      aliases: [
        'eigenverantwortung',
        'verantwortungsbewusstsein',
      ],
    ),
    StoryValueDefinition(
      key: 'zuverlaessigkeit',
      label: 'Verlässlichkeit',
      dimension: StoryValueDimension.coreValue,
      weight: 2.0,
      aliases: [
        'verbindlichkeit',
      ],
    ),
    StoryValueDefinition(
      key: 'augenhoehe',
      label: 'Augenhöhe',
      dimension: StoryValueDimension.coreValue,
      weight: 2.0,
      aliases: [
        'auf augenhoehe',
      ],
    ),
    StoryValueDefinition(
      key: 'teamgeist',
      label: 'Teamgeist',
      dimension: StoryValueDimension.cultureWorkstyle,
      weight: 1.5,
      aliases: [
        'teamwork',
        'teamarbeit',
        'zusammenhalt',
      ],
    ),
    StoryValueDefinition(
      key: 'handwerk_praxis',
      label: 'Handwerk & Praxis',
      dimension: StoryValueDimension.cultureWorkstyle,
      weight: 1.5,
      aliases: [
        'hands-on',
        'praxisnah',
      ],
    ),
    StoryValueDefinition(
      key: 'tueftlergeist',
      label: 'Tüftlergeist',
      dimension: StoryValueDimension.cultureWorkstyle,
      weight: 1.3,
      aliases: [
        'tuefteln',
      ],
    ),
    StoryValueDefinition(
      key: 'lernbereitschaft',
      label: 'Lernbereitschaft',
      dimension: StoryValueDimension.cultureWorkstyle,
      weight: 1.3,
      aliases: [
        'lernfreude',
      ],
    ),
    StoryValueDefinition(
      key: 'quereinstieg_bruecke',
      label: 'Quereinstieg & Wandel',
      dimension: StoryValueDimension.bridgeContext,
      weight: 0.0,
      aliases: [
        'quereinstieg',
        'quereinsteiger',
        'neuorientierung',
      ],
    ),
  ];

  static final Map<String, StoryValueDefinition> _lookupByNormalizedToken =
      buildLookupFor(definitions);

  static Map<String, StoryValueDefinition> buildLookupFor(
    Iterable<StoryValueDefinition> sourceDefinitions,
  ) {
    final map = <String, StoryValueDefinition>{};

    void registerToken(String token, StoryValueDefinition def) {
      final normalized = _rawNormalize(token);
      if (normalized.isEmpty) return;

      final existing = map[normalized];
      if (existing != null && existing.key != def.key) {
        final existingKey = existing.key;
        throw StateError(
          'Kollision im StoryValuesCanon für Token "$normalized": '
          'bereits vergeben an "$existingKey", erneut verwendet für "${def.key}".',
        );
      }
      assert(
        existing == null || existing.key == def.key,
        'Kollision im StoryValuesCanon für Token "$normalized": '
        'bereits vergeben an "${existing.key}", erneut verwendet für "${def.key}".',
      );
      map[normalized] = def;
    }

    for (final def in sourceDefinitions) {
      registerToken(def.key, def);
      registerToken(def.label, def);
      for (final alias in def.aliases) {
        registerToken(alias, def);
      }
    }
    return map;
  }

  static String _cleanSurfaceText(String input) {
    return input
        .trim()
        .replaceAll(RegExp(r'[„“”‚‘’"\u0027]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _rawNormalize(String input) {
    return _cleanSurfaceText(input)
        .toLowerCase()
        .replaceAll('ä', 'ae')
        .replaceAll('ö', 'oe')
        .replaceAll('ü', 'ue')
        .replaceAll('ß', 'ss')
        .replaceAll('é', 'e')
        .replaceAll('è', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('ó', 'o')
        .replaceAll('ò', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ù', 'u')
        .replaceAll('&', 'und')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String toKey(String rawValue) {
    final cleaned = _rawNormalize(rawValue);
    if (cleaned.isEmpty) return '';
    final match = _lookupByNormalizedToken[cleaned];
    if (match == null) return cleaned;
    return match.key;
  }

  static String toLabel(String rawValue) {
    final cleanedSurface = _cleanSurfaceText(rawValue);
    if (cleanedSurface.isEmpty) return '';
    final match = _lookupByNormalizedToken[_rawNormalize(cleanedSurface)];
    if (match == null) return cleanedSurface;
    return match.label;
  }

  static bool isKnown(String rawValue) {
    final cleaned = _rawNormalize(rawValue);
    if (cleaned.isEmpty) return false;
    return _lookupByNormalizedToken.containsKey(cleaned);
  }

  static double weightOf(String rawValue) {
    final cleaned = _rawNormalize(rawValue);
    if (cleaned.isEmpty) return 0.0;
    final match = _lookupByNormalizedToken[cleaned];
    if (match == null) return 0.0;
    return match.weight;
  }

  static StoryValueDimension dimensionOf(String rawValue) {
    final cleaned = _rawNormalize(rawValue);
    if (cleaned.isEmpty) return StoryValueDimension.unknown;
    final match = _lookupByNormalizedToken[cleaned];
    if (match == null) return StoryValueDimension.unknown;
    return match.dimension;
  }

  static Set<String> toKeySet(Iterable<String> values) {
    final result = <String>{};
    for (final v in values) {
      final key = toKey(v);
      if (key.isNotEmpty) result.add(key);
    }
    return result;
  }

  static List<String> normalizeLabelList(Iterable<String> values) {
    final seenKeys = <String>{};
    final labels = <String>[];
    for (final v in values) {
      final key = toKey(v);
      if (key.isEmpty) continue;
      if (seenKeys.add(key)) {
        labels.add(toLabel(v));
      }
    }
    return labels;
  }

  static StoryBridgeAssessment evaluateBridge({
    required bool teamWelcomesCareerChangers,
    Iterable<String> talentValues = const [],
    bool talentExplicitlyOpenForChange = false,
    String customBridgeNote = '',
  }) {
    final talentKeys = toKeySet(talentValues);
    final hasBridgeValue = talentKeys.contains('quereinstieg_bruecke');
    final talentSignalsChange = talentExplicitlyOpenForChange || hasBridgeValue;
    final isMutual = teamWelcomesCareerChangers && talentSignalsChange;
    final bridgeActive = teamWelcomesCareerChangers || talentSignalsChange;

    if (isMutual) {
      return StoryBridgeAssessment(
        isActive: bridgeActive,
        isMutual: true,
        teamWelcomesCareerChangers: true,
        talentSignalsChange: true,
        reason: customBridgeNote.trim().isNotEmpty
            ? customBridgeNote.trim()
            : 'Beidseitige Brücke: Team öffnet den Quereinstieg und Talent bringt Offenheit für Wandel mit.',
      );
    }

    if (teamWelcomesCareerChangers) {
      return StoryBridgeAssessment(
        isActive: bridgeActive,
        isMutual: false,
        teamWelcomesCareerChangers: true,
        talentSignalsChange: false,
        reason: customBridgeNote.trim().isNotEmpty
            ? customBridgeNote.trim()
            : 'Team bietet eine Brücke für Quereinstieg & Wandel.',
      );
    }

    if (talentSignalsChange) {
      return StoryBridgeAssessment(
        isActive: bridgeActive,
        isMutual: false,
        teamWelcomesCareerChangers: false,
        talentSignalsChange: true,
        reason: 'Talent signalisiert Quereinstieg oder Neuorientierung.',
      );
    }

    return const StoryBridgeAssessment(
      isActive: false,
      isMutual: false,
      teamWelcomesCareerChangers: false,
      talentSignalsChange: false,
      reason: 'Kein Brückensignal aktiv.',
    );
  }

  static List<String> findUnknownValues(Iterable<String> values) {
    final unknowns = <String>[];
    for (final raw in values) {
      final cleaned = _cleanSurfaceText(raw);
      if (cleaned.isEmpty) continue;
      if (!isKnown(cleaned)) {
        unknowns.add(cleaned);
      }
    }
    return unknowns;
  }

  static Map<String, UnknownValueAuditEntry> auditUnknownValueCounts(
    Iterable<Iterable<String>> profileValueLists,
  ) {
    final counts = <String, int>{};
    final examples = <String, String>{};

    for (final valueList in profileValueLists) {
      final seenInProfile = <String>{};
      for (final raw in valueList) {
        final cleanedSurface = _cleanSurfaceText(raw);
        final normalized = _rawNormalize(cleanedSurface);
        if (normalized.isEmpty || isKnown(normalized)) continue;
        if (seenInProfile.add(normalized)) {
          counts[normalized] = (counts[normalized] ?? 0) + 1;
          examples.putIfAbsent(normalized, () => cleanedSurface);
        }
      }
    }

    final sortedEntries = counts.entries.toList()
      ..sort((a, b) {
        final countCompare = b.value.compareTo(a.value);
        return countCompare != 0 ? countCompare : a.key.compareTo(b.key);
      });

    return Map<String, UnknownValueAuditEntry>.fromEntries(
      sortedEntries.map(
        (entry) => MapEntry(
          entry.key,
          (count: entry.value, example: examples[entry.key]!),
        ),
      ),
    );
  }
}
