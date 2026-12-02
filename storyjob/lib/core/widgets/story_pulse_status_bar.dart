// lib/core/widgets/story_pulse_status_bar.dart
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/features/feed/models/story_model.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/messages/screens/story_dialog_screen.dart';

enum PulseMediaKind { text, image, video }

class PulseStatusItem {
  final String id;
  final String name;
  final String roleOrTag;
  final String timeAgo;
  final String message;
  final String ecosystemBadge;
  final Color accentColor;
  final PulseMediaKind mediaKind;
  final String? mediaUrl;
  final XFile? localMediaFile;
  final String? avatarUrl;
  bool isSeen;

  PulseStatusItem({
    required this.id,
    required this.name,
    required this.roleOrTag,
    required this.timeAgo,
    required this.message,
    required this.ecosystemBadge,
    required this.accentColor,
    this.mediaKind = PulseMediaKind.text,
    this.mediaUrl,
    this.localMediaFile,
    this.avatarUrl,
    this.isSeen = false,
  });

  factory PulseStatusItem.fromStoryModel(
    StoryModel story, {
    required bool isteamViewer,
  }) {
    final bool isTeamStory = story.organizationName != null &&
        story.organizationName!.trim().isNotEmpty;
    final accent =
        isTeamStory ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;
    final badge = isTeamStory
        ? 'TEAM • ${story.category.isNotEmpty ? story.category : 'Kultur'}'
        : 'TALENT • ${story.category.isNotEmpty ? story.category : 'DNA'}';

    final hasAvatar = story.userAvatarUrl.trim().isNotEmpty;

    return PulseStatusItem(
      id: story.id,
      name: story.userName.isNotEmpty ? story.userName : 'StoryJob',
      roleOrTag: isTeamStory
          ? '${story.organizationName} • ${story.category}'
          : (story.category.isNotEmpty
              ? 'Einzelprofil • ${story.category}'
              : 'Einzelprofil'),
      timeAgo: story.formattedDuration,
      message: story.values.isNotEmpty
          ? 'Werte im Fokus: ${story.values.take(3).join(' • ')}'
          : (story.category.isNotEmpty
              ? 'Aktueller Impuls aus ${story.category}'
              : 'Aktuelle Voice-Story im Feed'),
      ecosystemBadge: badge,
      accentColor: isteamViewer ? accent : accent,
      mediaKind: PulseMediaKind.text,
      mediaUrl: null,
      avatarUrl: hasAvatar ? story.userAvatarUrl : null,
      isSeen: false,
    );
  }
}

/// KI-gestützte Formulierungshilfe auf Basis realer Identity-Daten (ohne Demo/Fake).
class StoryAiAssistant {
  static List<String> suggestPulsePrompts({
    required bool isteam,
    StoryIdentity? identity,
    String? focusCategory,
  }) {
    final values = identity?.values ?? const <String>[];
    final strengths = identity?.strengths ?? const <String>[];
    final interests = identity?.interests ?? const <String>[];

    final primaryValue = values.isNotEmpty ? values.first : null;
    final secondaryValue = values.length > 1 ? values[1] : null;
    final primaryStrength = strengths.isNotEmpty ? strengths.first : null;
    final primaryInterest = interests.isNotEmpty ? interests.first : null;

    if (isteam) {
      return [
        if (primaryValue != null)
          'In unserem Team leben wir $primaryValue im Alltag – wir freuen uns auf Menschen, die das teilen.',
        if (primaryInterest != null)
          'Aktueller Fokus bei uns: $primaryInterest & echte Zusammenarbeit auf Augenhöhe.',
        if (focusCategory != null && focusCategory != 'Alle')
          'Einblick in unseren Bereich „$focusCategory“ – offen für ehrlichen Austausch.',
        'Wir bieten Raum für Entwicklung, klare Haltung und ein verlässliches Miteinander.',
      ];
    }

    return [
      if (primaryValue != null && secondaryValue != null)
        'Mir sind $primaryValue und $secondaryValue wichtig – ich suche ein Team mit echter Passung.',
      if (primaryValue != null)
        'Meine Haltung: $primaryValue leben und gemeinsam etwas Sinnvolles aufbauen.',
      if (primaryStrength != null)
        'Meine Stärke im Alltag: $primaryStrength – offen für spannende Wege und Gespräche.',
      if (focusCategory != null && focusCategory != 'Alle')
        'Aktuell besonders bewegt mich das Thema „$focusCategory“.',
    ];
  }

  static List<String> suggestDailySparkPrompts({
    required bool isteam,
    StoryIdentity? identity,
  }) {
    final values = identity?.values ?? const <String>[];
    final goals = identity?.goals ?? const <String>[];

    final v = values.isNotEmpty ? values.first : null;
    final g = goals.isNotEmpty ? goals.first : null;

    if (isteam) {
      return [
        v != null
            ? '„Woran habt ihr diese Woche gemerkt, dass $v euer Team wirklich trägt?“'
            : '„Welcher Moment hat euer Team diese Woche besonders zusammengeschweißt?“',
        g != null
            ? '„Wie arbeitet ihr gemeinsam auf euer Ziel ‚$g‘ hin – und wer passt dazu?“'
            : '„Was macht die Zusammenarbeit in eurem Team gerade so stimmig?“',
      ];
    }

    return [
      v != null
          ? '„Wann hast du diese Woche gespürt, dass $v für dich im Alltag den Unterschied macht?“'
          : '„Was hat dir diese Woche bei deiner Arbeit oder einem Projekt echte Energie gegeben?“',
      g != null
          ? '„Was ist dein nächster Schritt in Richtung ‚$g‘ – und worauf hast du richtig Lust?“'
          : '„Welche Aufgabe oder Situation zeigt am besten, wie du tickst?“',
    ];
  }
}

class StoryPulseStatusBar extends StatefulWidget {
  final bool isteam;
  final String currentUserName;
  final StoryIdentity? userIdentity;
  final String? selectedCategory;
  final List<StoryModel> liveStories;

  const StoryPulseStatusBar({
    super.key,
    required this.isteam,
    required this.currentUserName,
    this.userIdentity,
    this.selectedCategory,
    this.liveStories = const [],
  });

  @override
  State<StoryPulseStatusBar> createState() => _StoryPulseStatusBarState();
}

class _StoryPulseStatusBarState extends State<StoryPulseStatusBar> {
  final ImagePicker _imagePicker = ImagePicker();
  PulseStatusItem? _ownStatus;
  final Set<String> _seenIds = <String>{};

  List<PulseStatusItem> _buildLiveItems() {
    final roleFiltered = widget.liveStories.where((s) {
      final hasOrg =
          s.organizationName != null && s.organizationName!.trim().isNotEmpty;
      return widget.isteam ? !hasOrg : hasOrg;
    }).toList();

    final sourceList =
        roleFiltered.isNotEmpty ? roleFiltered : widget.liveStories;

    return sourceList.take(10).map((story) {
      final item = PulseStatusItem.fromStoryModel(
        story,
        isteamViewer: widget.isteam,
      );
      item.isSeen = _seenIds.contains(item.id);
      return item;
    }).toList();
  }

  Future<void> _openComposer() async {
    HapticFeedback.selectionClick();
    final controller = TextEditingController(text: _ownStatus?.message ?? '');
    PulseMediaKind pickedKind = _ownStatus?.mediaKind ?? PulseMediaKind.text;
    XFile? pickedFile = _ownStatus?.localMediaFile;

    final aiSuggestions = StoryAiAssistant.suggestPulsePrompts(
      isteam: widget.isteam,
      identity: widget.userIdentity,
      focusCategory: widget.selectedCategory,
    );

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> pickPhoto() async {
              final file = await _imagePicker.pickImage(
                source: ImageSource.gallery,
                imageQuality: 85,
              );
              if (file != null) {
                setModalState(() {
                  pickedKind = PulseMediaKind.image;
                  pickedFile = file;
                });
              }
            }

            Future<void> pickVideo() async {
              final file = await _imagePicker.pickVideo(
                source: ImageSource.gallery,
                maxDuration: const Duration(seconds: 30),
              );
              if (file != null) {
                setModalState(() {
                  pickedKind = PulseMediaKind.video;
                  pickedFile = file;
                });
              }
            }

            return Padding(
              padding:
                  EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
                decoration: BoxDecoration(
                  color: StoryJobTheme.cardSurfaceElevated,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(24)),
                  border: Border(
                    top: BorderSide(
                      color: Colors.white.withValues(alpha: 0.14),
                      width: 0.9,
                    ),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        widget.isteam
                            ? '24h Team-Impuls (Bild, Video oder Wort)'
                            : '24h DNA-Impuls (Bild, Video oder Wort)',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: StoryJobTheme.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: pickPhoto,
                              icon: const Icon(Icons.photo_rounded, size: 17),
                              label: const Text(
                                'Foto wählen',
                                style: TextStyle(fontSize: 12.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: StoryJobTheme.cyanAccent,
                                side: BorderSide(
                                  color: pickedKind == PulseMediaKind.image
                                      ? StoryJobTheme.cyanAccent
                                      : StoryJobTheme.cardBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: pickVideo,
                              icon:
                                  const Icon(Icons.videocam_rounded, size: 17),
                              label: const Text(
                                'Video wählen',
                                style: TextStyle(fontSize: 12.5),
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: StoryJobTheme.primaryViolet,
                                side: BorderSide(
                                  color: pickedKind == PulseMediaKind.video
                                      ? StoryJobTheme.primaryViolet
                                      : StoryJobTheme.cardBorder,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (pickedFile != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: StoryJobTheme.cardSurface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: StoryJobTheme.cyanAccent
                                  .withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                pickedKind == PulseMediaKind.video
                                    ? Icons.videocam_rounded
                                    : Icons.image_rounded,
                                size: 16,
                                color: StoryJobTheme.cyanAccent,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  pickedFile!.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: StoryJobTheme.textPrimary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  setModalState(() {
                                    pickedFile = null;
                                    pickedKind = PulseMediaKind.text;
                                  });
                                },
                                child: const Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: StoryJobTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: const [
                          Icon(
                            Icons.auto_awesome_rounded,
                            size: 14,
                            color: StoryJobTheme.cyanAccent,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'KI-Formulierungshilfe aus deiner Haltung',
                            style: TextStyle(
                              color: StoryJobTheme.cyanAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: aiSuggestions.map((prompt) {
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              controller.text = prompt;
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: StoryJobTheme.cardSurface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: StoryJobTheme.cardBorder,
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                prompt,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: StoryJobTheme.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: controller,
                        maxLines: 3,
                        maxLength: 160,
                        style: const TextStyle(
                          color: StoryJobTheme.textPrimary,
                          fontSize: 14,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Kurzer 24h-Impuls...',
                          hintStyle:
                              const TextStyle(color: StoryJobTheme.textMuted),
                          filled: true,
                          fillColor: StoryJobTheme.backgroundBase,
                          counterStyle: const TextStyle(
                            color: StoryJobTheme.textMuted,
                            fontSize: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: StoryJobTheme.cardBorder,
                              width: 0.8,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: StoryJobTheme.cardBorder,
                              width: 0.8,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: StoryJobTheme.cyanAccent
                                  .withValues(alpha: 0.75),
                              width: 0.9,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 46,
                        child: ElevatedButton(
                          onPressed: () {
                            final text = controller.text.trim();
                            if (text.isEmpty && pickedFile == null) return;
                            HapticFeedback.selectionClick();
                            setState(() {
                              _ownStatus = PulseStatusItem(
                                id: 'own_status',
                                name: widget.currentUserName,
                                roleOrTag: widget.isteam
                                    ? 'Team-Profil • 24h aktiv'
                                    : 'Einzelprofil • 24h aktiv',
                                timeAgo: 'Gerade eben',
                                message: text.isNotEmpty
                                    ? text
                                    : (pickedKind == PulseMediaKind.video
                                        ? 'Video-Impuls geteilt'
                                        : 'Foto-Impuls geteilt'),
                                ecosystemBadge: widget.isteam
                                    ? 'TEAM • 24h Impuls'
                                    : 'TALENT • 24h Impuls',
                                accentColor: widget.isteam
                                    ? StoryJobTheme.primaryViolet
                                    : StoryJobTheme.cyanAccent,
                                mediaKind: pickedKind,
                                localMediaFile: pickedFile,
                                isSeen: false,
                              );
                            });
                            Navigator.pop(ctx);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: StoryJobTheme.cyanAccent,
                            foregroundColor: const Color(0xFF0A0B10),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          child: const Text(
                            'Für 24 Std. veröffentlichen',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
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
      );
    } finally {
      controller.dispose();
    }
  }

  void _openStatusViewer(PulseStatusItem item, {bool isOwn = false}) {
    HapticFeedback.selectionClick();
    setState(() {
      item.isSeen = true;
      _seenIds.add(item.id);
    });

    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black87,
        pageBuilder: (_, __, ___) => _PulseStatusViewerOverlay(
          item: item,
          isOwn: isOwn,
          isteamViewer: widget.isteam,
          onEditOwn: () {
            Navigator.pop(context);
            _openComposer();
          },
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent =
        widget.isteam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;
    final items = _buildLiveItems();

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            StoryJobTheme.cardSurfaceElevated.withValues(alpha: 0.92),
            StoryJobTheme.cardSurface.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: accent.withValues(alpha: 0.28),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.isteam
                    ? '24h Impulse aus Talent & DNA'
                    : '24h Impulse aus Teams & Kultur',
                style: const TextStyle(
                  color: StoryJobTheme.textPrimary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '24h Bild • Video • Impuls',
                  style: TextStyle(
                    color: accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              physics: const ClampingScrollPhysics(),
              children: [
                _buildOwnCircle(),
                const SizedBox(width: 14),
                if (items.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        widget.isteam
                            ? 'Noch keine aktuellen 24h-Impulse von Talenten – teile euren ersten Team-Impuls.'
                            : 'Noch keine aktuellen 24h-Team-Impulse – teile deinen eigenen Impuls.',
                        style: const TextStyle(
                          color: StoryJobTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                else
                  ...items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: _buildFeedCircle(item),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradientRing({
    required Widget child,
    required bool active,
    required Color accent,
  }) {
    return Container(
      width: 64,
      height: 64,
      padding: const EdgeInsets.all(2.4),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: active
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  StoryJobTheme.cyanAccent,
                  StoryJobTheme.primaryViolet,
                ],
              )
            : null,
        color: active ? null : Colors.white.withValues(alpha: 0.16),
        boxShadow: active
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.25),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: StoryJobTheme.backgroundBase,
          shape: BoxShape.circle,
        ),
        child: ClipOval(child: child),
      ),
    );
  }

  Widget _buildOwnCircle() {
    final bool hasStatus = _ownStatus != null;
    final accent =
        widget.isteam ? StoryJobTheme.primaryViolet : StoryJobTheme.cyanAccent;

    Widget inner = Container(
      color: StoryJobTheme.cardSurfaceElevated,
      child: Icon(
        widget.isteam ? Icons.groups_rounded : Icons.person_outline_rounded,
        color: StoryJobTheme.textPrimary,
        size: 24,
      ),
    );

    if (hasStatus && _ownStatus!.localMediaFile != null) {
      if (_ownStatus!.mediaKind == PulseMediaKind.image && !kIsWeb) {
        inner = Image.file(
          File(_ownStatus!.localMediaFile!.path),
          fit: BoxFit.cover,
        );
      } else if (_ownStatus!.mediaKind == PulseMediaKind.video) {
        inner = Container(
          color: StoryJobTheme.cardSurfaceElevated,
          child: Icon(
            Icons.play_circle_fill_rounded,
            color: accent,
            size: 28,
          ),
        );
      }
    }

    return GestureDetector(
      onTap: () {
        if (hasStatus) {
          _openStatusViewer(_ownStatus!, isOwn: true);
        } else {
          _openComposer();
        }
      },
      onLongPress: _openComposer,
      child: SizedBox(
        width: 70,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _buildGradientRing(
                  active: hasStatus,
                  accent: accent,
                  child: inner,
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: GestureDetector(
                    onTap: _openComposer,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            StoryJobTheme.cyanAccent,
                            StoryJobTheme.primaryViolet,
                          ],
                        ),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: StoryJobTheme.backgroundBase,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.isteam ? 'Team-24h' : 'Dein 24h',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: StoryJobTheme.textPrimary,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeedCircle(PulseStatusItem item) {
    final imageUrl = item.mediaUrl ?? item.avatarUrl;
    final hasImage = imageUrl != null && imageUrl.trim().isNotEmpty;

    return GestureDetector(
      onTap: () => _openStatusViewer(item),
      child: SizedBox(
        width: 70,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                _buildGradientRing(
                  active: !item.isSeen,
                  accent: item.accentColor,
                  child: hasImage
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _buildInitialAvatar(item),
                        )
                      : _buildInitialAvatar(item),
                ),
                if (item.mediaKind != PulseMediaKind.text)
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: StoryJobTheme.cardSurfaceElevated,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: item.accentColor.withValues(alpha: 0.7),
                          width: 1,
                        ),
                      ),
                      child: Icon(
                        item.mediaKind == PulseMediaKind.video
                            ? Icons.videocam_rounded
                            : Icons.photo_rounded,
                        size: 11,
                        color: item.accentColor,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: item.isSeen
                    ? StoryJobTheme.textMuted
                    : StoryJobTheme.textPrimary,
                fontSize: 11,
                fontWeight: item.isSeen ? FontWeight.w400 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInitialAvatar(PulseStatusItem item) {
    return Container(
      color: StoryJobTheme.cardSurfaceElevated,
      child: Center(
        child: Text(
          item.name.isNotEmpty ? item.name.substring(0, 1).toUpperCase() : 'S',
          style: TextStyle(
            color: item.isSeen ? StoryJobTheme.textSecondary : item.accentColor,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PulseStatusViewerOverlay extends StatefulWidget {
  final PulseStatusItem item;
  final bool isOwn;
  final bool isteamViewer;
  final VoidCallback onEditOwn;

  const _PulseStatusViewerOverlay({
    required this.item,
    required this.isOwn,
    required this.isteamViewer,
    required this.onEditOwn,
  });

  @override
  State<_PulseStatusViewerOverlay> createState() =>
      _PulseStatusViewerOverlayState();
}

class _PulseStatusViewerOverlayState extends State<_PulseStatusViewerOverlay> {
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    if (widget.item.mediaKind == PulseMediaKind.video) {
      if (widget.item.localMediaFile != null && !kIsWeb) {
        _videoController = VideoPlayerController.file(
          File(widget.item.localMediaFile!.path),
        )..initialize().then((_) {
            if (mounted) {
              setState(() {});
              _videoController?.setLooping(true);
              _videoController?.play();
            }
          });
      } else if (widget.item.mediaUrl != null &&
          widget.item.mediaUrl!.isNotEmpty) {
        _videoController = VideoPlayerController.networkUrl(
          Uri.parse(widget.item.mediaUrl!),
        )..initialize().then((_) {
            if (mounted) {
              setState(() {});
              _videoController?.setLooping(true);
              _videoController?.play();
            }
          });
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  void _replyWithImpulse(BuildContext context, String quickReply) {
    HapticFeedback.selectionClick();
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StoryDialogScreen(
          chatId: 'status_${widget.item.id}',
          targetName: widget.item.name,
          roleContext: 'Antwort auf 24h-Impuls: „$quickReply“',
          matchScore: widget.item.ecosystemBadge,
        ),
      ),
    );
  }

  Widget _buildMediaContent() {
    if (widget.item.mediaKind == PulseMediaKind.video &&
        _videoController != null &&
        _videoController!.value.isInitialized) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: AspectRatio(
          aspectRatio: _videoController!.value.aspectRatio,
          child: VideoPlayer(_videoController!),
        ),
      );
    }

    if (widget.item.localMediaFile != null &&
        widget.item.mediaKind == PulseMediaKind.image &&
        !kIsWeb) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.file(
          File(widget.item.localMediaFile!.path),
          height: 240,
          width: double.infinity,
          fit: BoxFit.cover,
        ),
      );
    }

    if (widget.item.mediaUrl != null &&
        widget.item.mediaUrl!.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.network(
          widget.item.mediaUrl!,
          height: 240,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final quickReplies = widget.isteamViewer
        ? [
            'Starker 24h-Impuls – Lust auf ein Gespräch?',
            'Passt gut zu unserer Team-Kultur',
          ]
        : [
            'Spannender 24h-Einblick ins Team',
            'Das deckt sich gut mit meinen Werten',
          ];

    return Scaffold(
      backgroundColor: const Color(0xFF07090F).withValues(alpha: 0.96),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              widget.item.accentColor.withValues(alpha: 0.16),
                          border: Border.all(
                            color:
                                widget.item.accentColor.withValues(alpha: 0.5),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          widget.item.name.isNotEmpty
                              ? widget.item.name.substring(0, 1).toUpperCase()
                              : 'S',
                          style: TextStyle(
                            color: widget.item.accentColor,
                            fontWeight: FontWeight.w700,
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
                                Text(
                                  widget.item.name,
                                  style: const TextStyle(
                                    color: StoryJobTheme.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  widget.item.timeAgo,
                                  style: const TextStyle(
                                    color: StoryJobTheme.textMuted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              widget.item.roleOrTag,
                              style: const TextStyle(
                                color: StoryJobTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: StoryJobTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: StoryJobTheme.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: widget.item.accentColor.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                widget.item.accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            widget.item.ecosystemBadge,
                            style: TextStyle(
                              color: widget.item.accentColor,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildMediaContent(),
                        if (widget.item.mediaKind != PulseMediaKind.text)
                          const SizedBox(height: 16),
                        Text(
                          '„${widget.item.message}“',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: StoryJobTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (widget.isOwn)
                    SizedBox(
                      height: 46,
                      child: OutlinedButton.icon(
                        onPressed: widget.onEditOwn,
                        icon: const Icon(Icons.edit_outlined, size: 17),
                        label: const Text('Eigenen 24h-Impuls aktualisieren'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StoryJobTheme.textPrimary,
                          side: const BorderSide(
                            color: StoryJobTheme.cardBorder,
                            width: 0.9,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                          ),
                        ),
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Direkt auf diesen Impuls reagieren:',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: StoryJobTheme.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...quickReplies.map(
                          (reply) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ElevatedButton(
                              onPressed: () =>
                                  _replyWithImpulse(context, reply),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    StoryJobTheme.cardSurfaceElevated,
                                foregroundColor: StoryJobTheme.textPrimary,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 13,
                                  horizontal: 16,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                  side: BorderSide(
                                    color: widget.item.accentColor
                                        .withValues(alpha: 0.35),
                                    width: 0.8,
                                  ),
                                ),
                              ),
                              child: Text(
                                reply,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
