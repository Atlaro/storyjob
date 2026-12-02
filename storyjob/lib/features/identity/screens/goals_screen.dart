// lib/features/identity/screens/goals_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';

class GoalsScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity currentIdentity;

  const GoalsScreen({
    super.key,
    required this.userId,
    required this.currentIdentity,
  });

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final StoryIdentityService _identityService = StoryIdentityService();
  final TextEditingController _customGoalController = TextEditingController();

  late List<String> _selectedGoals;

  final List<String> _availableGoals = const [
    'Etwas Sinnvolles bewegen',
    'Praxis & Handwerk vertiefen',
    'Eigenes Team aufbauen & führen',
    'Verantwortung & Haltung leben',
    'Gemeinschaft voranbringen',
    'Nachhaltigen Wandel gestalten',
    'Neues wagen & gründen',
    'Freiraum & Flexibilität verbinden',
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedGoals = List.from(widget.currentIdentity.goals);
  }

  @override
  void dispose() {
    _customGoalController.dispose();
    super.dispose();
  }

  void _toggleGoal(String goal) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedGoals.contains(goal)) {
        _selectedGoals.remove(goal);
      } else {
        _selectedGoals.add(goal);
      }
    });
  }

  void _addCustomGoal() {
    final text = _customGoalController.text.trim();
    if (text.isNotEmpty && !_selectedGoals.contains(text)) {
      HapticFeedback.lightImpact();
      setState(() {
        _selectedGoals.add(text);
        _customGoalController.clear();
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

  Future<void> _saveAndReturn() async {
    if (!_ensureAccountForPersist()) return;

    HapticFeedback.mediumImpact();
    setState(() => _isSaving = true);
    final palette = StoryJobPalette.resolve(context);

    try {
      final updatedIdentity = widget.currentIdentity.copyWith(
        goals: _selectedGoals,
      );

      await _identityService.saveIdentity(widget.userId, updatedIdentity);

      if (!mounted) return;
      Navigator.of(context).pop(updatedIdentity);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Ziele gespeichert.',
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
    final totalOptions = _availableGoals.length;
    final ratio = (_selectedGoals.length / totalOptions).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated,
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
                'AUSGEWÄHLTE ZIELE',
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '${_selectedGoals.length} / $totalOptions',
                style: TextStyle(
                  color: accent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        const goalsAccent = StoryJobTheme.champagneGold;
        final isBrightAccent = goalsAccent.computeLuminance() > 0.45;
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
              'Ziele & Ausrichtung',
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
                onPressed: _isSaving ? null : _saveAndReturn,
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: goalsAccent,
                        ),
                      )
                    : const Text(
                        'Fertig',
                        style: TextStyle(
                          color: goalsAccent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18.0, 10.0, 18.0, 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Wohin soll dein Weg führen?',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Wähle Ankerpunkte für deine nächsten Schritte.',
                    style: TextStyle(
                      fontSize: 13.5,
                      color: palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildSelectionLine(palette, goalsAccent),
                  const SizedBox(height: 14),

                  // FREITEXT: EIGENES ZIEL ERGÄNZEN
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    decoration: BoxDecoration(
                      color: palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: palette.borderSubtle,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.flag_rounded,
                          color: goalsAccent,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _customGoalController,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13.5,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Eigenes Ziel ergänzen...',
                              hintStyle: TextStyle(
                                color: palette.textMuted,
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                            ),
                            onSubmitted: (_) => _addCustomGoal(),
                          ),
                        ),
                        TextButton(
                          onPressed: _addCustomGoal,
                          child: const Text(
                            'Hinzufügen',
                            style: TextStyle(
                              color: goalsAccent,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // LISTE DER ZIELE
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: palette.cardSurfaceElevated,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: palette.borderSubtle,
                          width: 0.8,
                        ),
                      ),
                      child: ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        children: [
                          if (_selectedGoals
                              .any((g) => !_availableGoals.contains(g))) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                              child: Text(
                                'Eigene Ergänzungen:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            ..._selectedGoals
                                .where((g) => !_availableGoals.contains(g))
                                .map((custom) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: goalsAccent,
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
                                      onTap: () => _toggleGoal(custom),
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
                          ..._availableGoals.map((goal) {
                            final isSelected = _selectedGoals.contains(goal);
                            return InkWell(
                              onTap: () => _toggleGoal(goal),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 13),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isSelected
                                            ? goalsAccent.withValues(
                                                alpha: 0.20)
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: isSelected
                                              ? goalsAccent
                                              : palette.borderSubtle,
                                          width: 0.9,
                                        ),
                                      ),
                                      child: isSelected
                                          ? const Center(
                                              child: Icon(
                                                Icons.check_rounded,
                                                size: 14,
                                                color: goalsAccent,
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Text(
                                        goal,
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
                      onPressed: _isSaving ? null : _saveAndReturn,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: goalsAccent,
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
                              'Ziele sichern',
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
        );
      },
    );
  }
}
