// lib/features/navigation/onboarding/screens/potential_onboarding_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/Teams/screens/team_navigation_screen.dart';
import 'package:storyjob/features/talent/screens/talent_navigation_screen.dart';
import 'package:storyjob/features/voice/screens/voice_story_recorder_screen.dart';

class ModernOnboardingScreen extends StatefulWidget {
  final String initialRole;

  const ModernOnboardingScreen({
    super.key,
    this.initialRole = 'talent',
  });

  @override
  State<ModernOnboardingScreen> createState() => _ModernOnboardingScreenState();
}

class _ModernOnboardingScreenState extends State<ModernOnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  late String _role;
  bool _isSaving = false;

  final Set<String> _selectedValues = {
    'Augenhöhe',
    'Verantwortung',
    'Teamgeist',
  };

  double? _focusExchangeAxis = 0.60;
  double? _structureAutonomyAxis = 0.70;
  double? _paceRhythmAxis;

  static const List<String> _valueOptions = [
    'Augenhöhe',
    'Verantwortung',
    'Teamgeist',
    'Praxis & Handwerk',
    'Lernbereitschaft',
    'Verlässlichkeit',
    'Transparenz',
    'Gestaltungsmut',
  ];

  bool get _isTeam => _role == 'team';

  @override
  void initState() {
    super.initState();
    _role = widget.initialRole;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    HapticFeedback.mediumImpact();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('seenOnboarding', true);

      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('story_identities')
            .doc(user.uid)
            .set({
          'uid': user.uid,
          'role': _role,
          'coreValues': _selectedValues.toList(),
          'workStyle': {
            'focusExchange': _focusExchangeAxis,
            'structureAutonomy': _structureAutonomyAxis,
            'paceRhythm': _paceRhythmAxis,
          },
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
    } catch (_) {
      // Offline- oder Gastmodus blockiert den Einstieg nicht.
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => _isTeam
            ? const TeamNavigationScreen()
            : const TalentNavigationScreen(),
      ),
    );
  }

  void _nextPage() {
    HapticFeedback.selectionClick();
    if (_currentPage < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _previousPage() {
    HapticFeedback.selectionClick();
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent = _isTeam
            ? (palette.isLightAiry
                ? const Color(0xFF2563EB)
                : StoryJobTheme.primaryViolet)
            : (palette.isLightAiry
                ? const Color(0xFF0E7490)
                : StoryJobTheme.cyanAccent);

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: palette.borderSubtle),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: accent,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Text(
                                'StoryJob\u2122 · Schritt ${_currentPage + 1} von 4',
                                style: TextStyle(
                                  color: palette.primaryText,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Darstellung wechseln',
                                icon: Icon(
                                  palette.isLightAiry
                                      ? Icons.dark_mode_outlined
                                      : Icons.light_mode_outlined,
                                  color: palette.secondaryText,
                                  size: 20,
                                ),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  StoryJobThemeController.instance.cycleMode();
                                },
                              ),
                              TextButton(
                                onPressed: _completeOnboarding,
                                style: TextButton.styleFrom(
                                  foregroundColor: palette.secondaryText,
                                ),
                                child: const Text(
                                  'Überspringen',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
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
                SizedBox(
                  height: 3,
                  width: double.infinity,
                  child: ColoredBox(
                    color: palette.borderSubtle,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: reduceMotion
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        widthFactor: (_currentPage + 1) / 4,
                        child: ColoredBox(color: accent),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: PageView(
                        controller: _pageController,
                        physics: const ClampingScrollPhysics(),
                        onPageChanged: (index) =>
                            setState(() => _currentPage = index),
                        children: [
                          _buildStepOnePerspective(palette, accent),
                          _buildStepTwoValues(palette, accent),
                          _buildStepThreeWorkStyle(palette, accent),
                          _buildStepFourVoiceAndResonance(palette, accent),
                        ],
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(color: palette.borderSubtle),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (_currentPage > 0)
                            OutlinedButton(
                              onPressed: _previousPage,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: palette.primaryText,
                                side: BorderSide(color: palette.borderSubtle),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(11),
                                ),
                              ),
                              child: const Text(
                                'Zurück',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            )
                          else
                            const SizedBox.shrink(),
                          FilledButton.icon(
                            onPressed: _isSaving ? null : _nextPage,
                            style: FilledButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: palette.isLightAiry
                                  ? Colors.white
                                  : StoryJobTheme.backgroundBase,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(11),
                              ),
                            ),
                            icon: Icon(
                              _currentPage == 3
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              _currentPage == 3
                                  ? 'StoryJob\u2122 öffnen'
                                  : 'Weiter',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStepShell({
    required StoryJobPalette palette,
    required Color accent,
    required String eyebrow,
    required String title,
    required String subtitle,
    required Widget body,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: palette.surfaceStandard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.05,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                color: palette.primaryText,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: TextStyle(
                color: palette.secondaryText,
                fontSize: 14,
                height: 1.52,
              ),
            ),
            const SizedBox(height: 22),
            body,
          ],
        ),
      ),
    );
  }

  Widget _buildStepOnePerspective(StoryJobPalette palette, Color accent) {
    Widget roleOption({
      required String value,
      required String title,
      required String desc,
      required IconData icon,
    }) {
      final selected = _role == value;
      return InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _role = value);
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: palette.isLightAiry ? 0.08 : 0.14)
                : palette.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : palette.borderSubtle,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: selected ? accent : palette.secondaryText),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: palette.primaryText,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      style: TextStyle(
                        color: palette.secondaryText,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return _buildStepShell(
      palette: palette,
      accent: accent,
      eyebrow: '01 · PERSPEKTIVE & HALTUNG',
      title: 'Potenzial sichtbar machen.',
      subtitle:
          'Wähle, wie du startest: DNA (Wer bin ich?) oder Teams (Wer sind wir?) – damit im Match sichtbar wird, was euch verbindet. Ein Wechsel ist jederzeit möglich.',
      body: Column(
        children: [
          roleOption(
            value: 'talent',
            title: 'StoryJob\u2122 DNA · Wer bin ich?',
            desc:
                'Haltung, Stärken, Quereinstieg und deine Stimme im eigenen Tempo sichtbar machen – ohne Lebenslauf-Schubladen.',
            icon: Icons.fingerprint_rounded,
          ),
          const SizedBox(height: 12),
          roleOption(
            value: 'team',
            title: 'StoryJob\u2122 Teams · Wer sind wir?',
            desc:
                'Gelebten Arbeitsalltag, Entscheidungswege und Miteinander zeigen und Gespräche auf Augenhöhe beginnen.',
            icon: Icons.groups_rounded,
          ),
        ],
      ),
    );
  }

  Widget _buildStepTwoValues(StoryJobPalette palette, Color accent) {
    return _buildStepShell(
      palette: palette,
      accent: accent,
      eyebrow: '02 · WERTE & LEITPLANKEN',
      title: _isTeam
          ? 'Was trägt euer Team im Alltag?'
          : 'Was trägt dich im Arbeitsalltag?',
      subtitle:
          'Wähle deine wichtigsten Werte aus (empfohlen: 3 bis 5). Daraus entstehen später echte Gesprächsanlässe – was uns verbindet.',
      body: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: _valueOptions.map((val) {
          final selected = _selectedValues.contains(val);
          return FilterChip(
            label: Text(val),
            selected: selected,
            selectedColor: accent.withValues(alpha: 0.15),
            backgroundColor: palette.surfaceElevated,
            checkmarkColor: accent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            side: BorderSide(
              color: selected ? accent : palette.borderSubtle,
              width: selected ? 1.4 : 1,
            ),
            labelStyle: TextStyle(
              color: palette.primaryText,
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
            onSelected: (isOn) {
              HapticFeedback.selectionClick();
              setState(() {
                if (isOn) {
                  _selectedValues.add(val);
                } else if (_selectedValues.length > 1) {
                  _selectedValues.remove(val);
                }
              });
            },
          );
        }).toList(),
      ),
    );
  }

  Widget _buildStepThreeWorkStyle(StoryJobPalette palette, Color accent) {
    Widget dimensionCard({
      required String title,
      required String leftLabel,
      required String rightLabel,
      required double? value,
      required ValueChanged<double?> onChanged,
    }) {
      final isUnknown = value == null;
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.borderSubtle),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: palette.primaryText,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onChanged(isUnknown ? 0.5 : null);
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isUnknown
                          ? accent.withValues(alpha: 0.14)
                          : palette.surfaceStandard,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isUnknown ? accent : palette.borderSubtle,
                      ),
                    ),
                    child: Text(
                      isUnknown
                          ? '✓ Noch unbekannt'
                          : 'Als „noch unbekannt“ markieren',
                      style: TextStyle(
                        color: isUnknown ? accent : palette.secondaryText,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (isUnknown)
              Text(
                'Bleibt bewusst offen – wir schlagen daraus im Match eine konkrete Frage für euer Gespräch vor.',
                style: TextStyle(
                  color: palette.secondaryText,
                  fontSize: 12.5,
                  height: 1.45,
                ),
              )
            else ...[
              Slider(
                value: value,
                activeColor: accent,
                inactiveColor: palette.borderSubtle,
                onChanged: onChanged,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    leftLabel,
                    style: TextStyle(
                      color: palette.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    rightLabel,
                    style: TextStyle(
                      color: palette.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }

    return _buildStepShell(
      palette: palette,
      accent: accent,
      eyebrow: '03 · ARBEITSWEISE & EHRLICHKEIT',
      title: 'Offenes darf „noch unbekannt“ bleiben.',
      subtitle:
          'Statt Lücken mit Floskeln zu füllen, markiert StoryJob\u2122 offene Punkte transparent als Gesprächsanlass.',
      body: Column(
        children: [
          dimensionCard(
            title: 'Fokus & Abstimmung',
            leftLabel: 'Ruhiger Tiefenfokus',
            rightLabel: 'Enger Austausch',
            value: _focusExchangeAxis,
            onChanged: (v) => setState(() => _focusExchangeAxis = v),
          ),
          dimensionCard(
            title: 'Rahmen & Gestaltungsspielraum',
            leftLabel: 'Klare Leitplanken',
            rightLabel: 'Hohe Eigenständigkeit',
            value: _structureAutonomyAxis,
            onChanged: (v) => setState(() => _structureAutonomyAxis = v),
          ),
          dimensionCard(
            title: 'Arbeitstempo & Rhythmus',
            leftLabel: 'Planbarer Takt',
            rightLabel: 'Dynamische Sprints',
            value: _paceRhythmAxis,
            onChanged: (v) => setState(() => _paceRhythmAxis = v),
          ),
        ],
      ),
    );
  }

  Widget _buildStepFourVoiceAndResonance(
    StoryJobPalette palette,
    Color accent,
  ) {
    final chosen = _selectedValues.take(3).join(' · ');
    return _buildStepShell(
      palette: palette,
      accent: accent,
      eyebrow: '04 · 60-SEKUNDEN-STIMME & MATCH',
      title: 'Deine Basis steht – bereit für deine Stimme.',
      subtitle:
          'Du kannst direkt eine 60-Sekunden-Audio-Story im Studio aufnehmen oder sofort in die App starten.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: palette.surfaceElevated,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Deine ausgewählten Werte-Anker',
                  style: TextStyle(
                    color: accent,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  chosen,
                  style: TextStyle(
                    color: palette.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Was verbindet uns? Statt starrer Scores zeigen wir dir transparent, was euch verbindet, wo ihr euch ergänzt und welche Fragen offen sind.',
                  style: TextStyle(
                    color: palette.secondaryText,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => VoiceStoryRecorderScreen(isTeam: _isTeam),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.primaryText,
              side: BorderSide(color: accent, width: 0.8),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: Icon(Icons.mic_none_rounded, color: accent),
            label: const Text(
              '60-Sekunden-Stimme jetzt im Studio testen',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}