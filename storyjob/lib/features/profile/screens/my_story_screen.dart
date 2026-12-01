// lib/features/profile/screens/my_story_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/features/profile/screens/personal_data_screen.dart';
import 'package:storyjob/features/record/screens/story_recording_screen.dart';
import 'package:storyjob/features/settings/screens/settings_screen.dart';

class MyStoryScreen extends StatefulWidget {
  const MyStoryScreen({super.key});

  @override
  State<MyStoryScreen> createState() => _MyStoryScreenState();
}

class _MyStoryScreenState extends State<MyStoryScreen> {
  bool _isPlayingAudio = false;

  User? get _currentUser => FirebaseAuth.instance.currentUser;

  String _readString(Map<String, dynamic> data, String key, String fallback) {
    final raw = data[key];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return fallback;
  }

  List<String> _readStringList(dynamic raw, List<String> fallback) {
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

  Future<void> _toggleAudio(String? audioUrl) async {
    HapticFeedback.selectionClick();
    if (_isPlayingAudio) {
      await AudioService.stopAudio();
      if (mounted) setState(() => _isPlayingAudio = false);
      return;
    }

    final cleanUrl = audioUrl?.trim() ?? '';
    if (cleanUrl.isNotEmpty) {
      await AudioService.playAudio(cleanUrl);
      if (mounted) setState(() => _isPlayingAudio = true);
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'Noch keine Audio-Story hinterlegt.',
          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
        ),
        backgroundColor: StoryJobTheme.surfaceFor(context, elevated: true),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: StoryJobTheme.borderFor(context),
            width: 0.8,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    AudioService.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final uid = _currentUser?.uid;

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundBase,
      body: SafeArea(
        child: StreamBuilder(
          stream: uid != null && uid.isNotEmpty
              ? FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots()
              : null,
          builder: (context, snapshot) {
            final Map<String, dynamic> data =
                snapshot.data?.data() ?? <String, dynamic>{};

            final authName = _currentUser?.displayName?.trim();
            final name = _readString(
              data,
              'displayName',
              _readString(
                data,
                'name',
                (authName != null && authName.isNotEmpty)
                    ? authName
                    : 'Dein Profil',
              ),
            );
            final handle = _readString(data, 'handle', '@storyjob');
            final bio = _readString(
              data,
              'bio',
              'Macher mit Fokus auf Menschlichkeit, Eigenverantwortung und gelebte Teamkultur.',
            );
            final audioUrl = (data['audioStoryUrl'] as String?)?.trim();
            final durationSec =
                (data['audioDurationSeconds'] as num?)?.toInt() ?? 30;
            final values = _readStringList(
              data['values'],
              const [
                'Teamgeist',
                'Verlässlichkeit',
                'Eigenverantwortung',
                'Sinnstiftung',
              ],
            );
            final communities = _readStringList(
              data['communities'],
              const ['Ehrenamt & Engagement', 'Regionale Gemeinschaft'],
            );
            final profileVisibility =
                ((data['profileVisibilityPercent'] as num?)?.toDouble() ?? 95.0)
                    .clamp(0.0, 100.0);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18.0, 14.0, 18.0, 10.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: StoryJobTheme.surfaceFor(
                            context,
                            elevated: true,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: StoryJobTheme.borderFor(context),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              color: StoryJobTheme.accentSecondaryFor(context),
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'StoryJob',
                              style: TextStyle(
                                color: StoryJobTheme.textPrimaryFor(context),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Semantics(
                        label: 'Einstellungen öffnen',
                        button: true,
                        child: GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const SettingsScreen(),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: StoryJobTheme.surfaceFor(
                                context,
                                elevated: true,
                              ),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: StoryJobTheme.borderFor(context),
                                width: 0.8,
                              ),
                            ),
                            child: Icon(
                              Icons.settings_outlined,
                              color: StoryJobTheme.textSecondaryFor(context),
                              size: 19,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 6.0, 20.0, 12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deine Stärken-DNA',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w500,
                          color: StoryJobTheme.textSecondaryFor(context),
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Dein Werteprofil',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: StoryJobTheme.textPrimaryFor(context),
                          letterSpacing: -0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(18.0, 4.0, 18.0, 100.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GlassCard(
                          borderRadius: 22,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: StoryJobTheme.accentPrimaryFor(
                                        context,
                                      ).withValues(alpha: 0.14),
                                      border: Border.all(
                                        color: StoryJobTheme.accentPrimaryFor(
                                          context,
                                        ).withValues(alpha: 0.45),
                                        width: 0.9,
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.person_outline_rounded,
                                        color: Colors.white,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700,
                                            color: StoryJobTheme
                                                .textPrimaryFor(context),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          handle,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: StoryJobTheme
                                                .accentSecondaryFor(context),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Row(
                                          children: [
                                            const DecoratedBox(
                                              decoration: BoxDecoration(
                                                color: StoryJobTheme.mintSuccess,
                                                shape: BoxShape.circle,
                                              ),
                                              child: SizedBox(
                                                width: 7,
                                                height: 7,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Stärken-DNA aktiv',
                                              style: TextStyle(
                                                color: StoryJobTheme
                                                    .textSecondaryFor(context),
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Semantics(
                                    label:
                                        'Persönliche Daten und Profil bearbeiten',
                                    button: true,
                                    child: IconButton(
                                      icon: Icon(
                                        Icons.edit_outlined,
                                        color: StoryJobTheme.textSecondaryFor(
                                          context,
                                        ),
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.selectionClick();
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const PersonalDataScreen(),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              const Divider(
                                height: 1,
                                thickness: 0.8,
                                color: StoryJobTheme.cardBorder,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                bio,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: StoryJobTheme.textPrimaryFor(context),
                                  height: 1.45,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassCard(
                          borderRadius: 22,
                          borderGradient: StoryJobTheme.dnaCardBorder,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => _toggleAudio(audioUrl),
                                        child: Container(
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: StoryJobTheme
                                                    .accentSecondaryFor(
                                                        context)
                                                .withValues(alpha: 0.14),
                                            border: Border.all(
                                              color: StoryJobTheme
                                                      .accentSecondaryFor(
                                                          context)
                                                  .withValues(alpha: 0.40),
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Icon(
                                            _isPlayingAudio
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            color: StoryJobTheme
                                                .accentSecondaryFor(context),
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        '30-Sekunden Audio-Story (${durationSec}s)',
                                        style: TextStyle(
                                          color: StoryJobTheme.textPrimaryFor(
                                            context,
                                          ),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  GestureDetector(
                                    onTap: () {
                                      HapticFeedback.selectionClick();
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const StoryRecordingScreen(),
                                        ),
                                      );
                                    },
                                    child: Row(
                                      children: [
                                        Text(
                                          'Neu',
                                          style: TextStyle(
                                            color:
                                                StoryJobTheme.textSecondaryFor(
                                              context,
                                            ),
                                            fontSize: 12.5,
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color:
                                              StoryJobTheme.textSecondaryFor(
                                            context,
                                          ),
                                          size: 18,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              _buildNeonWaveform(
                                colors: [
                                  StoryJobTheme.accentPrimaryFor(context),
                                  StoryJobTheme.pinkMagenta,
                                ],
                                heights: const [
                                  6, 12, 18, 28, 38, 26, 16, 12, 10, 16, 24, 12,
                                ],
                              ),
                              const SizedBox(height: 12),
                              _buildNeonWaveform(
                                colors: [
                                  StoryJobTheme.pinkMagenta,
                                  StoryJobTheme.accentSecondaryFor(context),
                                ],
                                heights: const [
                                  10, 16, 22, 32, 20, 30, 24, 16, 12, 20, 14, 8,
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassCard(
                          borderRadius: 22,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.symmetric(
                            vertical: 20,
                            horizontal: 16,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _buildFitIndicator(
                                title: 'Werte-Match',
                                gradientColors: [
                                  StoryJobTheme.accentPrimaryFor(context),
                                  StoryJobTheme.pinkMagenta,
                                ],
                              ),
                              _buildFitIndicator(
                                title: 'Team-Fit',
                                gradientColors: [
                                  StoryJobTheme.accentSecondaryFor(context),
                                  StoryJobTheme.accentPrimaryFor(context),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        GlassCard(
                          borderRadius: 22,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Core Values',
                                style: TextStyle(
                                  color: StoryJobTheme.textPrimaryFor(context),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildValueChip(
                                      icon: Icons.groups_outlined,
                                      iconColor: StoryJobTheme.accentPrimaryFor(
                                        context,
                                      ),
                                      label: values[0],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildValueChip(
                                      icon: Icons.verified_user_outlined,
                                      iconColor:
                                          StoryJobTheme.accentSecondaryFor(
                                        context,
                                      ),
                                      label: values.length > 1
                                          ? values[1]
                                          : 'Verlässlichkeit',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildValueChip(
                                      icon: Icons.bolt_rounded,
                                      iconColor: StoryJobTheme.amberEnergy,
                                      label: values.length > 2
                                          ? values[2]
                                          : 'Eigenverantwortung',
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _buildValueChip(
                                      icon: Icons.favorite_border_rounded,
                                      iconColor: StoryJobTheme.pinkMagenta,
                                      label: values.length > 3
                                          ? values[3]
                                          : 'Sinnstiftung',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (communities.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          GlassCard(
                            borderRadius: 20,
                            hasNeonGlow: false,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Gemeinschaften & Praxis',
                                  style: TextStyle(
                                    color: StoryJobTheme.textPrimaryFor(
                                      context,
                                    ),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: communities.map((comm) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: StoryJobTheme.mintSuccess
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: StoryJobTheme.mintSuccess
                                              .withValues(alpha: 0.35),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.shield_outlined,
                                            size: 12,
                                            color: StoryJobTheme.mintSuccess,
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            comm,
                                            style: TextStyle(
                                              color:
                                                  StoryJobTheme.textPrimaryFor(
                                                context,
                                              ),
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        GlassCard(
                          borderRadius: 20,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'DNA-Entfaltung',
                                style: TextStyle(
                                  color: StoryJobTheme.textPrimaryFor(context),
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${profileVisibility.toInt()}% von deinem Profil sichtbar',
                                style: TextStyle(
                                  color: StoryJobTheme.textSecondaryFor(
                                    context,
                                  ),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  height: 7,
                                  width: double.infinity,
                                  color: Colors.white12,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: profileVisibility / 100.0,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          gradient: LinearGradient(
                                            colors: [
                                              StoryJobTheme.accentSecondaryFor(
                                                context,
                                              ),
                                              StoryJobTheme.pinkMagenta,
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Semantics(
                          label: 'Neue Audio-Story aufnehmen',
                          button: true,
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                HapticFeedback.selectionClick();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const StoryRecordingScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.mic_rounded, size: 20),
                              label: const Text(
                                'Neue Audio-Story aufnehmen',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    StoryJobTheme.accentPrimaryFor(context),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Widget _buildFitIndicator({
    required String title,
    required List<Color> gradientColors,
  }) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: StoryJobTheme.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 10),
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(colors: gradientColors),
              ),
              child: const Padding(
                padding: EdgeInsets.all(5),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: StoryJobTheme.cardSurface,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            const Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 26,
            ),
          ],
        ),
      ],
    );
  }

  static Widget _buildValueChip({
    required IconData icon,
    required Color iconColor,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: StoryJobTheme.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: StoryJobTheme.cardBorder,
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: StoryJobTheme.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _buildNeonWaveform({
    required List<Color> colors,
    required List<double> heights,
  }) {
    return ShaderMask(
      shaderCallback: (bounds) =>
          LinearGradient(colors: colors).createShader(bounds),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: heights.map((h) {
          return Container(
            width: 3.5,
            height: h,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(3),
            ),
          );
        }).toList(),
      ),
    );
  }
}