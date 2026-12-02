// lib/features/identity/screens/strengths_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';

class StrengthsScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity currentIdentity;

  const StrengthsScreen({
    super.key,
    required this.userId,
    required this.currentIdentity,
  });

  @override
  State<StrengthsScreen> createState() => _StrengthsScreenState();
}

class _StrengthsScreenState extends State<StrengthsScreen> {
  final StoryIdentityService _identityService = StoryIdentityService();
  final TextEditingController _customStrengthController =
      TextEditingController();

  late List<String> _selectedStrengths;

  final List<String> _availableStrengths = const [
    'Hands-on-Mentalität & Anpacken',
    'Ruhe & Verlässlichkeit in anspruchsvollen Lagen',
    'Analytisches & strukturiertes Denken',
    'Organisation, Weitblick & Planung',
    'Empathie, Zuhören & Teamgeist',
    'Kreatives Problemlösen & Ideenreichtum',
    'Verständliche Kommunikation & Erklärung',
    'Eigeninitiative & Durchhaltevermögen',
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedStrengths = List<String>.from(widget.currentIdentity.strengths);
  }

  @override
  void dispose() {
    _customStrengthController.dispose();
    super.dispose();
  }

  void _toggleStrength(String strength) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedStrengths.contains(strength)) {
        _selectedStrengths.remove(strength);
      } else {
        _selectedStrengths.add(strength);
      }
    });
  }

  void _addCustomStrength() {
    final text = _customStrengthController.text.trim();
    if (text.isNotEmpty && !_selectedStrengths.contains(text)) {
      HapticFeedback.selectionClick();
      setState(() {
        _selectedStrengths.add(text);
        _customStrengthController.clear();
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

    HapticFeedback.selectionClick();
    setState(() => _isSaving = true);

    try {
      final updatedIdentity = widget.currentIdentity.copyWith(
        strengths: _selectedStrengths,
      );

      await _identityService.saveIdentity(widget.userId, updatedIdentity);

      if (!mounted) return;
      Navigator.of(context).pop(updatedIdentity);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Stärken gespeichert.',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: palette.textPrimary,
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
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Fehler beim Speichern: $e',
            style: const TextStyle(fontSize: 12.5, color: Colors.white),
          ),
          backgroundColor: Colors.redAccent.withValues(alpha: 0.85),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Widget _buildSelectionProgress(StoryJobPalette palette, Color accent) {
    final total = _availableStrengths.length;
    final ratio = (_selectedStrengths.length / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'STÄRKEN-PROFIL',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: palette.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '${_selectedStrengths.length} / $total',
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
        final strengthsAccent = palette.primaryViolet;
        final isBrightAccent = strengthsAccent.computeLuminance() > 0.45;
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
              'Deine Stärken',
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
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: strengthsAccent,
                        ),
                      )
                    : Text(
                        'Fertig',
                        style: TextStyle(
                          color: strengthsAccent,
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
                  color: strengthsAccent,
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
                        'Worauf kann man sich bei dir verlassen?',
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
                        'Wähle Stärken aus, die dein Handeln und Miteinander prägen.',
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildSelectionProgress(palette, strengthsAccent),
                      const SizedBox(height: 14),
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
                            Icon(
                              Icons.star_outline_rounded,
                              color: strengthsAccent,
                              size: 19,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _customStrengthController,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Eigene Stärke eintragen...',
                                  hintStyle: TextStyle(
                                    color: palette.textMuted,
                                    fontSize: 13,
                                  ),
                                  border: InputBorder.none,
                                ),
                                onSubmitted: (_) => _addCustomStrength(),
                              ),
                            ),
                            TextButton(
                              onPressed: _addCustomStrength,
                              child: Text(
                                'Hinzufügen',
                                style: TextStyle(
                                  color: strengthsAccent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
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
                              if (_selectedStrengths.any(
                                  (s) => !_availableStrengths.contains(s))) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 10, 16, 6),
                                  child: Text(
                                    'Eigene Stärken:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ..._selectedStrengths
                                    .where(
                                        (s) => !_availableStrengths.contains(s))
                                    .map((custom) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.check_circle_rounded,
                                          color: strengthsAccent,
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
                                          onTap: () => _toggleStrength(custom),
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
                              ..._availableStrengths.map((strength) {
                                final isSelected =
                                    _selectedStrengths.contains(strength);
                                return InkWell(
                                  onTap: () => _toggleStrength(strength),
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
                                                ? strengthsAccent.withValues(
                                                    alpha: 0.18)
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: isSelected
                                                  ? strengthsAccent
                                                  : palette.borderSubtle,
                                              width: 0.9,
                                            ),
                                          ),
                                          child: isSelected
                                              ? Center(
                                                  child: Icon(
                                                    Icons.check_rounded,
                                                    size: 14,
                                                    color: strengthsAccent,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            strength,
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
                            backgroundColor: strengthsAccent,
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
                                  'Stärken sichern',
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
