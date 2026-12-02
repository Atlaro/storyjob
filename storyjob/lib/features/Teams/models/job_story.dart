// lib/features/Teams/models/job_story.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:storyjob/core/values/story_values_canon.dart';

class JobStory {
  final String id;
  final String teamId;
  final String teamName;
  final String title;
  final String roleCategory;
  final String location;
  final String employmentType; // Vollzeit, Teilzeit, Remote
  final String missionSummary;
  final String transcript;
  final String duration;
  final String timeAgo;
  final String? audioStoryUrl;
  final String? videoStoryUrl;
  final List<String> requiredValues;
  final List<String> cultureHighlights;
  final List<String> benefits;
  final int matchScore;
  final bool isActive;
  final DateTime? createdAt;

  const JobStory({
    required this.id,
    this.teamId = '',
    this.teamName = '',
    required this.title,
    this.roleCategory = 'Macher & Gestalter',
    this.location = 'Hybrid / Remote',
    this.employmentType = 'Vollzeit',
    this.missionSummary = '',
    this.transcript = '',
    this.duration = '0:30 Min.',
    this.timeAgo = 'Gerade eben',
    this.audioStoryUrl,
    this.videoStoryUrl,
    this.requiredValues = const [],
    this.cultureHighlights = const [],
    this.benefits = const [],
    this.matchScore = 90,
    this.isActive = true,
    this.createdAt,
  });

  // Komfort-Getter für Talent-Feed-Kompatibilität
  String get author => teamName.isNotEmpty ? teamName : 'StoryJob Partner';
  String get authorRole => roleCategory;
  String get category => roleCategory;
  String? get audioPath => audioStoryUrl;
  List<String> get values => requiredValues;

  Map<String, dynamic> toMap() {
    final normalizedValues =
        StoryValuesCanon.normalizeLabelList(requiredValues);
    final normalizedValueKeys =
        StoryValuesCanon.toKeySet(normalizedValues).toList();

    return {
      'id': id,
      'teamId': teamId,
      'teamName': teamName,
      'title': title,
      'roleCategory': roleCategory,
      'location': location,
      'employmentType': employmentType,
      'missionSummary': missionSummary,
      'transcript': transcript,
      'duration': duration,
      'timeAgo': timeAgo,
      'audioStoryUrl': audioStoryUrl ?? '',
      'audioPitchUrl': audioStoryUrl ?? '',
      'videoStoryUrl': videoStoryUrl ?? '',
      'videoPitchUrl': videoStoryUrl ?? '',
      'requiredValues': normalizedValues,
      'values': normalizedValues,
      'valueKeys': normalizedValueKeys,
      'cultureHighlights': cultureHighlights,
      'benefits': benefits,
      'matchScore': matchScore,
      'isActive': isActive,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory JobStory.fromMap(Map map, String docId) {
    final rawAudio =
        map['audioStoryUrl'] ?? map['audioPitchUrl'] ?? map['audioPath'];
    final rawVideo = map['videoStoryUrl'] ?? map['videoPitchUrl'];

    DateTime? parsedDate;
    final rawCreatedAt = map['createdAt'];
    if (rawCreatedAt is Timestamp) {
      parsedDate = rawCreatedAt.toDate();
    } else if (rawCreatedAt is String) {
      parsedDate = DateTime.tryParse(rawCreatedAt);
    }

    final rawValues = map['requiredValues'] ?? map['values'];
    final valuesList = rawValues is List
        ? StoryValuesCanon.normalizeLabelList(
            rawValues.map((e) => e.toString()),
          )
        : <String>[];

    final rawCulture = map['cultureHighlights'];
    final cultureList = rawCulture is List
        ? rawCulture
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    final rawBenefits = map['benefits'];
    final benefitsList = rawBenefits is List
        ? rawBenefits
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];

    return JobStory(
      id: docId,
      teamId: map['teamId'] as String? ?? '',
      teamName: map['teamName'] as String? ?? map['author'] as String? ?? '',
      title: map['title'] as String? ?? 'Team- & Werte-Impuls',
      roleCategory: map['roleCategory'] as String? ??
          map['authorRole'] as String? ??
          map['category'] as String? ??
          'Macher',
      location: map['location'] as String? ?? 'Hybrid / Vor Ort',
      employmentType: map['employmentType'] as String? ?? 'Vollzeit',
      missionSummary: map['missionSummary'] as String? ?? '',
      transcript: map['transcript'] as String? ?? '',
      duration: map['duration'] as String? ?? '0:30 Min.',
      timeAgo: map['timeAgo'] as String? ?? 'Gerade eben',
      audioStoryUrl:
          (rawAudio is String && rawAudio.isNotEmpty) ? rawAudio : null,
      videoStoryUrl:
          (rawVideo is String && rawVideo.isNotEmpty) ? rawVideo : null,
      requiredValues: valuesList,
      cultureHighlights: cultureList,
      benefits: benefitsList,
      matchScore: (map['matchScore'] as num?)?.toInt() ?? 90,
      isActive: map['isActive'] as bool? ?? true,
      createdAt: parsedDate,
    );
  }

  factory JobStory.fromFirestore(DocumentSnapshot doc) {
    final raw = doc.data();
    final data = raw is Map ? raw : {};
    return JobStory.fromMap(data, doc.id);
  }

  factory JobStory.fromSnapshot(DocumentSnapshot doc) {
    return JobStory.fromFirestore(doc);
  }

  /// Berechnet die gewichtete Werte-Resonanz zu den Werten eines Talents
  /// über den zentralen StoryValuesCanon (ohne Brücke im Werte-Score).
  int calculateResonanceWith(List talentValues) {
    final stringValues = talentValues.map((e) => e.toString()).toList();
    final storyKeys = StoryValuesCanon.toKeySet(requiredValues);
    final talentKeys = StoryValuesCanon.toKeySet(stringValues);
    if (storyKeys.isEmpty || talentKeys.isEmpty) return 70;

    double totalWeight = 0.0;
    double matchedWeight = 0.0;

    for (final key in storyKeys) {
      final weight = StoryValuesCanon.weightOf(key);
      if (weight <= 0) continue;
      totalWeight += weight;
      if (talentKeys.contains(key)) {
        matchedWeight += weight;
      }
    }

    if (totalWeight <= 0) return 70;

    final ratio = (matchedWeight / totalWeight).clamp(0.0, 1.0);
    return (65 + (ratio * 33)).round().clamp(60, 98);
  }

  JobStory copyWith({
    String? id,
    String? teamId,
    String? teamName,
    String? title,
    String? roleCategory,
    String? location,
    String? employmentType,
    String? missionSummary,
    String? transcript,
    String? duration,
    String? timeAgo,
    String? audioStoryUrl,
    String? videoStoryUrl,
    List<String>? requiredValues,
    List<String>? cultureHighlights,
    List<String>? benefits,
    int? matchScore,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return JobStory(
      id: id ?? this.id,
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      title: title ?? this.title,
      roleCategory: roleCategory ?? this.roleCategory,
      location: location ?? this.location,
      employmentType: employmentType ?? this.employmentType,
      missionSummary: missionSummary ?? this.missionSummary,
      transcript: transcript ?? this.transcript,
      duration: duration ?? this.duration,
      timeAgo: timeAgo ?? this.timeAgo,
      audioStoryUrl: audioStoryUrl ?? this.audioStoryUrl,
      videoStoryUrl: videoStoryUrl ?? this.videoStoryUrl,
      requiredValues: requiredValues ?? this.requiredValues,
      cultureHighlights: cultureHighlights ?? this.cultureHighlights,
      benefits: benefits ?? this.benefits,
      matchScore: matchScore ?? this.matchScore,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Vollständige Rückwärtskompatibilität
typedef JobPitch = JobStory;
