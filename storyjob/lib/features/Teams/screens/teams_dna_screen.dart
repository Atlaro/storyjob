// lib/features/Teams/screens/teams_dna_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/values/story_values_canon.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';
import 'package:storyjob/features/Teams/models/teams_dna.dart';
import 'package:storyjob/features/record/widgets/story_input_composer.dart';

class TeamsDnaScreen extends StatefulWidget {
  final bool isInitialSetup;

  const TeamsDnaScreen({
    super.key,
    this.isInitialSetup = false,
  });

  @override
  State<TeamsDnaScreen> createState() => _TeamsDnaScreenState();
}

class _TeamsDnaScreenState extends State<TeamsDnaScreen> {
  final _nameController = TextEditingController();
  final _websiteController = TextEditingController();
  final _industryController = TextEditingController();
  final _locationController = TextEditingController();
  final _missionController = TextEditingController();
  final _teamSpiritController = TextEditingController();
  final _purposeController = TextEditingController();
  final _careerBridgeController = TextEditingController();

  final SubtleConfettiController _confettiController =
      SubtleConfettiController();

  bool _isLoading = false;
  bool _isVerified = false;
  bool _welcomesCareerChangers = true;
  bool _publishAsPulseStatus = true;
  String? _videoUrl;
  String? _audioUrl;
  String? _logoUrl;

  final List<String> _availableValues = const [
    'Teamgeist',
    'Eigenverantwortung',
    'Augenhöhe',
    'Handwerk & Praxis',
    'Tüftlergeist',
    'Verlässlichkeit',
    'Lernbereitschaft',
  ];

  final List<String> _availableLearningSpaces = const [
    'Praxis-Einarbeitung',
    'Offener Austausch',
    '1:1-Begleitung im Alltag',
    'Eigener Spielraum',
    'Wissenstransfer im Team',
  ];

  final List<String> _availableBenefits = const [
    'Einarbeitungs-Buddy',
    'Flexible Arbeitszeiten',
    '30 Tage Urlaub',
    'Weiterbildungs-Budget',
    'bKV Gesundheit',
    'Hybrid / Remote',
  ];

  final Set<String> _selectedValues = {
    'Teamgeist',
    'Eigenverantwortung',
    'Augenhöhe',
  };

  final Set<String> _selectedLearningSpaces = {
    'Praxis-Einarbeitung',
    'Offener Austausch',
  };

  final Set<String> _selectedBenefits = {
    'Einarbeitungs-Buddy',
    'Flexible Arbeitszeiten',
  };

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFieldChanged);
    _industryController.addListener(_onFieldChanged);
    _locationController.addListener(_onFieldChanged);
    _teamSpiritController.addListener(_onFieldChanged);
    _loadTeamData();
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _nameController.removeListener(_onFieldChanged);
    _industryController.removeListener(_onFieldChanged);
    _locationController.removeListener(_onFieldChanged);
    _teamSpiritController.removeListener(_onFieldChanged);
    _nameController.dispose();
    _websiteController.dispose();
    _industryController.dispose();
    _locationController.dispose();
    _missionController.dispose();
    _teamSpiritController.dispose();
    _purposeController.dispose();
    _careerBridgeController.dispose();
    super.dispose();
  }

  void _mergeNormalizedValues(Iterable<String> incoming) {
    final normalized = StoryValuesCanon.normalizeLabelList(incoming);
    if (normalized.isEmpty) return;

    final existingKeys = StoryValuesCanon.toKeySet(_selectedValues);
    for (final label in normalized) {
      final key = StoryValuesCanon.toKey(label);
      if (!existingKeys.contains(key)) {
        _selectedValues.add(label);
        existingKeys.add(key);
      }
    }
  }

  Future<void> _loadTeamData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('companies')
          .doc(user.uid)
          .get();
      if (!mounted || !doc.exists || doc.data() == null) return;

      final data = doc.data()!;
      final dna = TeamDna.fromMap(data, doc.id);

      setState(() {
        _nameController.text = dna.name;
        _websiteController.text = dna.website;
        _industryController.text = dna.industry;
        _locationController.text = dna.location;
        _missionController.text = dna.missionQuote;
        _teamSpiritController.text = dna.teamSpiritQuote;
        _purposeController.text = dna.purposeVision;
        _careerBridgeController.text = dna.careerChangerBridgeText;
        _welcomesCareerChangers = dna.welcomesCareerChangers;
        _videoUrl = dna.videoStoryUrl;
        _audioUrl = dna.audioStoryUrl;
        _logoUrl = dna.logoUrl;
        _isVerified = dna.isVerified;

        final loadedValues = dna.values.isNotEmpty
            ? dna.values
            : (data['cultureTags'] is List
                ? List<String>.from(data['cultureTags'])
                : <String>[]);
        final normalizedLoadedValues =
            StoryValuesCanon.normalizeLabelList(loadedValues);
        if (normalizedLoadedValues.isNotEmpty) {
          _selectedValues
            ..clear()
            ..addAll(normalizedLoadedValues);
        }

        final rawLearningSpaces = data['learningSpaces'];
        if (rawLearningSpaces is List) {
          final loadedSpaces = rawLearningSpaces
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList();
          if (loadedSpaces.isNotEmpty) {
            _selectedLearningSpaces
              ..clear()
              ..addAll(loadedSpaces);
          }
        }

        if (dna.benefits.isNotEmpty) {
          _selectedBenefits
            ..clear()
            ..addAll(dna.benefits);
        }
      });
    } catch (_) {}
  }

  Future<void> _saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final palette = StoryJobPalette.resolve(context);
    final resolvedName = _nameController.text.trim();
    final resolvedIndustry = _industryController.text.trim();

    if (resolvedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: palette.cardSurfaceElevated,
          content: Text(
            'Bitte einen gültigen Team- oder Unternehmensnamen eingeben.',
            style: TextStyle(color: palette.textPrimary),
          ),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    HapticFeedback.selectionClick();

    final normalizedValues =
        StoryValuesCanon.normalizeLabelList(_selectedValues);
    final normalizedValueKeys =
        StoryValuesCanon.toKeySet(normalizedValues).toList();
    final learningSpacesList = _selectedLearningSpaces.toList();
    final benefitsList = _selectedBenefits.toList();

    try {
      final dna = TeamDna(
        teamId: user.uid,
        name: resolvedName,
        website: _websiteController.text.trim(),
        industry: resolvedIndustry,
        location: _locationController.text.trim(),
        missionQuote: _missionController.text.trim(),
        purposeVision: _purposeController.text.trim(),
        teamSpiritQuote: _teamSpiritController.text.trim(),
        values: normalizedValues,
        benefits: benefitsList,
        welcomesCareerChangers: _welcomesCareerChangers,
        careerChangerBridgeText: _careerBridgeController.text.trim(),
        logoUrl: _logoUrl,
        videoStoryUrl: _videoUrl,
        audioStoryUrl: _audioUrl,
        isVerified: _isVerified,
      );

      final Map<String, dynamic> payload = {
        ...dna.toMap(),
        'valueKeys': normalizedValueKeys,
        'cultureTags': normalizedValues,
        'learningSpaces': learningSpacesList,
        'ecosystemBrand': 'StoryJob Teams',
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('companies')
          .doc(user.uid)
          .set(payload, SetOptions(merge: true));

      if (_publishAsPulseStatus) {
        final statusText = _missionController.text.trim().isNotEmpty
            ? _missionController.text.trim()
            : 'Unternehmens-Vita für StoryJob® Teams aktualisiert.';

        await FirebaseFirestore.instance
            .collection('pulse_statuses')
            .doc(user.uid)
            .set({
          'authorId': user.uid,
          'authorRole': 'team',
          'name': resolvedName,
          'roleOrTag': '$resolvedIndustry · StoryJob Teams',
          'message': statusText,
          'ecosystemBadge': 'StoryJob Teams',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      if (!mounted) return;
      _confettiController.celebrate(haptic: true);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 16,
                  color: palette.cyanAccent,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.isInitialSetup
                        ? 'Unternehmens-Vita eingerichtet.'
                        : 'Unternehmens-Vita gesichert.',
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w500,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
            backgroundColor: palette.cardSurfaceElevated,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(milliseconds: 1200),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: palette.cardBorder,
                width: 0.8,
              ),
            ),
          ),
        );

      if (Navigator.of(context).canPop()) {
        await Future.delayed(const Duration(milliseconds: 550));
        if (!mounted) return;
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Fehler beim Speichern: $e',
            style: TextStyle(color: palette.textPrimary),
          ),
          backgroundColor: palette.cardSurfaceElevated,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildCustomInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    required StoryJobPalette palette,
    int maxLines = 1,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: palette.cardBorder,
          width: 0.8,
        ),
      ),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: TextStyle(color: palette.textPrimary, fontSize: 13.5),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: palette.textMuted, fontSize: 13),
          prefixIcon: Icon(prefixIcon, color: palette.cyanAccent, size: 19),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildProfileDistributionChart(StoryJobPalette palette) {
    final normalizedValues =
        StoryValuesCanon.normalizeLabelList(_selectedValues);
    final vCount = normalizedValues.length;
    final lCount = _selectedLearningSpaces.length;
    final bCount = _selectedBenefits.length;
    final total = (vCount + lCount + bCount).clamp(1, 99);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderSubtle, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'VITA-VERTEILUNG',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '${vCount + lCount + bCount} Anker',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: (vCount + lCount + bCount) == 0
                  ? ColoredBox(color: palette.borderSubtle)
                  : Row(
                      children: [
                        if (vCount > 0)
                          Expanded(
                            flex:
                                ((vCount / total) * 100).round().clamp(1, 100),
                            child: ColoredBox(color: palette.cyanAccent),
                          ),
                        if (lCount > 0) ...[
                          if (vCount > 0) const SizedBox(width: 2),
                          Expanded(
                            flex:
                                ((lCount / total) * 100).round().clamp(1, 100),
                            child: ColoredBox(color: palette.mintSuccess),
                          ),
                        ],
                        if (bCount > 0) ...[
                          if (vCount > 0 || lCount > 0)
                            const SizedBox(width: 2),
                          Expanded(
                            flex:
                                ((bCount / total) * 100).round().clamp(1, 100),
                            child: ColoredBox(color: palette.amberEnergy),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _buildChartStat(
                count: vCount,
                label: 'Werte',
                dotColor: palette.cyanAccent,
                palette: palette,
              ),
              _buildChartStat(
                count: lCount,
                label: 'Lernen',
                dotColor: palette.mintSuccess,
                palette: palette,
              ),
              _buildChartStat(
                count: bCount,
                label: 'Rahmen',
                dotColor: palette.amberEnergy,
                palette: palette,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartStat({
    required int count,
    required String label,
    required Color dotColor,
    required StoryJobPalette palette,
  }) {
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 6),
          Text(
            '$count',
            style: TextStyle(
              color: palette.primaryText,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: palette.mutedText, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final teamName = _nameController.text.isNotEmpty
            ? _nameController.text
            : 'Team-Vita einrichten';
        final industry = _industryController.text.isNotEmpty
            ? _industryController.text
            : 'Arbeitsweise & Schwerpunkt';
        final location = _locationController.text.trim();
        final subtitleText =
            location.isNotEmpty ? '$industry · $location' : industry;
        final bool canPop = Navigator.of(context).canPop();
        final double topPadding = canPop
            ? 12.0
            : MediaQuery.of(context).padding.top + kToolbarHeight + 12.0;
        final bool isBrightPrimary =
            palette.primaryViolet.computeLuminance() > 0.45;
        final Color buttonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        return SubtleConfettiOverlay(
          controller: _confettiController,
          child: Scaffold(
            backgroundColor: palette.workspaceBackground,
            appBar: canPop
                ? AppBar(
                    automaticallyImplyLeading: false,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    leading: IconButton(
                      icon: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: palette.textPrimary,
                        size: 18,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    title: Text(
                      'StoryJob® Teams DNA',
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    centerTitle: true,
                  )
                : null,
            body: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, topPadding, 20, 110),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'UNTERNEHMENS-VITA VORSCHAU',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        borderRadius: 22,
                        borderGradient: StoryJobTheme.dnaCardBorder,
                        hasNeonGlow: false,
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: palette.cardSurfaceElevated,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: palette.primaryViolet
                                          .withValues(alpha: 0.45),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Icon(
                                    Icons.groups_rounded,
                                    color: palette.primaryViolet,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        teamName,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w700,
                                          color: palette.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitleText,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (_teamSpiritController.text
                                .trim()
                                .isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Text(
                                '„${_teamSpiritController.text.trim()}“',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13,
                                  fontStyle: FontStyle.italic,
                                  height: 1.35,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),
                            _buildProfileDistributionChart(palette),
                            if (_welcomesCareerChangers) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: palette.mintSuccess
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: palette.mintSuccess
                                        .withValues(alpha: 0.35),
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.handshake_outlined,
                                      color: palette.mintSuccess,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Offen für Quereinstieg & neue Wege.',
                                        style: TextStyle(
                                          color: palette.textPrimary,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'EINSTIEG & ARBEITSALLTAG',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        borderRadius: 20,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Offen für Quereinstieg',
                                        style: TextStyle(
                                          color: palette.textPrimary,
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Praxis und Lernbereitschaft stehen im Vordergrund.',
                                        style: TextStyle(
                                          color: palette.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: _welcomesCareerChangers,
                                  activeTrackColor: palette.mintSuccess
                                      .withValues(alpha: 0.45),
                                  activeThumbColor: palette.mintSuccess,
                                  onChanged: (val) {
                                    HapticFeedback.selectionClick();
                                    setState(
                                        () => _welcomesCareerChangers = val);
                                  },
                                ),
                              ],
                            ),
                            if (_welcomesCareerChangers) ...[
                              const SizedBox(height: 12),
                              _buildCustomInputField(
                                controller: _careerBridgeController,
                                hintText:
                                    'Begleitung zum Start (z. B. Einarbeitungs-Buddy)',
                                prefixIcon: Icons.support_agent_rounded,
                                palette: palette,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'TEAM-STORY & ARBEITSWEISE',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      StoryInputComposer(
                        controller: _purposeController,
                        isTeamMode: true,
                        hintText:
                            'Wie arbeitet ihr zusammen und wie starten neue Teammitglieder?',
                        onExtractionComplete: (extraction) {
                          if (extraction.extractedValues.isNotEmpty) {
                            setState(() {
                              _mergeNormalizedValues(
                                  extraction.extractedValues);
                            });
                            _confettiController.celebrate(haptic: false);
                          }
                        },
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'WERTE & ANKERPUNKTE',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        borderRadius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _availableValues.map((value) {
                            final canonicalKey = StoryValuesCanon.toKey(value);
                            final isSelected = _selectedValues.any(
                              (selected) =>
                                  StoryValuesCanon.toKey(selected) ==
                                  canonicalKey,
                            );
                            return FilterChip(
                              label: Text(value),
                              selected: isSelected,
                              selectedColor:
                                  palette.cyanAccent.withValues(alpha: 0.16),
                              backgroundColor: palette.cardSurfaceElevated,
                              checkmarkColor: palette.cyanAccent,
                              side: BorderSide(
                                color: isSelected
                                    ? palette.cyanAccent.withValues(alpha: 0.50)
                                    : palette.cardBorder,
                                width: 0.8,
                              ),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? palette.textPrimary
                                    : palette.textSecondary,
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              onSelected: (selected) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (selected) {
                                    _mergeNormalizedValues([value]);
                                  } else if (_selectedValues.length > 1) {
                                    _selectedValues.removeWhere(
                                      (item) =>
                                          StoryValuesCanon.toKey(item) ==
                                          canonicalKey,
                                    );
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'LERN- & ENTWICKLUNGSRÄUME',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        borderRadius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _availableLearningSpaces.map((space) {
                            final isSelected =
                                _selectedLearningSpaces.contains(space);
                            return FilterChip(
                              label: Text(space),
                              selected: isSelected,
                              selectedColor:
                                  palette.mintSuccess.withValues(alpha: 0.16),
                              backgroundColor: palette.cardSurfaceElevated,
                              checkmarkColor: palette.mintSuccess,
                              side: BorderSide(
                                color: isSelected
                                    ? palette.mintSuccess
                                        .withValues(alpha: 0.50)
                                    : palette.cardBorder,
                                width: 0.8,
                              ),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? palette.textPrimary
                                    : palette.textSecondary,
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              onSelected: (selected) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (selected) {
                                    _selectedLearningSpaces.add(space);
                                  } else {
                                    _selectedLearningSpaces.remove(space);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'RAHMENBEDINGUNGEN',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        borderRadius: 20,
                        padding: const EdgeInsets.all(14),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _availableBenefits.map((benefit) {
                            final isSelected =
                                _selectedBenefits.contains(benefit);
                            return FilterChip(
                              label: Text(benefit),
                              selected: isSelected,
                              selectedColor:
                                  palette.amberEnergy.withValues(alpha: 0.16),
                              backgroundColor: palette.cardSurfaceElevated,
                              checkmarkColor: palette.amberEnergy,
                              side: BorderSide(
                                color: isSelected
                                    ? palette.amberEnergy
                                        .withValues(alpha: 0.50)
                                    : palette.cardBorder,
                                width: 0.8,
                              ),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? palette.textPrimary
                                    : palette.textSecondary,
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                              onSelected: (selected) {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  if (selected) {
                                    _selectedBenefits.add(benefit);
                                  } else {
                                    _selectedBenefits.remove(benefit);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'ECKDATEN & LEITGEDANKE',
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GlassCard(
                        borderRadius: 22,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildCustomInputField(
                              controller: _nameController,
                              hintText: 'Team- oder Unternehmensname',
                              prefixIcon: Icons.apartment_rounded,
                              palette: palette,
                            ),
                            const SizedBox(height: 12),
                            _buildCustomInputField(
                              controller: _industryController,
                              hintText: 'Schwerpunkt / Branche',
                              prefixIcon: Icons.category_rounded,
                              palette: palette,
                            ),
                            const SizedBox(height: 12),
                            _buildCustomInputField(
                              controller: _locationController,
                              hintText: 'Standort / Region',
                              prefixIcon: Icons.location_on_outlined,
                              palette: palette,
                            ),
                            const SizedBox(height: 12),
                            _buildCustomInputField(
                              controller: _websiteController,
                              hintText: 'Website',
                              prefixIcon: Icons.language_rounded,
                              palette: palette,
                            ),
                            const SizedBox(height: 12),
                            _buildCustomInputField(
                              controller: _teamSpiritController,
                              hintText: 'Leitgedanke im Team-Alltag',
                              prefixIcon: Icons.favorite_outline_rounded,
                              palette: palette,
                            ),
                            const SizedBox(height: 12),
                            _buildCustomInputField(
                              controller: _missionController,
                              hintText: 'Ausrichtung / Auftrag',
                              prefixIcon: Icons.format_quote_rounded,
                              palette: palette,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Beim Speichern als Pulse-Status teilen',
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                Switch.adaptive(
                                  value: _publishAsPulseStatus,
                                  activeTrackColor: palette.primaryViolet
                                      .withValues(alpha: 0.45),
                                  activeThumbColor: palette.primaryViolet,
                                  onChanged: (val) {
                                    HapticFeedback.selectionClick();
                                    setState(() => _publishAsPulseStatus = val);
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.primaryViolet,
                            foregroundColor: buttonFg,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: _isLoading ? null : _saveProfile,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: Text(
                            _isLoading
                                ? 'Wird gespeichert...'
                                : 'Unternehmens-Vita sichern',
                            style: const TextStyle(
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
            ),
          ),
        );
      },
    );
  }
}
