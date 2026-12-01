// lib/features/profile/screens/profile_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/features/navigation/widgets/story_app_bar.dart';
import 'package:storyjob/features/messages/screens/story_dialog_screen.dart';
import 'package:storyjob/features/record/screens/video_recording_screen.dart';

class ProfileDetailScreen extends StatefulWidget {
  final String userId;
  final Map<String, dynamic>? profileData;

  const ProfileDetailScreen({
    super.key,
    this.userId = 'default_user_01',
    this.profileData,
  });

  @override
  State<ProfileDetailScreen> createState() => _ProfileDetailScreenState();
}

class _ProfileDetailScreenState extends State<ProfileDetailScreen>
    with TickerProviderStateMixin {
  bool _isPlayingVoiceStory = false;
  late AnimationController _pulseController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
  }

  @override
  void dispose() {
    AudioService.stopAudio();
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  String _readString(List<String> keys, String fallback) {
    final map = widget.profileData;
    if (map == null) return fallback;
    for (final key in keys) {
      final raw = map[key];
      if (raw is String && raw.trim().isNotEmpty) {
        return raw.trim();
      }
    }
    return fallback;
  }

  int _readInt(List<String> keys, int fallback) {
    final map = widget.profileData;
    if (map == null) return fallback;
    for (final key in keys) {
      final raw = map[key];
      if (raw is int) return raw;
      if (raw is num) return raw.toInt();
    }
    return fallback;
  }

  List<String> _readStringList(String key, List<String> fallback) {
    final raw = widget.profileData?[key];
    if (raw is List) {
      final parsed = raw
          .where((e) => e != null)
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return fallback;
  }

  Future<void> _toggleVoiceStory(String? audioUrl) async {
    HapticFeedback.selectionClick();

    if (_isPlayingVoiceStory) {
      await AudioService.stopAudio();
      if (!mounted) return;
      setState(() {
        _isPlayingVoiceStory = false;
        _pulseController.stop();
        _waveController.stop();
      });
    } else {
      final cleanUrl = audioUrl?.trim() ?? '';
      if (cleanUrl.isNotEmpty) {
        await AudioService.playAudio(cleanUrl);
      }
      if (!mounted) return;
      setState(() {
        _isPlayingVoiceStory = true;
        _pulseController.repeat(reverse: true);
        _waveController.repeat();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String name = _readString(
      const ['name', 'displayName'],
      'Alex Weber',
    );
    final String quote = _readString(
      const ['quote', 'tagline'],
      'Ich möchte sinnstiftende Ideen und Technologie nachhaltig verbinden.',
    );
    final String? audioUrl = _readString(
      const ['audioPitchUrl', 'audioStoryUrl', 'audioUrl'],
      '',
    ).isEmpty
        ? null
        : _readString(
            const ['audioPitchUrl', 'audioStoryUrl', 'audioUrl'],
            '',
          );

    final int matchRate = _readInt(const ['matchRate'], 88);
    final int visibilityPercent =
        _readInt(const ['visibilityPercent'], 87).clamp(0, 100);

    final List<String> interests = _readStringList(
      'interests',
      const ['KI', 'Nachhaltigkeit', 'Community', 'UX Design'],
    );
    final List<String> values = _readStringList(
      'values',
      const ['Verantwortung', 'Eigeninitiative', 'Transparenz'],
    );
    final List<String> communities = _readStringList(
      'communities',
      const ['Freiwillige Feuerwehr', 'Katastrophenschutz'],
    );

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundBase,
      appBar: const StoryAppBar(),
      body: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deine Stärken-DNA',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: StoryJobTheme.textPrimaryFor(context),
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Dein Werteprofil',
                        style: TextStyle(
                          fontSize: 13,
                          color: StoryJobTheme.textSecondaryFor(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GlassCard(
                        borderRadius: 20,
                        hasNeonGlow: false,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            GestureDetector(
                              onTap: () => _toggleVoiceStory(audioUrl),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white12,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white24,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Icon(
                                      _isPlayingVoiceStory
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '30 sec',
                                    style: TextStyle(
                                      color:
                                          StoryJobTheme.textPrimaryFor(context),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  color: StoryJobTheme.accentSecondaryFor(
                                    context,
                                  ),
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '30 sec',
                                  style: TextStyle(
                                    color:
                                        StoryJobTheme.textSecondaryFor(context),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassCard(
                        borderRadius: 20,
                        hasNeonGlow: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildMiniFitRing(
                              label: 'Team-Fit',
                              outerColor:
                                  StoryJobTheme.accentSecondaryFor(context),
                              innerColor:
                                  StoryJobTheme.accentPrimaryFor(context),
                            ),
                            _buildMiniFitRing(
                              label: 'Wellenlänge',
                              outerColor: StoryJobTheme.amberEnergy,
                              innerColor: StoryJobTheme.pinkMagenta,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GlassCard(
                  borderRadius: 22,
                  borderGradient: StoryJobTheme.dnaCardBorder,
                  hasNeonGlow: false,
                  padding: const EdgeInsets.all(12),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          height: 260,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: StoryJobTheme.surfaceFor(
                              context,
                              elevated: true,
                            ),
                            image: const DecorationImage(
                              image: AssetImage(
                                'assets/images/placeholder_pitch.png',
                              ),
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Colors.black.withValues(alpha: 0.20),
                                  Colors.black.withValues(alpha: 0.85),
                                ],
                                stops: const [0.3, 0.6, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 10,
                        right: 10,
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const VideoRecordingScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.55),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white24,
                                width: 0.8,
                              ),
                            ),
                            child: const Icon(
                              Icons.videocam_outlined,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.skip_previous_rounded,
                            color: Colors.white70,
                            size: 22,
                          ),
                          const SizedBox(width: 12),
                          _buildFloatingWave(),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => _toggleVoiceStory(audioUrl),
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.black.withValues(alpha: 0.45),
                                border: Border.all(
                                  color: Colors.white70,
                                  width: 1.0,
                                ),
                              ),
                              child: Icon(
                                _isPlayingVoiceStory
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          _buildFloatingWave(),
                          const SizedBox(width: 12),
                          const Icon(
                            Icons.skip_next_rounded,
                            color: Colors.white70,
                            size: 22,
                          ),
                        ],
                      ),
                      Positioned(
                        bottom: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildVideoTag('Teamgeist'),
                            const SizedBox(width: 8),
                            _buildVideoTag('Sinnstiftung'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildValueCard(
                        icon: Icons.shield_outlined,
                        color: StoryJobTheme.accentPrimaryFor(context),
                        title: 'Verlässlichkeit',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildValueCard(
                        icon: Icons.person_pin_outlined,
                        color: StoryJobTheme.amberEnergy,
                        title: 'Eigenverantwortung',
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildValueCard(
                        icon: Icons.groups_outlined,
                        color: StoryJobTheme.accentSecondaryFor(context),
                        title: 'Teamgeist',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: GlassCard(
                        borderRadius: 18,
                        hasNeonGlow: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.fingerprint_rounded,
                              color: StoryJobTheme.accentSecondaryFor(context),
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'DNA-Entfaltung',
                                    style: TextStyle(
                                      color: StoryJobTheme.textPrimaryFor(
                                        context,
                                      ),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Einzelprofil',
                                    style: TextStyle(
                                      color: StoryJobTheme.textSecondaryFor(
                                        context,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GlassCard(
                        borderRadius: 18,
                        hasNeonGlow: false,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                value: visibilityPercent / 100.0,
                                strokeWidth: 2.5,
                                backgroundColor: Colors.white12,
                                valueColor:
                                    const AlwaysStoppedAnimation<Color>(
                                  StoryJobTheme.mintSuccess,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$visibilityPercent% Sichtbarkeit',
                                    style: TextStyle(
                                      color: StoryJobTheme.textPrimaryFor(
                                        context,
                                      ),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Einzelprofil',
                                    style: TextStyle(
                                      color: StoryJobTheme.textSecondaryFor(
                                        context,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _buildSectionCard(
                  title: 'Gelebte Werte & Haltung',
                  icon: Icons.favorite_border_rounded,
                  items: values,
                  chipColor: StoryJobTheme.champagneGold,
                ),
                const SizedBox(height: 12),
                if (communities.isNotEmpty) ...[
                  _buildSectionCard(
                    title: 'Gemeinschaft & Engagement',
                    icon: Icons.volunteer_activism_outlined,
                    items: communities,
                    chipColor: StoryJobTheme.emeraldGreen,
                  ),
                  const SizedBox(height: 12),
                ],
                _buildSectionCard(
                  title: 'Themen & Interessen',
                  icon: Icons.interests_outlined,
                  items: interests,
                  chipColor: StoryJobTheme.accentSecondaryFor(context),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: StoryJobTheme.accentPrimaryFor(context),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      final cleanChatId =
                          'chat_${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_')}';

                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => StoryDialogScreen(
                            chatId: cleanChatId,
                            targetName: name,
                            roleContext: quote,
                            matchScore: '$matchRate%',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.forum_outlined, size: 18),
                    label: const Text(
                      'Dialog auf Augenhöhe starten',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _buildMiniFitRing({
    required String label,
    required Color outerColor,
    required Color innerColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(colors: [outerColor, innerColor, outerColor]),
          ),
          child: const Padding(
            padding: EdgeInsets.all(3.0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: StoryJobTheme.cardSurface,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: StoryJobTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  static Widget _buildValueCard({
    required IconData icon,
    required Color color,
    required String title,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: StoryJobTheme.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: color.withValues(alpha: 0.30),
          width: 0.8,
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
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
    );
  }

  static Widget _buildVideoTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white24, width: 0.8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  static Widget _buildFloatingWave() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: const [6, 12, 18, 10, 14].map((h) {
        return Container(
          width: 2.5,
          height: h.toDouble(),
          margin: const EdgeInsets.symmetric(horizontal: 1.5),
          decoration: BoxDecoration(
            color: Colors.white70,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required List<String> items,
    required Color chipColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: StoryJobTheme.surfaceFor(context, elevated: true),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: StoryJobTheme.borderFor(context),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: chipColor, size: 18),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: StoryJobTheme.textPrimaryFor(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) {
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: chipColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: chipColor.withValues(alpha: 0.30),
                    width: 0.8,
                  ),
                ),
                child: Text(
                  item,
                  style: TextStyle(
                    color: StoryJobTheme.textPrimaryFor(context),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}