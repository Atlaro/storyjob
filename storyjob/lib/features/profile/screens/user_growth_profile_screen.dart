// lib/features/profile/screens/user_growth_profile_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/matching/dna_canon_integration.dart';
import 'package:storyjob/core/matching/dna_signal_model.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';

class UserGrowthProfileScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity identity;

  const UserGrowthProfileScreen({
    super.key,
    required this.userId,
    required this.identity,
  });

  @override
  State<UserGrowthProfileScreen> createState() =>
      _UserGrowthProfileScreenState();
}

class _UserGrowthProfileScreenState extends State<UserGrowthProfileScreen> {
  final SubtleConfettiController _confettiController =
      SubtleConfettiController();
  bool _isSaving = false;

  double _skillHandwerk = 0.85;
  double _skillGestaltung = 0.70;
  double _skillProblemloesung = 0.90;
  double _skillPraktisch = 0.78;

  late Map<String, double> _growthAreas;

  final List<dynamic> _milestones = const [
    {
      'title': 'Erste Audio-Story geteilt',
      'done': true,
      'icon': Icons.mic_none_rounded,
    },
    {
      'title': 'Strken-DNA aktiviert',
      'done': true,
      'icon': Icons.fingerprint_rounded,
    },
    {
      'title': 'Erste Werte-Passung entdeckt',
      'done': true,
      'icon': Icons.auto_awesome_rounded,
    },
    {
      'title': 'Erster Dialog auf Augenhhe',
      'done': true,
      'icon': Icons.forum_outlined,
    },
    {
      'title': 'Persnliches Kennenlernen vereinbart',
      'done': true,
      'icon': Icons.event_available_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _growthAreas = {
      'Kommunikation auf Augenhhe': 0.88,
      'Zusammenarbeit & Miteinander': 0.92,
      'Verantwortung & Haltung': 0.95,
      'Gemeinwohl & Engagement': 0.90,
      'Agiles Gestalten & Fhrung': 0.78,
      'Fachliche Tatkraft': 0.92,
    };
    _loadSavedSkills();
  }

  Future<void> _loadSavedSkills() async {
    if (widget.userId.isEmpty || widget.userId == 'guest_user') return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .get();
      final data = doc.data();
      final skills = data?['practicalSkills'];
      if (skills is Map && mounted) {
        setState(() {
          _skillHandwerk =
              ((skills['handwerklichesGeschick'] as num?) ?? _skillHandwerk)
                  .toDouble()
                  .clamp(0.05, 1.0);
          _skillGestaltung =
              ((skills['kreativeGestaltung'] as num?) ?? _skillGestaltung)
                  .toDouble()
                  .clamp(0.05, 1.0);
          _skillProblemloesung =
              ((skills['problemloesung'] as num?) ?? _skillProblemloesung)
                  .toDouble()
                  .clamp(0.05, 1.0);
          _skillPraktisch =
              ((skills['praktischesTalent'] as num?) ?? _skillPraktisch)
                  .toDouble()
                  .clamp(0.05, 1.0);
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  bool _ensureAccountForSave() {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (widget.userId.isEmpty ||
        currentUser == null ||
        currentUser.isAnonymous) {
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

  void _triggerSubtleCompletion(String message) {
    if (!mounted) return;
    final palette = StoryJobPalette.resolve(context);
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
                  message,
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
          duration: const Duration(milliseconds: 2200),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: palette.cardBorder,
              width: 0.8,
            ),
          ),
        ),
      );
  }

  DnaSystemInterpretation _buildCurrentInterpretation() {
    final openForNewPaths = widget.identity.learningInterests.isNotEmpty ||
        widget.identity.goals.isNotEmpty;

    final declaration = PartyDnaDeclaration(
      role: DnaPartyRole.talent,
      rawCoreValues: widget.identity.values.isNotEmpty
          ? widget.identity.values
          : const ['Verantwortung', 'Augenhhe', 'Teamgeist'],
      workStyleSignals: const [
        WorkStyleCondition.handsOnImplementation,
        WorkStyleCondition.exploratoryProblemSolving,
      ],
      paceStructureAxis:
          ((_skillHandwerk + _skillPraktisch) / 2.0).clamp(0.0, 1.0),
      autonomyAxis: _skillProblemloesung.clamp(0.0, 1.0),
      collaborationFocusAxis: _skillGestaltung.clamp(0.0, 1.0),
      learningPreferences: const [
        LearningPreference.handsOnPraxis,
        LearningPreference.peerExchange,
      ],
      lateralEntryInterest: openForNewPaths,
      signalProvenances: [
        SignalProvenance(
          origin: SignalOriginType.selfDeclaration,
          capturedAt: DateTime.now(),
          sourceReferenceId: widget.userId.isNotEmpty ? widget.userId : null,
        ),
      ],
    );

    return DnaCanonIntegration.interpretWithCanon(declaration: declaration);
  }

  Future<void> _saveGrowthData() async {
    if (!_ensureAccountForSave()) return;

    HapticFeedback.selectionClick();
    setState(() => _isSaving = true);
    final palette = StoryJobPalette.resolve(context);

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .set({
        'practicalSkills': {
          'handwerklichesGeschick': _skillHandwerk,
          'kreativeGestaltung': _skillGestaltung,
          'problemloesung': _skillProblemloesung,
          'praktischesTalent': _skillPraktisch,
        },
        'growthAreas': _growthAreas,
        'impactVision': widget.identity.impactVision,
        'growthUpdatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      _triggerSubtleCompletion(
        'Fhigkeiten und Profilstand gesichert.',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fehler beim Speichern: $e'),
          backgroundColor: palette.cardSurfaceElevated,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showProfileOptions(BuildContext context) {
    HapticFeedback.selectionClick();
    final palette = StoryJobPalette.resolve(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
        decoration: BoxDecoration(
          color: palette.cardSurfaceElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(
            color: palette.cardBorder,
            width: 0.8,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 3.5,
              decoration: BoxDecoration(
                color: palette.textMuted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'DNA & Profil-Optionen',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            _buildOptionTile(
              icon: Icons.share_outlined,
              color: palette.cyanAccent,
              palette: palette,
              title: 'Profil-Link teilen',
              subtitle: 'Aktuellen DNA-Stand bereitstellen',
              onTap: () {
                Navigator.pop(ctx);
                _triggerSubtleCompletion('Profil-Link bereitgestellt.');
              },
            ),
            const SizedBox(height: 10),
            _buildOptionTile(
              icon: Icons.refresh_rounded,
              color: palette.amberEnergy,
              palette: palette,
              title: 'Werte ausgleichen',
              subtitle: 'Alle vier Bereiche auf 80 % stellen',
              onTap: () {
                Navigator.pop(ctx);
                setState(() {
                  _skillHandwerk = 0.8;
                  _skillGestaltung = 0.8;
                  _skillProblemloesung = 0.8;
                  _skillPraktisch = 0.8;
                });
                _triggerSubtleCompletion('Bereiche auf 80 % gesetzt.');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile({
    required IconData icon,
    required Color color,
    required StoryJobPalette palette,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: palette.cardSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: palette.cardBorder,
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_forward_ios_rounded,
              color: palette.textMuted,
              size: 14,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkillsOverviewBar(
    StoryJobPalette palette,
    int confidencePercent,
  ) {
    final totalPoints = _skillHandwerk +
        _skillGestaltung +
        _skillProblemloesung +
        _skillPraktisch;
    final safeTotal = totalPoints <= 0 ? 1.0 : totalPoints;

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
                'FHIGKEITEN-SPEKTRUM',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                'Signal: $confidencePercent %',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: ((_skillHandwerk / safeTotal) * 100)
                        .round()
                        .clamp(1, 100),
                    child: ColoredBox(color: palette.cyanAccent),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: ((_skillGestaltung / safeTotal) * 100)
                        .round()
                        .clamp(1, 100),
                    child: ColoredBox(color: palette.mintSuccess),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: ((_skillProblemloesung / safeTotal) * 100)
                        .round()
                        .clamp(1, 100),
                    child: ColoredBox(color: palette.pinkMagenta),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: ((_skillPraktisch / safeTotal) * 100)
                        .round()
                        .clamp(1, 100),
                    child: ColoredBox(color: palette.primaryViolet),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Selbstangaben zur Arbeitsweise  Gesprchsanlass, kein Urteil.',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 11.5,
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
        final interpretation = _buildCurrentInterpretation();
        final confidencePercent =
            (interpretation.signalConfidence * 100).round();
        final completedCount =
            _milestones.where((m) => m['done'] == true).length;
        final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
        final buttonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        return SubtleConfettiOverlay(
          controller: _confettiController,
          child: Scaffold(
            backgroundColor: palette.workspaceBackground,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              title: Text(
                'Fhigkeiten & DNA',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                ),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              centerTitle: true,
              actions: [
                Semantics(
                  label: 'Profil-Optionen ffnen',
                  button: true,
                  child: IconButton(
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: palette.textSecondary,
                    ),
                    onPressed: () => _showProfileOptions(context),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 110.0),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Deine Fhigkeiten',
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w800,
                                  color: palette.textPrimary,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Strken und Praxis im Alltag sichtbar machen.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildSkillsOverviewBar(palette, confidencePercent),
                        const SizedBox(height: 16),
                        GlassCard(
                          borderRadius: 22,
                          borderGradient: StoryJobTheme.dnaCardBorder,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 20,
                          ),
                          child: Column(
                            children: [
                              _buildSkillRow(
                                title: 'Handwerkliches Geschick',
                                value: _skillHandwerk,
                                palette: palette,
                                colorA: palette.cyanAccent,
                                colorB: const Color(0xFF3B82F6),
                                onChanged: (val) =>
                                    setState(() => _skillHandwerk = val),
                              ),
                              const SizedBox(height: 20),
                              _buildSkillRow(
                                title: 'Kreative Gestaltung',
                                value: _skillGestaltung,
                                palette: palette,
                                colorA: palette.mintSuccess,
                                colorB: const Color(0xFF10B981),
                                onChanged: (val) =>
                                    setState(() => _skillGestaltung = val),
                              ),
                              const SizedBox(height: 20),
                              _buildSkillRow(
                                title: 'Problemlsung',
                                value: _skillProblemloesung,
                                palette: palette,
                                colorA: palette.pinkMagenta,
                                colorB: const Color(0xFFFB7185),
                                onChanged: (val) =>
                                    setState(() => _skillProblemloesung = val),
                              ),
                              const SizedBox(height: 20),
                              _buildSkillRow(
                                title: 'Praktisches Talent',
                                value: _skillPraktisch,
                                palette: palette,
                                colorA: palette.primaryViolet,
                                colorB: palette.cyanAccent,
                                onChanged: (val) =>
                                    setState(() => _skillPraktisch = val),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Text(
                            'Praxis-Nachweise',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: GlassCard(
                                borderRadius: 20,
                                hasNeonGlow: false,
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _buildBadgeIcon(
                                          Icons.carpenter_outlined,
                                          palette.amberEnergy,
                                        ),
                                        const SizedBox(width: 8),
                                        _buildBadgeIcon(
                                          Icons.design_services_outlined,
                                          palette.pinkMagenta,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Design & Konzept',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _buildMiniAudioWave(
                                      palette.pinkMagenta,
                                      palette,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildTagPill('Kreativitt', palette),
                                    const SizedBox(height: 6),
                                    _buildTagPill('Zuverlssigkeit', palette),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: GlassCard(
                                borderRadius: 20,
                                hasNeonGlow: false,
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _buildBadgeIcon(
                                          Icons.lightbulb_outline_rounded,
                                          palette.amberEnergy,
                                        ),
                                        const SizedBox(width: 8),
                                        _buildBadgeIcon(
                                          Icons.work_outline_rounded,
                                          palette.cyanAccent,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Projektleitung',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    _buildMiniAudioWave(
                                      palette.cyanAccent,
                                      palette,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildTagPill('Zuverlssigkeit', palette),
                                    const SizedBox(height: 6),
                                    _buildTagPill(
                                        'Praxisnahe Wirkung', palette),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Padding(
                          padding: const EdgeInsets.only(left: 4.0),
                          child: Text(
                            'WIRKUNG & AUSRICHTUNG',
                            style: TextStyle(
                              color: palette.cyanAccent,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        GlassCard(
                          borderRadius: 20,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.all(18),
                          child: Text(
                            widget.identity.impactVision.isNotEmpty
                                ? widget.identity.impactVision
                                : 'Mit Erfahrung und Verlsslichkeit gemeinsam Projekte voranbringen.',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: palette.textPrimary,
                              height: 1.45,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(left: 4.0),
                              child: Text(
                                'MEILENSTEINE',
                                style: TextStyle(
                                  color: palette.cyanAccent,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                              ),
                            ),
                            Text(
                              '$completedCount / ${_milestones.length}',
                              style: TextStyle(
                                color: palette.mintSuccess,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        GlassCard(
                          borderRadius: 22,
                          hasNeonGlow: false,
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: _milestones.map((milestone) {
                              return Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 7.0),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: palette.mintSuccess
                                            .withValues(alpha: 0.14),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        milestone['icon'] as IconData,
                                        color: palette.mintSuccess,
                                        size: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        milestone['title'] as String,
                                        style: TextStyle(
                                          color: palette.textPrimary,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      Icons.check_circle_outline_rounded,
                                      color: palette.mintSuccess,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Semantics(
                          label: 'Fhigkeiten und Profil speichern',
                          button: true,
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: palette.primaryViolet,
                                foregroundColor: buttonFg,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: _isSaving ? null : _saveGrowthData,
                              child: _isSaving
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: buttonFg,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'Fhigkeiten & Profil speichern',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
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
          ),
        );
      },
    );
  }

  Widget _buildSkillRow({
    required String title,
    required double value,
    required StoryJobPalette palette,
    required Color colorA,
    required Color colorB,
    required ValueChanged<double> onChanged,
  }) {
    final int percentage = (value * 100).round();
    return Semantics(
      label: 'Fhigkeit $title, Ausprgung $percentage Prozent',
      slider: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: [colorA, colorB, colorA]),
            ),
            child: Padding(
              padding: const EdgeInsets.all(3.5),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: palette.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$percentage %',
                      style: TextStyle(
                        color: colorB,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    void updateFromLocalX(double localX) {
                      final double totalWidth = constraints.maxWidth;
                      if (totalWidth <= 0) return;
                      final double clamped =
                          (localX / totalWidth).clamp(0.05, 1.0);
                      HapticFeedback.selectionClick();
                      onChanged(clamped);
                    }

                    return GestureDetector(
                      onTapDown: (details) =>
                          updateFromLocalX(details.localPosition.dx),
                      onHorizontalDragUpdate: (details) =>
                          updateFromLocalX(details.localPosition.dx),
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: 6,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: palette.cardBorder,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          FractionallySizedBox(
                            widthFactor: value.clamp(0.05, 1.0),
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                gradient:
                                    LinearGradient(colors: [colorA, colorB]),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                          Align(
                            alignment: Alignment(value * 2 - 1, 0),
                            child: Container(
                              width: 14,
                              height: 14,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.cardSurfaceElevated,
                                border: Border.all(
                                  color: colorB,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeIcon(IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 0.8,
        ),
      ),
      child: Icon(icon, color: color, size: 16),
    );
  }

  Widget _buildMiniAudioWave(Color waveColor, StoryJobPalette palette) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(14, (i) {
          const heights = [
            4,
            8,
            14,
            10,
            18,
            12,
            6,
            16,
            10,
            14,
            8,
            12,
            6,
            10,
          ];
          return Container(
            width: 2.5,
            height: heights[i % heights.length].toDouble(),
            decoration: BoxDecoration(
              color: waveColor.withValues(alpha: 0.80),
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildTagPill(String label, StoryJobPalette palette) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 5),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: palette.cardBorder,
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: palette.textSecondary,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
