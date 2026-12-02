// lib/features/feed/models/story_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum StoryType {
  personalStory,
  dailySpark,
  teamPitch,
  communityProject,
}

extension StoryTypeExtension on StoryType {
  String toKey() {
    switch (this) {
      case StoryType.personalStory:
        return 'personal_story';
      case StoryType.dailySpark:
        return 'daily_spark';
      case StoryType.teamPitch:
        return 'team_pitch';
      case StoryType.communityProject:
        return 'community_project';
    }
  }

  static StoryType fromKey(String? key) {
    switch (key) {
      case 'daily_spark':
        return StoryType.dailySpark;
      case 'team_pitch':
        return StoryType.teamPitch;
      case 'community_project':
        return StoryType.communityProject;
      case 'personal_story':
      default:
        return StoryType.personalStory;
    }
  }

  String get label {
    switch (this) {
      case StoryType.personalStory:
        return 'Eigene Story';
      case StoryType.dailySpark:
        return 'Daily Spark';
      case StoryType.teamPitch:
        return 'Team-Einblick';
      case StoryType.communityProject:
        return 'Projekt & Gemeinschaft';
    }
  }
}

class StoryModel {
  final String id;
  final String userId;
  final String userName;
  final String userAvatarUrl;
  final String category;
  final String audioUrl;
  final int durationSeconds;
  final DateTime? createdAt;
  final int playsCount;
  final int likesCount;
  final List<String> tags;
  final List<String> values;
  final String? organizationName;
  final String? promptQuestion;
  final StoryType type;

  const StoryModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatarUrl,
    required this.category,
    required this.audioUrl,
    required this.durationSeconds,
    this.createdAt,
    this.playsCount = 0,
    this.likesCount = 0,
    this.tags = const [],
    this.values = const [],
    this.organizationName,
    this.promptQuestion,
    this.type = StoryType.personalStory,
  });

  bool get isTeamContribution =>
      (organizationName != null && organizationName!.trim().isNotEmpty) ||
      type == StoryType.teamPitch ||
      type == StoryType.communityProject;

  String get formattedDuration {
    final safeSeconds = durationSeconds < 0 ? 0 : durationSeconds;
    final minutes = (safeSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (safeSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  StoryModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userAvatarUrl,
    String? category,
    String? audioUrl,
    int? durationSeconds,
    DateTime? createdAt,
    int? playsCount,
    int? likesCount,
    List<String>? tags,
    List<String>? values,
    String? organizationName,
    String? promptQuestion,
    StoryType? type,
  }) {
    return StoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userAvatarUrl: userAvatarUrl ?? this.userAvatarUrl,
      category: category ?? this.category,
      audioUrl: audioUrl ?? this.audioUrl,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      createdAt: createdAt ?? this.createdAt,
      playsCount: playsCount ?? this.playsCount,
      likesCount: likesCount ?? this.likesCount,
      tags: tags ?? this.tags,
      values: values ?? this.values,
      organizationName: organizationName ?? this.organizationName,
      promptQuestion: promptQuestion ?? this.promptQuestion,
      type: type ?? this.type,
    );
  }

  static List<String> _parseStringList(dynamic value) {
    if (value is List) {
      return value
          .where((item) => item != null)
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    return const [];
  }

  factory StoryModel.fromFirestore(DocumentSnapshot doc) {
    final rawData = doc.data();
    final Map<String, dynamic> data =
        (rawData is Map<String, dynamic>) ? rawData : <String, dynamic>{};

    final parsedTags = data['tags'] != null
        ? _parseStringList(data['tags'])
        : _parseStringList(data['engagement']);

    final rawOrg = (data['organizationName'] ?? data['teamName']) as String?;
    final cleanOrg =
        (rawOrg != null && rawOrg.trim().isNotEmpty) ? rawOrg.trim() : null;

    return StoryModel(
      id: (data['id'] as String?)?.trim().isNotEmpty == true
          ? (data['id'] as String).trim()
          : doc.id,
      userId: (data['userId'] as String?) ?? '',
      userName: ((data['userName'] ?? data['fullName']) as String?)
                  ?.trim()
                  .isNotEmpty ==
              true
          ? ((data['userName'] ?? data['fullName']) as String).trim()
          : 'StoryJob Stimme',
      userAvatarUrl: (data['userAvatarUrl'] as String?) ?? '',
      category: (data['category'] as String?)?.trim().isNotEmpty == true
          ? (data['category'] as String).trim()
          : 'Werte & Miteinander',
      audioUrl: (data['audioUrl'] as String?) ?? '',
      durationSeconds: (data['durationSeconds'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      playsCount: (data['playsCount'] as num?)?.toInt() ?? 0,
      likesCount: (data['likesCount'] as num?)?.toInt() ?? 0,
      tags: parsedTags,
      values: _parseStringList(data['values']),
      organizationName: cleanOrg,
      promptQuestion: (data['promptQuestion'] as String?)?.trim(),
      type: StoryTypeExtension.fromKey(data['type'] as String?),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'userAvatarUrl': userAvatarUrl,
      'category': category,
      'audioUrl': audioUrl,
      'durationSeconds': durationSeconds,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'playsCount': playsCount,
      'likesCount': likesCount,
      'tags': tags,
      'values': values,
      'type': type.toKey(),
      if (organizationName != null) 'organizationName': organizationName,
      if (promptQuestion != null) 'promptQuestion': promptQuestion,
    };
  }
}
