// lib/features/identity/screens/motivators_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';

class MotivatorsScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity currentIdentity;

  const MotivatorsScreen({
    super.key,
    required this.userId,
    required this.currentIdentity,
  });

  @override
  State<MotivatorsScreen> createState() => _MotivatorsScreenState();
}

class _MotivatorsScreenState extends State<MotivatorsScreen> {
  final StoryIdentityService _identityService = StoryIdentityService();
  final TextEditingController _customMotivatorController =
      TextEditingController();

  late List<String> _selectedMotivators;

  final List<String> _availableMotivators = const [
    'Sinnstiftende Aufgaben & echter Nutzen',
    'Freiraum & eigenverantwortliches Arbeiten',
    'Sichtbare Ergebnisse & echtes Handwerk',
    'Zusammenhalt & verlässliche Gemeinschaft',
    'Persönliches Wachstum & Neues lernen',
    'Sicherheit, Beständigkeit & Verlässlichkeit',
    'Echtes Feedback & aufrichtige Wertschätzung',
    'Verantwortung für Mensch & Region tragen',
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedMotivators = List<String>.from(widget.currentIdentity.motivators);
  }

  @override
  void dispose() {
    _customMotivatorController.dispose();
    super.dispose();
  }

  void _toggleMotivator(String motivator) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedMotivators.contains(motivator)) {
        _selectedMotivators.remove(motivator);
      } else {
        _selectedMotivators.add(motivator);
      }
    });
  }

  void _addCustomMotivator() {
    final text = _customMotivatorController.text.trim();
    if (text.isNotEmpty && !_selectedMotivators.contains(text)) {
      HapticFeedback.lightImpact();
      setState(() {
        _selectedMotivators.add(text);
        _customMotivatorController.clear();
      });
    }
  }

  bool _ensureAccountForPersist() {
    final user = FirebaseAuth.instance.currentUser;
    if (widget.userId.isEmpty || user == null || user.isAnonymous) {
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

  Future<void> _saveAndReturn(StoryJobPalette palette) async {
    if (!_ensureAccountForPersist()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    try {
      final updatedIdentity = widget.currentIdentity.copyWith(
        motivators: _selectedMotivators,
      );

      await _identityService.saveIdentity(widget.userId, updatedIdentity);

      if (!mounted) return;
      Navigator.of(context).pop(updatedIdentity);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Motivatoren gespeichert.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: palette.textPrimary,
            ),
          ),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.cardBorder),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Fehler beim Speichern: $e',
            style: const TextStyle(fontSize: 13, color: Colors.white),
          ),
          backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildSelectionLine(StoryJobPalette palette, Color accent) {
    final total = _availableMotivators.length;
    final ratio = (_selectedMotivators.length / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'MOTIVATOREN-AUSWAHL',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: palette.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '${_selectedMotivators.length} / $total',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: accent,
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
            minHeight: 5,
            backgroundColor: palette.borderSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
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
        const motivatorsAccent = StoryJobTheme.champagneGold;
        final isBrightAccent = motivatorsAccent.computeLuminance() > 0.45;
        final buttonFg =
            isBrightAccent ? const Color(0xFF0A0B10) : Colors.white;

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.textPrimary,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Deine Motivatoren',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              TextButton(
                onPressed: _isSaving ? null : () => _saveAndReturn(palette),
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: motivatorsAccent,
                        ),
                      )
                    : const Text(
                        'Fertig',
                        style: TextStyle(
                          color: motivatorsAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Stack(
            children: [
              Positioned(
                top: -70,
                right: -50,
                child: GlowOrb(
                  color: motivatorsAccent,
                  size: 220,
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Was treibt dich im Kern an?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: palette.textPrimary,
                          letterSpacing: -0.4,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wähle Antreiber aus, die deine Freude und Ausdauer im Alltag tragen.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: palette.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildSelectionLine(palette, motivatorsAccent),
                      const SizedBox(height: 14),

                      // FREITEXT: EIGENEN ANTREIBER HINZUFÜGEN
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: palette.cardSurfaceElevated
                              .withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: palette.borderSubtle,
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.bolt_rounded,
                              color: motivatorsAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _customMotivatorController,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Eigenen Antreiber eintragen...',
                                  hintStyle: TextStyle(
                                    color: palette.textMuted,
                                    fontSize: 13,
                                  ),
                                  border: InputBorder.none,
                                ),
                                onSubmitted: (_) => _addCustomMotivator(),
                              ),
                            ),
                            TextButton(
                              onPressed: _addCustomMotivator,
                              child: const Text(
                                'Hinzufügen',
                                style: TextStyle(
                                  color: motivatorsAccent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // LISTE DER MOTIVATOREN
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                palette.surfaceElevated.withValues(alpha: 0.78),
                                palette.surfaceStandard.withValues(alpha: 0.94),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: palette.borderSubtle,
                              width: 0.8,
                            ),
                          ),
                          child: ListView(
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            children: [
                              if (_selectedMotivators.any((m) =>
                                  !_availableMotivators.contains(m))) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 10, 16, 6),
                                  child: Text(
                                    'Eigene Antreiber:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ..._selectedMotivators
                                    .where((m) =>
                                        !_availableMotivators.contains(m))
                                    .map((custom) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          color: motivatorsAccent,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            custom,
                                            style: TextStyle(
                                              color: palette.textPrimary,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => _toggleMotivator(custom),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: palette.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                Divider(
                                  height: 16,
                                  thickness: 0.8,
                                  indent: 16,
                                  endIndent: 16,
                                  color: palette.borderSubtle,
                                ),
                              ],
                              ..._availableMotivators.map((motivator) {
                                final isSelected =
                                    _selectedMotivators.contains(motivator);
                                return InkWell(
                                  onTap: () => _toggleMotivator(motivator),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 180),
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isSelected
                                                ? motivatorsAccent.withValues(
                                                    alpha: 0.20)
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: isSelected
                                                  ? motivatorsAccent
                                                  : palette.borderSubtle,
                                              width: 0.9,
                                            ),
                                          ),
                                          child: isSelected
                                              ? const Center(
                                                  child: Icon(
                                                    Icons.check_rounded,
                                                    size: 14,
                                                    color: motivatorsAccent,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            motivator,
                                            style: TextStyle(
                                              color: isSelected
                                                  ? palette.textPrimary
                                                  : palette.textSecondary,
                                              fontWeight: isSelected
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              fontSize: 14,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed:
                              _isSaving ? null : () => _saveAndReturn(palette),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: motivatorsAccent,
                            foregroundColor: buttonFg,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          child: _isSaving
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    color: buttonFg,
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'Motivatoren sichern',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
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
}
