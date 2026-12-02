// lib/features/feed/screens/stories_feed_screen.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:storyjob/core/services/app_services.dart';
import 'package:storyjob/core/services/audio_cache_service.dart';
import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/services/story_symbiosis_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/core/widgets/story_media_showcase_section.dart';
import 'package:storyjob/core/widgets/story_pulse_status_bar.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/feed/models/story_model.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';
import 'package:storyjob/features/match/services/matching_service.dart';
import 'package:storyjob/features/match/services/values_match_service.dart';
import 'package:storyjob/features/navigation/widgets/story_app_bar.dart';
import 'package:storyjob/features/profile/screens/profile_detail_screen.dart';
import 'package:storyjob/features/record/screens/story_recording_screen.dart';
import 'package:storyjob/features/teams/screens/company_public_profile_screen.dart';

class StoriesFeedScreen extends StatefulWidget {
  final String? userId;
  final bool isteam;
  final Function(int targetIndex)? onNavigateToTab;

  const StoriesFeedScreen({
    super.key,
    this.userId,
    this.isteam = false,
    this.onNavigateToTab,
  });

  @override
  State<StoriesFeedScreen> createState() => _StoriesFeedScreenState();
}

class _StoriesFeedScreenState extends State<StoriesFeedScreen>
    with SingleTickerProviderStateMixin {
  final StoryIdentityService _identityService = StoryIdentityService();
  final ValuesMatchService _matchService = ValuesMatchService();

  String get _currentUserId =>
      widget.userId ?? FirebaseAuth.instance.currentUser?.uid ?? '';

  String get _displayName {
    final user = FirebaseAuth.instance.currentUser;
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      return user.displayName!.split(' ').first;
    }
    return widget.isteam ? 'Team & Arbeitsweise' : 'Profil';
  }

  final StoryIdentity _fallbackIdentity = const StoryIdentity(
    interests: ['Innovation', 'Nachhaltigkeit', 'Gemeinschaft'],
    values: ['Verantwortung', 'Teamgeist', 'Echtheit'],
    goals: ['Gemeinsam etwas bewegen'],
    workstyle: ['Flexible Arbeitsweise', 'Eigenverantwortung'],
    motivators: ['Sinnstiftende Wirkung'],
    strengths: ['Analytisches Denken', 'Praxis-Fokus'],
    communities: ['Region & Praxis', 'Gemeinschaft'],
    learningInterests: ['Neue Wege', 'Zusammenarbeit'],
    impactVision: 'Arbeit und Gemeinschaft verlässlich und offen gestalten.',
    orientationMode: 'open_paths',
    isOpenForNewPaths: true,
  );

  StoryIdentity? _cachedMyIdentity;
  String _selectedFilterCategory = 'Alle';
  bool _isOpenForNewPaths = true;
  String? _showcasePlayingStoryId;

  final List<String> _resonanceFilters = const [
    'Alle',
    'Neuorientierung & Halt',
    'Handwerk & Praxis',
    'Nachhaltigkeit & Sinn',
    'Innovation & Tech',
    'Engagement & Einsatz',
    'Haltung & Praxis',
  ];

  late AnimationController _rotationController;
  double _pullDistance = 0.0;
  bool _isLoading = false;
  bool _autoPlayEnabled = true;
  static const double _refreshTriggerThreshold = 75.0;

  String get _pullSlogan => widget.isteam
      ? 'Ziehen für neue Profile im Feed...'
      : 'Ziehen für neue Teams & Stories...';

  String get _refreshSlogan => 'Feed-Einträge werden aktualisiert...';

  @override
  void initState() {
    super.initState();
    _rotationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _loadSettingsAndIdentity();
  }

  bool _ensureAccountForAction() {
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

  Future<void> _loadSettingsAndIdentity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final identity = _currentUserId.isNotEmpty
          ? await _identityService.loadIdentity(_currentUserId)
          : null;
      final resolved = identity ?? _fallbackIdentity;
      if (mounted) {
        setState(() {
          _autoPlayEnabled = prefs.getBool('voice_auto_play') ?? true;
          _cachedMyIdentity = resolved;
          _isOpenForNewPaths = prefs.getBool('orientation_radar_open') ??
              resolved.isOpenForNewPaths;
        });
      }
    } catch (e) {
      debugPrint('Fehler beim Initialisieren des Feeds: $e');
      if (mounted) {
        setState(() {
          _cachedMyIdentity = _fallbackIdentity;
        });
      }
    }
  }

  Future<void> _toggleOrientationRadar(StoryJobPalette palette) async {
    if (!_ensureAccountForAction()) return;
    HapticFeedback.selectionClick();
    final nextValue = !_isOpenForNewPaths;
    setState(() {
      _isOpenForNewPaths = nextValue;
      if (_cachedMyIdentity != null) {
        _cachedMyIdentity = _cachedMyIdentity!.copyWith(
          isOpenForNewPaths: nextValue,
          orientationMode: nextValue ? 'new_start' : 'rooted',
        );
      }
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('orientation_radar_open', nextValue);

      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null && uid.isNotEmpty) {
        final collectionName = widget.isteam ? 'team_dnas' : 'story_identities';
        await FirebaseFirestore.instance
            .collection(collectionName)
            .doc(uid)
            .set({
          if (widget.isteam)
            'welcomesCareerChangers': nextValue
          else
            'isOpenForNewPaths': nextValue,
          'orientationMode': nextValue ? 'new_start' : 'rooted',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.isteam
              ? (nextValue
                  ? 'Team-Signal aktiv: Offen für Quereinstieg & Neuorientierung.'
                  : 'Team-Signal pausiert.')
              : (nextValue
                  ? 'Orientierungs-Radar aktiv: Sichtbar über Werte & Stimme.'
                  : 'Orientierungs-Radar pausiert.'),
          style: TextStyle(
            color: palette.textPrimary,
            fontSize: 12.5,
          ),
        ),
        backgroundColor: palette.cardSurfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: palette.cardBorder, width: 0.8),
        ),
      ),
    );
  }

  Future<void> _toggleShowcaseStoryAudio(StoryModel story) async {
    HapticFeedback.selectionClick();
    if (_showcasePlayingStoryId == story.id) {
      await AudioService.stopAudio();
      if (mounted) setState(() => _showcasePlayingStoryId = null);
      return;
    }

    if (story.audioUrl.trim().isEmpty) return;

    try {
      setState(() => _showcasePlayingStoryId = story.id);
      final cachedPath =
          await AudioCacheService.getOrFetchAudioPath(story.audioUrl);
      await AudioService.playAudio(cachedPath);
      AppServices.incrementPlays(story.id);
    } catch (e) {
      debugPrint('Fehler bei Showcase-Wiedergabe: $e');
      if (mounted) setState(() => _showcasePlayingStoryId = null);
    }
  }

  void _openStoryDetail(StoryModel story, StoryIdentity targetIdentity) {
    HapticFeedback.selectionClick();
    final myId = _cachedMyIdentity ?? _fallbackIdentity;
    final resonance = ValuesMatchService.calculateMatch(
      sourceIdentity: myId,
      targetIdentity: targetIdentity,
    );
    final scorePercent = (resonance.totalScore * 100).toInt();

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileDetailScreen(
          profileData: {
            'userId': story.userId,
            'name': story.userName,
            'avatarUrl': story.userAvatarUrl,
            'category': story.category,
            'audioPitchUrl': story.audioUrl,
            'interests': targetIdentity.interests,
            'values': targetIdentity.values,
            'goal': targetIdentity.goals.isNotEmpty
                ? targetIdentity.goals.first
                : 'Gemeinsame Projekte',
            'matchScore': scorePercent,
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _rotationController.dispose();
    AudioService.stopAudio();
    super.dispose();
  }

  String _getTimeBasedGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      return 'Guten Morgen';
    } else if (hour >= 12 && hour < 18) {
      return 'Guten Tag';
    } else {
      return 'Guten Abend';
    }
  }

  String _getRoleAndContextSubtitle() {
    if (widget.isteam) {
      return 'Team & Organisation: Profile mit gemeinsamer Haltung und Offenheit für neue Wege entdecken.';
    }
    return 'Profil: Teams und Stimmen mit gemeinsamen Ankerpunkten entdecken.';
  }

  void _onFilterCategorySelected(String category) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedFilterCategory = category;
    });

    _matchService.logInteraction(
      eventType: 'filter_selected',
      targetId: category,
      details: {'category': category},
    );
  }

  Future<void> _triggerRefresh() async {
    if (_isLoading) return;
    HapticFeedback.selectionClick();
    setState(() {
      _isLoading = true;
      _pullDistance = _refreshTriggerThreshold;
    });
    _rotationController.repeat();

    await Future.delayed(const Duration(milliseconds: 900));

    if (mounted) {
      _rotationController.stop();
      _rotationController.reset();
      setState(() {
        _isLoading = false;
        _pullDistance = 0.0;
      });
    }
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isLoading) return false;

    if (notification is ScrollUpdateNotification) {
      if (notification.metrics.pixels < 0) {
        setState(() {
          _pullDistance = -notification.metrics.pixels;
        });
      } else if (_pullDistance != 0.0) {
        setState(() {
          _pullDistance = 0.0;
        });
      }
    } else if (notification is ScrollEndNotification) {
      if (_pullDistance >= _refreshTriggerThreshold) {
        _triggerRefresh();
      } else {
        setState(() {
          _pullDistance = 0.0;
        });
      }
    }
    return false;
  }

  Stream<int> _unreadNotificationsCountStream() {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return Stream.value(0);
    }
    return FirebaseFirestore.instance
        .collection('notifications')
        .where('recipientId', isEqualTo: uid)
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  StoryIdentity _identityForStory(StoryModel story) {
    return StoryIdentity(
      interests: story.tags,
      values: story.values.isNotEmpty
          ? story.values
          : const ['Verantwortung', 'Teamgeist'],
      goals: const ['Gemeinsame Projekte'],
      workstyle: const ['Offen', 'Pragmatisch'],
      motivators: const ['Gemeinsamer Erfolg'],
      strengths: const ['Einsatzbereitschaft'],
      communities: story.tags,
      learningInterests: const ['Innovation'],
      impactVision: story.category,
    );
  }

  Widget _buildFeedRatioLine(
    StoryJobPalette palette,
    int filteredCount,
    int totalCount,
  ) {
    final ratio =
        totalCount <= 0 ? 0.0 : (filteredCount / totalCount).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'FEED-AUSWAHL',
              style: TextStyle(
                color: palette.textMuted,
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
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 4,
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
        final double indicatorProgress =
            (_pullDistance / _refreshTriggerThreshold).clamp(0.0, 1.0);
        final double bannerHeight =
            _isLoading ? 56.0 : (_pullDistance * 0.6).clamp(0.0, 56.0);
        final activeRoleBadge = widget.isteam ? 'TEAM' : 'PROFIL';
        final activeRoleColor =
            widget.isteam ? palette.primaryViolet : palette.cyanAccent;

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          appBar: const StoryAppBar(),
          body: Stack(
            children: [
              Positioned(
                top: -80,
                right: -50,
                child: GlowOrb(
                  color: activeRoleColor,
                  size: 230,
                ),
              ),
              SafeArea(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: bannerHeight,
                        width: double.infinity,
                        alignment: Alignment.center,
                        child: Opacity(
                          opacity: _isLoading ? 1.0 : indicatorProgress,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _isLoading
                                  ? AnimatedBuilder(
                                      animation: _rotationController,
                                      builder: (_, child) {
                                        return Transform.rotate(
                                          angle: _rotationController.value *
                                              2 *
                                              math.pi,
                                          child: child,
                                        );
                                      },
                                      child: Icon(
                                        Icons.refresh_rounded,
                                        color: palette.cyanAccent,
                                        size: 20,
                                      ),
                                    )
                                  : Transform.rotate(
                                      angle: indicatorProgress * math.pi,
                                      child: Icon(
                                        Icons.refresh_rounded,
                                        color: palette.cyanAccent,
                                        size: 20,
                                      ),
                                    ),
                              const SizedBox(width: 10),
                              Text(
                                _isLoading ? _refreshSlogan : _pullSlogan,
                                style: TextStyle(
                                  color:
                                      palette.cyanAccent.withValues(alpha: 0.9),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream: AppServices.getStoryFeedStream(),
                              builder: (context, snapshot) {
                                final allStories = (snapshot.hasData &&
                                        snapshot.data!.docs.isNotEmpty)
                                    ? snapshot.data!.docs
                                        .map((doc) =>
                                            StoryModel.fromFirestore(doc))
                                        .toList()
                                    : <StoryModel>[];

                                final myId =
                                    _cachedMyIdentity ?? _fallbackIdentity;

                                int liveResonanceMatches = 0;
                                int liveVoiceImpressions = 0;

                                for (final s in allStories) {
                                  liveVoiceImpressions +=
                                      (s.playsCount + s.likesCount).toInt();
                                  final targetId = _identityForStory(s);
                                  final res = ValuesMatchService.calculateMatch(
                                    sourceIdentity: myId,
                                    targetIdentity: targetId,
                                  );
                                  if (res.totalScore >= 0.65) {
                                    liveResonanceMatches++;
                                  }
                                }

                                List<StoryModel> filteredStories = allStories;
                                if (_selectedFilterCategory ==
                                    'Neuorientierung & Halt') {
                                  filteredStories = allStories.where((s) {
                                    final joined =
                                        '${s.category} ${s.tags.join(' ')} ${s.values.join(' ')}'
                                            .toLowerCase();
                                    return joined.contains('neuorientierung') ||
                                        joined.contains('quereinstieg') ||
                                        joined.contains('halt') ||
                                        joined.contains('praxis') ||
                                        joined.contains('verantwortung') ||
                                        (s.organizationName != null &&
                                            s.organizationName!.isNotEmpty);
                                  }).toList();
                                } else if (_selectedFilterCategory != 'Alle') {
                                  final catClean = _selectedFilterCategory
                                      .replaceAll(RegExp(r'[^\w\s]'), '')
                                      .trim()
                                      .toLowerCase();
                                  filteredStories = allStories.where((s) {
                                    return s.category
                                            .toLowerCase()
                                            .contains(catClean) ||
                                        s.tags.any((t) => t
                                            .toLowerCase()
                                            .contains(catClean)) ||
                                        s.values.any((v) =>
                                            v.toLowerCase().contains(catClean));
                                  }).toList();
                                }

                                return Center(
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 760),
                                    child: ListView(
                                      physics: const ClampingScrollPhysics(
                                        parent: AlwaysScrollableScrollPhysics(),
                                      ),
                                      padding: const EdgeInsets.fromLTRB(
                                          18.0, 6.0, 18.0, 100.0),
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              _getTimeBasedGreeting(),
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w400,
                                                color: palette.textSecondary,
                                              ),
                                            ),
                                            const Spacer(),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 3.5,
                                              ),
                                              decoration: BoxDecoration(
                                                gradient: LinearGradient(
                                                  colors: [
                                                    activeRoleColor.withValues(
                                                        alpha: 0.18),
                                                    activeRoleColor.withValues(
                                                        alpha: 0.08),
                                                  ],
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                border: Border.all(
                                                  color: activeRoleColor
                                                      .withValues(alpha: 0.40),
                                                  width: 0.9,
                                                ),
                                              ),
                                              child: Text(
                                                'StoryJob® · $activeRoleBadge',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: activeRoleColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _displayName,
                                          style: TextStyle(
                                            fontSize: 26,
                                            fontWeight: FontWeight.w800,
                                            color: palette.textPrimary,
                                            letterSpacing: -0.6,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _getRoleAndContextSubtitle(),
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: palette.cyanAccent,
                                            fontWeight: FontWeight.w500,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        StoryPulseStatusBar(
                                          isteam: widget.isteam,
                                          currentUserName: _displayName,
                                          userIdentity: myId,
                                          selectedCategory:
                                              _selectedFilterCategory,
                                          liveStories: allStories,
                                        ),
                                        const SizedBox(height: 14),
                                        GestureDetector(
                                          onTap: () =>
                                              _toggleOrientationRadar(palette),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 13,
                                            ),
                                            decoration: BoxDecoration(
                                              color:
                                                  palette.cardSurfaceElevated,
                                              borderRadius:
                                                  BorderRadius.circular(18),
                                              border: Border.all(
                                                color: _isOpenForNewPaths
                                                    ? palette.mintSuccess
                                                        .withValues(alpha: 0.40)
                                                    : palette.cardBorder,
                                                width: 0.8,
                                              ),
                                            ),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 36,
                                                  height: 36,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: (_isOpenForNewPaths
                                                            ? palette
                                                                .mintSuccess
                                                            : palette.textMuted)
                                                        .withValues(
                                                            alpha: 0.14),
                                                  ),
                                                  child: Icon(
                                                    _isOpenForNewPaths
                                                        ? Icons.explore_rounded
                                                        : Icons
                                                            .explore_off_rounded,
                                                    color: _isOpenForNewPaths
                                                        ? palette.mintSuccess
                                                        : palette.textMuted,
                                                    size: 19,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        widget.isteam
                                                            ? 'Team-Offenheit für Neuorientierung'
                                                            : 'Orientierungs-Radar',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color: palette
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        widget.isteam
                                                            ? (_isOpenForNewPaths
                                                                ? 'Aktiv: Offen für Menschen im Wandel.'
                                                                : 'Ruhig: Tippen zum Aktivieren.')
                                                            : (_isOpenForNewPaths
                                                                ? 'Aktiv: Sichtbar über Werte & Stimme.'
                                                                : 'Ruhig: Tippen zum Aktivieren.'),
                                                        style: TextStyle(
                                                          fontSize: 11.5,
                                                          color: palette
                                                              .textSecondary,
                                                          height: 1.3,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 9,
                                                    vertical: 4,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: (_isOpenForNewPaths
                                                            ? palette
                                                                .mintSuccess
                                                            : palette
                                                                .cardSurface)
                                                        .withValues(
                                                            alpha: 0.16),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: Text(
                                                    _isOpenForNewPaths
                                                        ? 'Aktiv'
                                                        : 'Aus',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: _isOpenForNewPaths
                                                          ? palette.mintSuccess
                                                          : palette
                                                              .textSecondary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        StreamBuilder<int>(
                                          stream:
                                              _unreadNotificationsCountStream(),
                                          builder: (context, badgeSnap) {
                                            final unreadCount =
                                                badgeSnap.data ?? 0;
                                            final hasActivity = unreadCount > 0;

                                            return GestureDetector(
                                              onTap: () {
                                                HapticFeedback.selectionClick();
                                                widget.onNavigateToTab?.call(1);
                                              },
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 13,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: palette
                                                      .cardSurfaceElevated,
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                  border: Border.all(
                                                    color: hasActivity
                                                        ? palette.cyanAccent
                                                            .withValues(
                                                                alpha: 0.35)
                                                        : palette.cardBorder,
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      hasActivity
                                                          ? Icons
                                                              .chat_bubble_rounded
                                                          : Icons
                                                              .chat_bubble_outline_rounded,
                                                      color: hasActivity
                                                          ? palette.cyanAccent
                                                          : palette.textMuted,
                                                      size: 19,
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: Text(
                                                        hasActivity
                                                            ? 'Neue Dialog-Hinweise ($unreadCount)'
                                                            : 'Dialoge & Hinweise öffnen',
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: palette
                                                              .textPrimary
                                                              .withValues(
                                                                  alpha: 0.9),
                                                          fontWeight:
                                                              hasActivity
                                                                  ? FontWeight
                                                                      .w600
                                                                  : FontWeight
                                                                      .w400,
                                                        ),
                                                      ),
                                                    ),
                                                    Icon(
                                                      Icons
                                                          .arrow_forward_ios_rounded,
                                                      color: palette.textMuted,
                                                      size: 12,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 12),
                                        GestureDetector(
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            widget.onNavigateToTab?.call(2);
                                          },
                                          child: GlassCard(
                                            borderRadius: 20,
                                            borderGradient:
                                                StoryJobTheme.dnaCardBorder,
                                            padding: const EdgeInsets.all(16),
                                            child: Row(
                                              children: [
                                                Container(
                                                  width: 42,
                                                  height: 42,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: palette.primaryViolet
                                                        .withValues(
                                                            alpha: 0.14),
                                                    border: Border.all(
                                                      color: palette
                                                          .primaryViolet
                                                          .withValues(
                                                              alpha: 0.35),
                                                      width: 0.9,
                                                    ),
                                                  ),
                                                  child: Icon(
                                                    Icons.fingerprint_rounded,
                                                    color:
                                                        palette.primaryViolet,
                                                    size: 20,
                                                  ),
                                                ),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        widget.isteam
                                                            ? 'STORYJOB® TEAM-DNA'
                                                            : 'STORYJOB® STÄRKEN-DNA',
                                                        style: TextStyle(
                                                          color: palette
                                                              .cyanAccent,
                                                          fontSize: 11,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          letterSpacing: 0.6,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        widget.isteam
                                                            ? 'Arbeitsweise & Werte pflegen'
                                                            : 'Werte, Stärken & Ziele pflegen',
                                                        style: TextStyle(
                                                          color: palette
                                                              .textPrimary,
                                                          fontSize: 14.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Icon(
                                                  Icons
                                                      .arrow_forward_ios_rounded,
                                                  color: palette.textMuted,
                                                  size: 13,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: GestureDetector(
                                                onTap: () {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  widget.onNavigateToTab
                                                      ?.call(1);
                                                },
                                                child: GlassCard(
                                                  borderRadius: 18,
                                                  padding:
                                                      const EdgeInsets.all(16),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceBetween,
                                                        children: [
                                                          Icon(
                                                            Icons.hub_rounded,
                                                            color: palette
                                                                .primaryViolet,
                                                            size: 19,
                                                          ),
                                                          Icon(
                                                            Icons
                                                                .arrow_forward_ios_rounded,
                                                            color: palette
                                                                .textMuted,
                                                            size: 11,
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(
                                                          height: 10),
                                                      Text(
                                                        '$liveResonanceMatches',
                                                        style: TextStyle(
                                                          color: palette
                                                              .textPrimary,
                                                          fontSize: 24,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: -0.4,
                                                          fontFeatures: const [
                                                            FontFeature
                                                                .tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'Anker-Treffer',
                                                        style: TextStyle(
                                                          color: palette
                                                              .textSecondary,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: GestureDetector(
                                                onTap: () {
                                                  HapticFeedback
                                                      .selectionClick();
                                                  widget.onNavigateToTab
                                                      ?.call(3);
                                                },
                                                child: GlassCard(
                                                  borderRadius: 18,
                                                  padding:
                                                      const EdgeInsets.all(16),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceBetween,
                                                        children: [
                                                          Icon(
                                                            Icons
                                                                .graphic_eq_rounded,
                                                            color: palette
                                                                .cyanAccent,
                                                            size: 19,
                                                          ),
                                                          Icon(
                                                            Icons
                                                                .arrow_forward_ios_rounded,
                                                            color: palette
                                                                .textMuted,
                                                            size: 11,
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(
                                                          height: 10),
                                                      Text(
                                                        '$liveVoiceImpressions',
                                                        style: TextStyle(
                                                          color: palette
                                                              .textPrimary,
                                                          fontSize: 24,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          letterSpacing: -0.4,
                                                          fontFeatures: const [
                                                            FontFeature
                                                                .tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(height: 2),
                                                      Text(
                                                        'Stimm-Impulse',
                                                        style: TextStyle(
                                                          color: palette
                                                              .textSecondary,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 16),
                                        DailyAudioSparkWidget(
                                          palette: palette,
                                          isteam: widget.isteam,
                                          identity: myId,
                                          onOpenRecorder: () {
                                            if (!_ensureAccountForAction()) {
                                              return;
                                            }
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) =>
                                                    StoryRecordingScreen(
                                                  isteam: widget.isteam,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 20),
                                        StoryMediaShowcaseSection(
                                          isteam: widget.isteam,
                                          stories: filteredStories,
                                          playingStoryId:
                                              _showcasePlayingStoryId,
                                          onPlayStory:
                                              _toggleShowcaseStoryAudio,
                                          onOpenStory: (story) =>
                                              _openStoryDetail(
                                            story,
                                            _identityForStory(story),
                                          ),
                                          onSeeAll: () {
                                            widget.onNavigateToTab?.call(1);
                                          },
                                        ),
                                        const SizedBox(height: 22),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                widget.isteam
                                                    ? 'Profile & Impulse im Feed'
                                                    : 'Teams & Stimmen im Feed',
                                                style: TextStyle(
                                                  fontSize: 17,
                                                  fontWeight: FontWeight.w700,
                                                  color: palette.textPrimary,
                                                  letterSpacing: -0.3,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 3.5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: palette.cyanAccent
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                  color: palette.cyanAccent
                                                      .withValues(alpha: 0.3),
                                                  width: 0.8,
                                                ),
                                              ),
                                              child: Text(
                                                'Resonanz',
                                                style: TextStyle(
                                                  color: palette.cyanAccent,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        _buildFeedRatioLine(
                                          palette,
                                          filteredStories.length,
                                          allStories.length,
                                        ),
                                        const SizedBox(height: 12),
                                        SizedBox(
                                          height: 36,
                                          child: ListView.separated(
                                            scrollDirection: Axis.horizontal,
                                            physics:
                                                const ClampingScrollPhysics(),
                                            itemCount: _resonanceFilters.length,
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(width: 8),
                                            itemBuilder: (context, index) {
                                              final category =
                                                  _resonanceFilters[index];
                                              final isSelected =
                                                  _selectedFilterCategory ==
                                                      category;
                                              return GestureDetector(
                                                onTap: () =>
                                                    _onFilterCategorySelected(
                                                        category),
                                                child: Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 14,
                                                  ),
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? palette.primaryViolet
                                                            .withValues(
                                                                alpha: 0.20)
                                                        : palette
                                                            .cardSurfaceElevated,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18),
                                                    border: Border.all(
                                                      color: isSelected
                                                          ? palette
                                                              .primaryViolet
                                                              .withValues(
                                                                  alpha: 0.55)
                                                          : palette.cardBorder,
                                                      width: 0.8,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    category,
                                                    style: TextStyle(
                                                      color: isSelected
                                                          ? palette.textPrimary
                                                          : palette
                                                              .textSecondary,
                                                      fontSize: 12,
                                                      fontWeight: isSelected
                                                          ? FontWeight.w600
                                                          : FontWeight.w400,
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        if (snapshot.connectionState ==
                                                ConnectionState.waiting &&
                                            allStories.isEmpty)
                                          Center(
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.all(32.0),
                                              child: CircularProgressIndicator(
                                                color: palette.cyanAccent,
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          )
                                        else if (filteredStories.isEmpty)
                                          _buildEmptyFeedState(palette)
                                        else
                                          ListView.separated(
                                            shrinkWrap: true,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            itemCount: filteredStories.length,
                                            separatorBuilder: (_, __) =>
                                                const SizedBox(height: 14),
                                            itemBuilder: (context, index) {
                                              final story =
                                                  filteredStories[index];
                                              final targetIdentity =
                                                  _identityForStory(story);

                                              final resonance =
                                                  ValuesMatchService
                                                      .calculateMatch(
                                                sourceIdentity: myId,
                                                targetIdentity: targetIdentity,
                                              );

                                              return StoryResonanceCardItem(
                                                palette: palette,
                                                story: story,
                                                resonance: resonance,
                                                identity: targetIdentity,
                                                autoPlayEnabled:
                                                    _autoPlayEnabled &&
                                                        index == 0,
                                                onEnsureAuth:
                                                    _ensureAccountForAction,
                                              );
                                            },
                                          ),
                                      ],
                                    ),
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
      },
    );
  }

  Widget _buildEmptyFeedState(StoryJobPalette palette) {
    return GlassCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Icon(
            Icons.graphic_eq_rounded,
            size: 38,
            color: palette.cyanAccent,
          ),
          const SizedBox(height: 12),
          Text(
            'Noch keine Stories in dieser Ansicht',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Wechsle den Filter oder sprich eine kurze Story über deine Werte und Praxis ein.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: palette.cyanAccent.withValues(alpha: 0.15),
              foregroundColor: palette.cyanAccent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: BorderSide(
                  color: palette.cyanAccent.withValues(alpha: 0.35),
                  width: 0.8,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
            ),
            onPressed: () {
              if (!_ensureAccountForAction()) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StoryRecordingScreen(isteam: widget.isteam),
                ),
              );
            },
            icon: const Icon(Icons.mic_rounded, size: 17),
            label: const Text(
              'Story einsprechen',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }
}

class StoryResonanceCardItem extends StatefulWidget {
  final StoryJobPalette palette;
  final StoryModel story;
  final ValuesMatchResult resonance;
  final StoryIdentity identity;
  final bool autoPlayEnabled;
  final bool Function()? onEnsureAuth;

  const StoryResonanceCardItem({
    super.key,
    required this.palette,
    required this.story,
    required this.resonance,
    required this.identity,
    this.autoPlayEnabled = false,
    this.onEnsureAuth,
  });

  @override
  State<StoryResonanceCardItem> createState() => _StoryResonanceCardItemState();
}

class _StoryResonanceCardItemState extends State<StoryResonanceCardItem> {
  final MatchingService _matchingService = MatchingService();
  final ValuesMatchService _matchService = ValuesMatchService();

  bool _isPlaying = false;
  bool _hasSparked = false;
  late int _likesCount;

  int _listenSeconds = 0;
  Timer? _listenTimer;

  bool get _isTeamContribution =>
      widget.story.organizationName != null &&
      widget.story.organizationName!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _likesCount = widget.story.likesCount.toInt();
    if (widget.autoPlayEnabled && widget.story.audioUrl.isNotEmpty) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _startCachedPlayback());
    }
  }

  @override
  void dispose() {
    _logListenRatioBeforeExit();
    _listenTimer?.cancel();
    super.dispose();
  }

  void _startListenTimer() {
    _listenTimer?.cancel();
    _listenTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isPlaying) {
        _listenSeconds++;
      }
    });
  }

  void _logListenRatioBeforeExit() {
    if (_listenSeconds > 0) {
      final int totalSec =
          widget.story.durationSeconds > 0 ? widget.story.durationSeconds : 45;
      final double ratio = (_listenSeconds / totalSec).clamp(0.0, 1.0);
      final String eventType =
          ratio < 0.20 ? 'story_skip_early' : 'story_listen_ratio';

      _matchService.logInteraction(
        eventType: eventType,
        targetId: widget.story.userId,
        details: {
          'storyId': widget.story.id,
          'category': widget.story.category,
          'totalDurationSec': totalSec,
          'listenedSec': _listenSeconds,
          'listenRatio': ratio,
          'sharedValues': widget.resonance.sharedValues,
        },
      );
    }
  }

  Future<void> _startCachedPlayback() async {
    try {
      final cachedPath =
          await AudioCacheService.getOrFetchAudioPath(widget.story.audioUrl);
      await AudioService.playAudio(cachedPath);
      AppServices.incrementPlays(widget.story.id);
      if (mounted) {
        setState(() => _isPlaying = true);
        _startListenTimer();
      }
    } catch (e) {
      debugPrint('Fehler bei Wiedergabe: $e');
    }
  }

  Future<void> _togglePlay() async {
    HapticFeedback.selectionClick();
    if (_isPlaying) {
      await AudioService.stopAudio();
      _logListenRatioBeforeExit();
      setState(() => _isPlaying = false);
    } else {
      if (widget.story.audioUrl.isNotEmpty) {
        await _startCachedPlayback();
      }
    }
  }

  Future<void> _toggleSpark(StoryJobPalette palette) async {
    if (widget.onEnsureAuth != null && !widget.onEnsureAuth!()) return;
    HapticFeedback.selectionClick();
    final willSpark = !_hasSparked;
    setState(() {
      _hasSparked = willSpark;
      _likesCount += willSpark ? 1 : -1;
    });

    if (willSpark) {
      AppServices.incrementLikes(widget.story.id);

      _matchService.logInteraction(
        eventType: 'resonance_spark_triggered',
        targetId: widget.story.userId,
        details: {
          'storyId': widget.story.id,
          'category': widget.story.category,
          'sharedValues': widget.resonance.sharedValues,
        },
      );

      if (widget.story.userId.isNotEmpty) {
        try {
          await StorySymbiosisService.sendStoryImpulse(
            recipientId: widget.story.userId,
            targetName: widget.story.userName,
            storyTitle: widget.story.category.isNotEmpty
                ? widget.story.category
                : 'Story',
            matchScore: 'Impuls',
            type: 'favorite',
            storyDocId: widget.story.id,
          );
        } catch (_) {}
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          willSpark
              ? 'Impuls an ${widget.story.userName} gesendet.'
              : 'Impuls zurückgenommen.',
          style: TextStyle(fontSize: 12.5, color: palette.textPrimary),
        ),
        backgroundColor: palette.cardSurfaceElevated,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: palette.cardBorder, width: 0.8),
        ),
      ),
    );
  }

  Future<void> _handleStartDialog() async {
    if (widget.onEnsureAuth != null && !widget.onEnsureAuth!()) return;
    HapticFeedback.selectionClick();
    final scorePercent = (widget.resonance.totalScore * 100).toInt();

    _matchService.logInteraction(
      eventType: 'dialog_intent_triggered',
      targetId: widget.story.userId,
      details: {
        'storyId': widget.story.id,
        'category': widget.story.category,
        'sharedValues': widget.resonance.sharedValues,
      },
    );

    await _matchingService.registerTalentInterest(
      targetteamId: widget.story.userId,
      jobStoryId: widget.story.id,
      matchScore: 'Hohe Resonanz',
      sharedValues: widget.resonance.sharedValues,
    );

    if (!mounted) return;

    if (_isTeamContribution) {
      final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => CompanyPublicProfileScreen(
            companyId: widget.story.userId,
            teamId: widget.story.id,
            talentUid: currentUserId,
          ),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileDetailScreen(
          profileData: {
            'userId': widget.story.userId,
            'name': widget.story.userName,
            'avatarUrl': widget.story.userAvatarUrl,
            'category': widget.story.category,
            'audioPitchUrl': widget.story.audioUrl,
            'interests': widget.identity.interests,
            'values': widget.identity.values,
            'goal': widget.identity.goals.isNotEmpty
                ? widget.identity.goals.first
                : 'Gemeinsame Projekte',
            'matchScore': scorePercent,
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final roleBadgeLabel = _isTeamContribution ? 'TEAM' : 'Profil';
    final roleBadgeColor =
        _isTeamContribution ? palette.primaryViolet : palette.cyanAccent;

    final sharedValuesText = widget.resonance.sharedValues.isNotEmpty
        ? widget.resonance.sharedValues.join(' · ')
        : 'Verlässlichkeit · Teamgeist';

    final personalReasonSuffix = _isTeamContribution
        ? ' – gemeinsame Ankerpunkte im Team-Alltag.'
        : ' – Basis für Austausch und Zusammenarbeit.';

    final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
    final buttonFg = isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

    return GlassCard(
      borderRadius: 22,
      borderGradient: StoryJobTheme.dnaCardBorder,
      hasNeonGlow: false,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: roleBadgeColor.withValues(alpha: 0.18),
                backgroundImage: widget.story.userAvatarUrl.isNotEmpty
                    ? NetworkImage(widget.story.userAvatarUrl)
                    : null,
                child: widget.story.userAvatarUrl.isEmpty
                    ? Text(
                        widget.story.userName.isNotEmpty
                            ? widget.story.userName
                                .substring(0, 1)
                                .toUpperCase()
                            : 'S',
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      )
                    : null,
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
                            widget.story.userName,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: roleBadgeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: roleBadgeColor.withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            roleBadgeLabel,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: roleBadgeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.story.organizationName != null
                          ? '${widget.story.organizationName} · ${widget.story.category}'
                          : widget.story.category,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.cyanAccent.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: palette.cyanAccent.withValues(alpha: 0.30),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.graphic_eq_rounded,
                      size: 13,
                      color: palette.cyanAccent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Anker',
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.cyanAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.primaryViolet.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: palette.primaryViolet.withValues(alpha: 0.24),
                width: 0.8,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.hub_rounded,
                  size: 14,
                  color: palette.primaryViolet,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.textPrimary,
                        height: 1.4,
                      ),
                      children: [
                        const TextSpan(
                          text: 'Resonanz-Anker: ',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: sharedValuesText,
                          style: TextStyle(
                            color: palette.cyanAccent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextSpan(text: personalReasonSuffix),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _isPlaying
                    ? palette.cyanAccent.withValues(alpha: 0.11)
                    : palette.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _isPlaying
                      ? palette.cyanAccent.withValues(alpha: 0.40)
                      : palette.cardBorder,
                  width: 0.8,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.cyanAccent.withValues(alpha: 0.16),
                    ),
                    child: Icon(
                      _isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: palette.cyanAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ShaderMask(
                      shaderCallback: (bounds) =>
                          StoryJobTheme.soundWaveGradient.createShader(bounds),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: List.generate(20, (i) {
                          const h = [
                            8,
                            14,
                            20,
                            12,
                            22,
                            16,
                            10,
                            24,
                            18,
                            12,
                            16,
                            20,
                            10,
                            14,
                            22,
                            16,
                            12,
                            8,
                            18,
                            14,
                          ];
                          return Container(
                            width: 2.5,
                            height: _isPlaying
                                ? h[(i + _listenSeconds) % h.length].toDouble()
                                : (h[i % h.length] * 0.6).toDouble(),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    widget.story.formattedDuration,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: widget.story.tags.map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: palette.borderSubtle,
                          width: 0.7,
                        ),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: palette.textSecondary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => _toggleSpark(palette),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: _hasSparked
                        ? StoryJobTheme.champagneGold.withValues(alpha: 0.14)
                        : palette.surfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _hasSparked
                          ? StoryJobTheme.champagneGold.withValues(alpha: 0.40)
                          : palette.borderSubtle,
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hasSparked
                            ? Icons.local_fire_department_rounded
                            : Icons.local_fire_department_outlined,
                        color: _hasSparked
                            ? StoryJobTheme.champagneGold
                            : palette.textMuted,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$_likesCount',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _hasSparked
                              ? StoryJobTheme.champagneGold
                              : palette.textSecondary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              onPressed: _handleStartDialog,
              icon: const Icon(Icons.arrow_forward_rounded, size: 15),
              label: const Text(
                'Einblick & Dialog starten',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primaryViolet,
                foregroundColor: buttonFg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DailyAudioSparkWidget extends StatefulWidget {
  final StoryJobPalette palette;
  final bool isteam;
  final StoryIdentity? identity;
  final VoidCallback? onOpenRecorder;

  const DailyAudioSparkWidget({
    super.key,
    required this.palette,
    this.isteam = false,
    this.identity,
    this.onOpenRecorder,
  });

  @override
  State<DailyAudioSparkWidget> createState() => _DailyAudioSparkWidgetState();
}

class _DailyAudioSparkWidgetState extends State<DailyAudioSparkWidget> {
  final ValuesMatchService _matchService = ValuesMatchService();
  bool _hasAnsweredToday = false;
  int _promptIndex = 0;

  List<String> get _prompts => StoryAiAssistant.suggestDailySparkPrompts(
        isteam: widget.isteam,
        identity: widget.identity,
      );

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final prompts = _prompts;
    final currentPrompt = prompts[_promptIndex % prompts.length];

    return GlassCard(
      borderRadius: 22,
      borderGradient: StoryJobTheme.dnaCardBorder,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.mic_rounded,
                color: palette.cyanAccent,
                size: 16,
              ),
              const SizedBox(width: 8),
              Text(
                'TAGES-IMPULS · AUDIO',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                ),
              ),
              const Spacer(),
              if (prompts.length > 1)
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _promptIndex++);
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.surfaceElevated,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: palette.borderSubtle,
                        width: 0.7,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.refresh_rounded,
                          size: 12,
                          color: palette.cyanAccent,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Impuls',
                          style: TextStyle(
                            color: palette.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: palette.borderSubtle, width: 0.7),
                ),
                child: Text(
                  '30 Sek.',
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            currentPrompt,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _hasAnsweredToday
                    ? palette.surfaceElevated
                    : palette.cyanAccent.withValues(alpha: 0.16),
                foregroundColor: _hasAnsweredToday
                    ? palette.textSecondary
                    : palette.cyanAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(
                    color: _hasAnsweredToday
                        ? palette.borderSubtle
                        : palette.cyanAccent.withValues(alpha: 0.4),
                    width: 0.8,
                  ),
                ),
                elevation: 0,
              ),
              onPressed: () {
                HapticFeedback.selectionClick();
                _matchService.logInteraction(
                  eventType: 'daily_spark_tapped',
                  targetId: 'daily_prompt_reflection',
                  details: {'hasAnswered': _hasAnsweredToday},
                );

                if (!_hasAnsweredToday && widget.onOpenRecorder != null) {
                  widget.onOpenRecorder!();
                } else {
                  setState(() => _hasAnsweredToday = !_hasAnsweredToday);
                }
              },
              icon: Icon(
                _hasAnsweredToday
                    ? Icons.check_circle_rounded
                    : Icons.mic_rounded,
                size: 17,
              ),
              label: Text(
                _hasAnsweredToday
                    ? 'Heute eingesprochen'
                    : 'Antwort einsprechen',
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
