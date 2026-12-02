// lib/features/identity/screens/communities_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/identity/services/story_identity_service.dart';

class CommunitiesScreen extends StatefulWidget {
  final String userId;
  final StoryIdentity currentIdentity;

  const CommunitiesScreen({
    super.key,
    required this.userId,
    required this.currentIdentity,
  });

  @override
  State<CommunitiesScreen> createState() => _CommunitiesScreenState();
}

class _CommunitiesScreenState extends State<CommunitiesScreen> {
  final StoryIdentityService _identityService = StoryIdentityService();
  final TextEditingController _customCommunityController =
      TextEditingController();

  late List<String> _selectedCommunities;

  final List<dynamic> _suggestedCommunities = const [
    {
      'title': 'Einsatzwesen & Katastrophenschutz',
      'icon': Icons.emergency_rounded,
      'color': Color(0xFFEF4444),
    },
    {
      'title': 'Sport- & Heimatvereine',
      'icon': Icons.sports_soccer_rounded,
      'color': StoryJobTheme.champagneGold,
    },
    {
      'title': 'Soziales Engagement & Nachbarschaft',
      'icon': Icons.volunteer_activism_rounded,
      'color': StoryJobTheme.primaryViolet,
    },
    {
      'title': 'Handwerk, Praxis & Gewerbe',
      'icon': Icons.handyman_rounded,
      'color': Color(0xFFF59E0B),
    },
    {
      'title': 'Klima, Natur & Nachhaltigkeit',
      'icon': Icons.eco_rounded,
      'color': Color(0xFF10B981),
    },
    {
      'title': 'Kreativ, Kultur & Musik',
      'icon': Icons.palette_rounded,
      'color': StoryJobTheme.cyanAccent,
    },
    {
      'title': 'Tech, Innovation & Digitales',
      'icon': Icons.devices_rounded,
      'color': Color(0xFF6366F1),
    },
  ];

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _selectedCommunities =
        List<String>.from(widget.currentIdentity.communities);
  }

  @override
  void dispose() {
    _customCommunityController.dispose();
    super.dispose();
  }

  void _toggleCommunity(String community) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedCommunities.contains(community)) {
        _selectedCommunities.remove(community);
      } else {
        _selectedCommunities.add(community);
      }
    });
  }

  void _addCustomCommunity() {
    final text = _customCommunityController.text.trim();
    if (text.isNotEmpty && !_selectedCommunities.contains(text)) {
      HapticFeedback.lightImpact();
      setState(() {
        _selectedCommunities.add(text);
        _customCommunityController.clear();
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
        communities: _selectedCommunities,
      );

      await _identityService.saveIdentity(widget.userId, updatedIdentity);

      if (!mounted) return;
      Navigator.of(context).pop(updatedIdentity);

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gemeinschaften gespeichert.',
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
    final total = _suggestedCommunities.length;
    final ratio = (_selectedCommunities.length / total).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            palette.cardSurfaceElevated.withValues(alpha: 0.92),
            palette.cardSurface.withValues(alpha: 0.96),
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
                'GEMEINSCHAFTEN & ENGAGEMENT',
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '${_selectedCommunities.length} /$total',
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
        final primaryAccent = palette.primaryViolet;
        final isBrightPrimary = primaryAccent.computeLuminance() > 0.45;
        final buttonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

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
              'Gemeinschaften & Vereine',
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
          ),
          body: Stack(
            children: [
              Positioned(
                top: -70,
                right: -50,
                child: GlowOrb(
                  color: palette.cyanAccent,
                  size: 220,
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Wo bringst du dich ein?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: palette.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Wähle Vereine, Initiativen oder Netzwerke, in denen du aktiv bist.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: palette.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildSelectionLine(palette, palette.cyanAccent),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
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
                              Icons.add_circle_outline_rounded,
                              color: palette.cyanAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _customCommunityController,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 13.5,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      'Eigenen Verein oder Projekt eintragen...',
                                  hintStyle: TextStyle(
                                    color: palette.textMuted,
                                    fontSize: 13,
                                  ),
                                  border: InputBorder.none,
                                ),
                                onSubmitted: (_) => _addCustomCommunity(),
                              ),
                            ),
                            TextButton(
                              onPressed: _addCustomCommunity,
                              child: Text(
                                'Hinzufügen',
                                style: TextStyle(
                                  color: palette.cyanAccent,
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
                        child: ListView(
                          physics: const BouncingScrollPhysics(),
                          children: [
                            if (_selectedCommunities.any((c) =>
                                !_suggestedCommunities
                                    .any((s) => s['title'] == c))) ...[
                              Text(
                                'Eigene Initiativen:',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _selectedCommunities
                                    .where((c) => !_suggestedCommunities
                                        .any((s) => s['title'] == c))
                                    .map((custom) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: palette.cyanAccent
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: palette.cyanAccent
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          custom,
                                          style: TextStyle(
                                            color: palette.textPrimary,
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        GestureDetector(
                                          onTap: () => _toggleCommunity(custom),
                                          child: Icon(
                                            Icons.close_rounded,
                                            size: 14,
                                            color: palette.cyanAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 16),
                            ],
                            ..._suggestedCommunities.map((item) {
                              final title = item['title'] as String;
                              final icon = item['icon'] as IconData;
                              final color = item['color'] as Color;
                              final isSelected =
                                  _selectedCommunities.contains(title);

                              return GestureDetector(
                                onTap: () => _toggleCommunity(title),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? color.withValues(alpha: 0.14)
                                        : palette.cardSurfaceElevated,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: isSelected
                                          ? color.withValues(alpha: 0.6)
                                          : palette.borderSubtle,
                                      width: isSelected ? 1.3 : 0.8,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: color.withValues(alpha: 0.18),
                                        ),
                                        child: Icon(
                                          icon,
                                          color: color,
                                          size: 19,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          title,
                                          style: TextStyle(
                                            color: palette.textPrimary,
                                            fontSize: 13.5,
                                            fontWeight: isSelected
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        isSelected
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                .radio_button_unchecked_rounded,
                                        color: isSelected
                                            ? color
                                            : palette.textMuted,
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed:
                              _isSaving ? null : () => _saveAndReturn(palette),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryAccent,
                            foregroundColor: buttonFg,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                            elevation: 0,
                          ),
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
                                  'Gemeinschaften sichern',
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
