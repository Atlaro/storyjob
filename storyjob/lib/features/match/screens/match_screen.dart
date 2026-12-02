// lib/features/match/screens/match_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/messages/screens/story_dialog_screen.dart';

class StoryMatchDetailScreen extends StatefulWidget {
  final Map<String, dynamic> matchData;

  const StoryMatchDetailScreen({
    super.key,
    required this.matchData,
  });

  @override
  State<StoryMatchDetailScreen> createState() => _StoryMatchDetailScreenState();
}

class _StoryMatchDetailScreenState extends State<StoryMatchDetailScreen> {
  bool _isPlaying = false;
  bool _isBookmarked = false;

  String? get _cleanAudioUrl {
    final raw = widget.matchData['audioUrl'] as String?;
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  List<String> _parseStringList(dynamic raw) {
    if (raw is List) {
      return raw
          .where((e) => e != null)
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }

  bool _ensureAccountForDialog() {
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

  Future<void> _toggleAudio(StoryJobPalette palette) async {
    HapticFeedback.selectionClick();
    if (_isPlaying) {
      await AudioService.stopAudio();
      if (mounted) setState(() => _isPlaying = false);
      return;
    }

    final audioUrl = _cleanAudioUrl;
    if (audioUrl == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Für diesen Einblick liegt aktuell keine Audio-Spur vor.',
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
      return;
    }

    try {
      await AudioService.playAudio(audioUrl);
      if (mounted) setState(() => _isPlaying = true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Audio konnte gerade nicht gestartet werden.',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12.5,
            ),
          ),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Widget _buildAnchorRatioLine(
    StoryJobPalette palette,
    int pillarCount,
    int benefitCount,
  ) {
    final total = mathMaxInt(pillarCount + benefitCount, 1);
    final ratio = (pillarCount / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'ANKERPUNKTE & RAHMEN',
              style: TextStyle(
                color: palette.textMuted,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '$pillarCount / $total',
              style: TextStyle(
                color: palette.cyanAccent,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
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

  int mathMaxInt(int a, int b) => a > b ? a : b;

  @override
  void dispose() {
    AudioService.stopAudio();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final team =
        (widget.matchData['team'] as String?)?.trim().isNotEmpty == true
            ? (widget.matchData['team'] as String).trim()
            : 'Team';
    final role =
        (widget.matchData['role'] as String?)?.trim().isNotEmpty == true
            ? (widget.matchData['role'] as String).trim()
            : 'Zusammenarbeit & Alltag';
    final rawScore = widget.matchData['matchScore'];
    final resonanceLevel =
        rawScore != null ? 'Hohe Resonanz' : 'Gemeinsame Basis';
    final dialogMatchScore = rawScore != null ? '$rawScore' : 'Resonanz';
    final resonanceReason = (widget.matchData['resonanceReason'] as String?)
                ?.trim()
                .isNotEmpty ==
            true
        ? (widget.matchData['resonanceReason'] as String).trim()
        : 'Gemeinsame Ankerpunkte, Verlässlichkeit und Austausch auf Augenhöhe.';
    final resonancePillars =
        _parseStringList(widget.matchData['resonancePillars']);
    final cultureAudioSnippet =
        (widget.matchData['cultureAudioSnippet'] as String?)
                    ?.trim()
                    .isNotEmpty ==
                true
            ? (widget.matchData['cultureAudioSnippet'] as String).trim()
            : '„Einblick in unsere Zusammenarbeit, Arbeitsweise und Haltung.“';
    final cultureAudioDuration =
        (widget.matchData['cultureAudioDuration'] as String?)
                    ?.trim()
                    .isNotEmpty ==
                true
            ? (widget.matchData['cultureAudioDuration'] as String).trim()
            : '0:35';
    final benefits = _parseStringList(widget.matchData['benefits']);
    final location =
        (widget.matchData['location'] as String?)?.trim().isNotEmpty == true
            ? (widget.matchData['location'] as String).trim()
            : 'Region';
    final isRemote = widget.matchData['isRemote'] as bool? ?? false;

    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
        final buttonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.textPrimary,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              team,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(
                  _isBookmarked
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_outline_rounded,
                  color:
                      _isBookmarked ? palette.amberEnergy : palette.textMuted,
                  size: 20,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isBookmarked = !_isBookmarked);
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Header-Kachel mit Resonanz-Badge & Rolle
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: palette.cardBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: palette.primaryViolet
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: palette.primaryViolet
                                      .withValues(alpha: 0.35),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                resonanceLevel,
                                style: TextStyle(
                                  color: palette.primaryViolet,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (isRemote)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.cardSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: palette.cardBorder,
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  'Flexibel / Vor Ort',
                                  style: TextStyle(
                                    color: palette.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          role,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$team  ·  $location',
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.textSecondary,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildAnchorRatioLine(
                          palette,
                          resonancePillars.length,
                          benefits.length,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. Resonanz & Ankerpunkte
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: palette.primaryViolet.withValues(alpha: 0.25),
                        width: 0.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.hub_rounded,
                              size: 15,
                              color: palette.primaryViolet,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'GEMEINSAME ANKERPUNKTE',
                              style: TextStyle(
                                color: palette.primaryViolet,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          resonanceReason,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: palette.textPrimary,
                            height: 1.45,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        if (resonancePillars.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: resonancePillars.map((pillar) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.cardSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: palette.cyanAccent
                                        .withValues(alpha: 0.30),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.check_rounded,
                                      size: 13,
                                      color: palette.cyanAccent,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      pillar,
                                      style: TextStyle(
                                        color: palette.textPrimary,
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
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3. Audio-Impuls & Zusammenarbeit
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: _isPlaying
                            ? palette.cyanAccent.withValues(alpha: 0.40)
                            : palette.cardBorder,
                        width: 0.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.graphic_eq_rounded,
                                  size: 15,
                                  color: palette.cyanAccent,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'AUDIO-IMPULS',
                                  style: TextStyle(
                                    color: palette.cyanAccent,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              cultureAudioDuration,
                              style: TextStyle(
                                color: palette.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        InkWell(
                          onTap: () => _toggleAudio(palette),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: _isPlaying
                                  ? palette.cyanAccent.withValues(alpha: 0.11)
                                  : palette.cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: _isPlaying
                                    ? palette.cyanAccent.withValues(alpha: 0.38)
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
                                    color: palette.cyanAccent
                                        .withValues(alpha: 0.15),
                                  ),
                                  child: Icon(
                                    _isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: palette.cyanAccent,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    cultureAudioSnippet,
                                    style: TextStyle(
                                      color: _isPlaying
                                          ? palette.cyanAccent
                                          : palette.textPrimary,
                                      fontSize: 12.5,
                                      fontStyle: FontStyle.italic,
                                      fontWeight: FontWeight.w400,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 4. Rahmenbedingungen & Praxis
                  if (benefits.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: palette.cardSurfaceElevated,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: palette.cardBorder,
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rahmenbedingungen & Praxis',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: benefits.map((benefit) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.cardSurface,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: palette.cardBorder,
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  benefit,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: palette.textSecondary,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                  const SizedBox(height: 24),

                  // 5. Primäre Aktion: Dialog starten
                  SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (!_ensureAccountForDialog()) return;
                        HapticFeedback.selectionClick();
                        final cleanChatId =
                            'chat_${team.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_')}';

                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StoryDialogScreen(
                              chatId: cleanChatId,
                              targetName: team,
                              roleContext: role,
                              matchScore: dialogMatchScore,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.forum_outlined, size: 16),
                      label: const Text(
                        'Dialog starten',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primaryViolet,
                        foregroundColor: buttonFg,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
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
    );
  }
}
