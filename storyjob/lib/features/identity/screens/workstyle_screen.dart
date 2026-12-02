// lib/features/identity/screens/workstyle_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';

class WorkstyleScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity currentIdentity;

  const WorkstyleScreen({
    super.key,
    required this.userId,
    required this.currentIdentity,
  });

  @override
  State<WorkstyleScreen> createState() => _WorkstyleScreenState();
}

class _WorkstyleScreenState extends State<WorkstyleScreen> {
  final StoryIdentityService _identityService = StoryIdentityService();
  final TextEditingController _customWorkstyleController =
      TextEditingController();

  late List<String> _selectedWorkstyle;

  final List<String> _availableWorkstyles = const [
    'Eigenverantwortliche Gestaltung & Vertrauen',
    'Vor Ort & Hands-on im Geschehen',
    'Flexible Einteilung & Freiraum',
    'Enge Teamabsprachen auf Augenhöhe',
    'Strukturierte & planbare Abläufe',
    'Fokuszeit für ungestörte Vertiefung',
    'Offener Ideenaustausch & Rückmeldung',
    'Praxisnah, direkt & unbürokratisch',
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedWorkstyle = List<String>.from(widget.currentIdentity.workstyle);
  }

  @override
  void dispose() {
    _customWorkstyleController.dispose();
    super.dispose();
  }

  void _toggleWorkstyle(String style) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedWorkstyle.contains(style)) {
        _selectedWorkstyle.remove(style);
      } else {
        _selectedWorkstyle.add(style);
      }
    });
  }

  void _addCustomWorkstyle() {
    final text = _customWorkstyleController.text.trim();
    if (text.isNotEmpty && !_selectedWorkstyle.contains(text)) {
      HapticFeedback.lightImpact();
      setState(() {
        _selectedWorkstyle.add(text);
        _customWorkstyleController.clear();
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
        workstyle: _selectedWorkstyle,
      );

      await _identityService.saveIdentity(widget.userId, updatedIdentity);

      if (!mounted) return;
      Navigator.of(context).pop(updatedIdentity);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Arbeitsweise gespeichert.',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: palette.primaryText,
            ),
          ),
          backgroundColor: palette.surfaceElevated,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.borderSubtle),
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
    final totalOptions = _availableWorkstyles.length;
    final ratio = (_selectedWorkstyle.length / totalOptions).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.surfaceElevated.withValues(alpha: 0.92),
            palette.surfaceStandard.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.borderSubtle, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'AUSGEWÄHLTE ANKER',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '${_selectedWorkstyle.length} / $totalOptions',
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
        final workstyleAccent = palette.accentPrimary;
        final isBrightAccent = workstyleAccent.computeLuminance() > 0.45;
        final buttonFg =
            isBrightAccent ? const Color(0xFF0A0B10) : Colors.white;

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          appBar: AppBar(
            leading: IconButton(
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: palette.primaryText,
                size: 18,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              'Arbeitsweise',
              style: TextStyle(
                color: palette.primaryText,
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
                          color: workstyleAccent,
                        ),
                      )
                    : Text(
                        'Fertig',
                        style: TextStyle(
                          color: workstyleAccent,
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
                top: -75,
                right: -55,
                child: GlowOrb(
                  color: workstyleAccent,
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
                        'Wie arbeitest du am liebsten?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: palette.primaryText,
                          letterSpacing: -0.4,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wähle Punkte, die im Arbeitsalltag zu dir passen.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: palette.secondaryText,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildSelectionLine(palette, workstyleAccent),
                      const SizedBox(height: 14),

                      // EIGENE ARBEITSWEISE ERGÄNZEN
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color:
                              palette.surfaceElevated.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: palette.borderSubtle,
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.work_outline_rounded,
                              color: workstyleAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _customWorkstyleController,
                                style: TextStyle(
                                  color: palette.primaryText,
                                  fontSize: 13.5,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Eigene Arbeitsweise ergänzen...',
                                  hintStyle: TextStyle(
                                    color: palette.mutedText,
                                    fontSize: 13,
                                  ),
                                  border: InputBorder.none,
                                ),
                                onSubmitted: (_) => _addCustomWorkstyle(),
                              ),
                            ),
                            TextButton(
                              onPressed: _addCustomWorkstyle,
                              child: Text(
                                'Hinzufügen',
                                style: TextStyle(
                                  color: workstyleAccent,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // LISTE DER ARBEITSWEISEN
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
                              if (_selectedWorkstyle.any((s) =>
                                  !_availableWorkstyles.contains(s))) ...[
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 10, 16, 6),
                                  child: Text(
                                    'Eigene Ergänzungen:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: palette.mutedText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                ..._selectedWorkstyle
                                    .where((s) =>
                                        !_availableWorkstyles.contains(s))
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
                                          color: workstyleAccent,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            custom,
                                            style: TextStyle(
                                              color: palette.primaryText,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () => _toggleWorkstyle(custom),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 16,
                                            color: palette.mutedText,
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
                              ..._availableWorkstyles.map((style) {
                                final isSelected =
                                    _selectedWorkstyle.contains(style);
                                return InkWell(
                                  onTap: () => _toggleWorkstyle(style),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    color: isSelected
                                        ? workstyleAccent.withValues(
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
                                                ? workstyleAccent.withValues(
                                                    alpha: 0.20)
                                                : Colors.transparent,
                                            border: Border.all(
                                              color: isSelected
                                                  ? workstyleAccent
                                                  : palette.borderSubtle,
                                              width: 0.9,
                                            ),
                                          ),
                                          child: isSelected
                                              ? Center(
                                                  child: Icon(
                                                    Icons.check_rounded,
                                                    size: 14,
                                                    color: workstyleAccent,
                                                  ),
                                                )
                                              : null,
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            style,
                                            style: TextStyle(
                                              color: isSelected
                                                  ? palette.primaryText
                                                  : palette.secondaryText,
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
                            backgroundColor: workstyleAccent,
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
                                  'Arbeitsweise sichern',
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
