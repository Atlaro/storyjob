// lib/features/identity/screens/interests_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';

class InterestsScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity currentIdentity;

  const InterestsScreen({
    super.key,
    required this.userId,
    required this.currentIdentity,
  });

  @override
  State<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends State<InterestsScreen> {
  final StoryIdentityService _identityService = StoryIdentityService();
  final TextEditingController _customInterestController =
      TextEditingController();

  late List<String> _selectedInterests;

  final List<String> _availableInterests = const [
    'Handwerk & Baupraxis',
    'Erneuerbare Energien & Photovoltaik',
    'Einsatzwesen & Katastrophenschutz',
    'Nachhaltigkeit & GreenTech',
    'Zukunftstechnologien & KI',
    'Kultur, Musik & Autorenschaft',
    'Gesundheit, Pflege & Wellbeing',
    'Sport, Natur & Bewegung',
    'Gemeinwohl & Soziale Initiativen',
    'Vertrieb, Dialog & Beratung',
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedInterests = List<String>.from(widget.currentIdentity.interests);
  }

  @override
  void dispose() {
    _customInterestController.dispose();
    super.dispose();
  }

  void _toggleInterest(String interest) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedInterests.contains(interest)) {
        _selectedInterests.remove(interest);
      } else {
        _selectedInterests.add(interest);
      }
    });
  }

  void _addCustomInterest() {
    final text = _customInterestController.text.trim();
    if (text.isNotEmpty && !_selectedInterests.contains(text)) {
      HapticFeedback.lightImpact();
      setState(() {
        _selectedInterests.add(text);
        _customInterestController.clear();
      });
    }
  }

  bool _ensureAccountForPersist() {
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

  Future<void> _saveAndReturn(StoryJobPalette palette) async {
    if (!_ensureAccountForPersist()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);

    try {
      final updatedIdentity = widget.currentIdentity.copyWith(
        interests: _selectedInterests,
      );

      await _identityService.saveIdentity(widget.userId, updatedIdentity);

      if (!mounted) return;
      Navigator.of(context).pop(updatedIdentity);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Interessen gespeichert.',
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
    final total = _availableInterests.length;
    final ratio = (_selectedInterests.length / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'THEMEN-AUSWAHL',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: palette.textMuted,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '${_selectedInterests.length} / $total',
              style: TextStyle(
                fontSize: 12,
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
        final interestsAccent = palette.cyanAccent;
        final isBrightAccent = interestsAccent.computeLuminance() > 0.45;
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
              'Deine Interessen',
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
                          color: interestsAccent,
                        ),
                      )
                    : Text(
                        'Fertig',
                        style: TextStyle(
                          color: interestsAccent,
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
                  color: interestsAccent,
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
                        'Welche Themen bewegen dich?',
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
                        'Wähle Interessengebiete für passenden Austausch und Resonanz.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: palette.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildSelectionLine(palette, interestsAccent),
                      const SizedBox(height: 14),

                      // FREITEXT: EIGENES THEMA ERGÄNZEN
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
                              Icons.tag_rounded,
                              color: interestsAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _customInterestController,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Eigenes Thema eintragen...',
                                  hintStyle: TextStyle(
                                    color: palette.textMuted,
                                    fontSize: 13,
                                  ),
                                  border: InputBorder.none,
                                ),
                                onSubmitted: (_) => _addCustomInterest(),
                              ),
                            ),
                            TextButton(
                              onPressed: _addCustomInterest,
                              child: Text(
                                'Hinzufügen',
                                style: TextStyle(
                                  color: interestsAccent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // LISTE DER INTERESSEN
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
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            children: [
                              if (_selectedInterests.any(
                                  (i) => !_availableInterests.contains(i))) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 10, 16, 6),
                                  child: Text(
                                    'Eigene Themen:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ..._selectedInterests
                                    .where(
                                        (i) => !_availableInterests.contains(i))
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
                                          color: interestsAccent,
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
                                          onTap: () => _toggleInterest(custom),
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
                              ..._availableInterests.map((interest) {
                                final isSelected =
                                    _selectedInterests.contains(interest);
                                return InkWell(
                                  onTap: () => _toggleInterest(interest),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    color: isSelected
                                        ? interestsAccent.withValues(
                                            alpha: 0.08)
                                        : Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 22,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: isSelected
                                                ? interestsAccent.withValues(
                                                    alpha: 0.20)
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: isSelected
                                                  ? interestsAccent
                                                  : palette.borderSubtle,
                                              width: 0.9,
                                            ),
                                          ),
                                          child: isSelected
                                              ? Center(
                                                  child: Icon(
                                                    Icons.check_rounded,
                                                    size: 14,
                                                    color: interestsAccent,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            interest,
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
                            backgroundColor: interestsAccent,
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
                                  'Interessen sichern',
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
