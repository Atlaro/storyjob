// lib/features/Teams/screens/team_dashboard_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/core/widgets/story_pulse_status_bar.dart';
import 'package:storyjob/features/Teams/screens/company_public_profile_screen.dart';
import 'package:storyjob/features/Teams/screens/teams_dna_screen.dart';
import 'package:storyjob/features/auth/screens/dna_auth_screen.dart';

class TeamDashboardScreen extends StatefulWidget {
  final String? teamId;
  final VoidCallback? onOpenTalentPool;

  const TeamDashboardScreen({
    super.key,
    this.teamId,
    this.onOpenTalentPool,
  });

  @override
  State<TeamDashboardScreen> createState() => _TeamDashboardScreenState();
}

class _TeamDashboardScreenState extends State<TeamDashboardScreen> {
  String get _effectiveTeamId {
    final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
    if (currentUid.isNotEmpty) return currentUid;
    return widget.teamId?.trim() ?? '';
  }

  bool _ensureTeamAccount() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
      HapticFeedback.lightImpact();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const DnaAuthScreen(selectedRole: 'team'),
        ),
      );
      return false;
    }
    return true;
  }

  void _openTeamIdentity() {
    if (!_ensureTeamAccount()) return;
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TeamsDnaScreen(),
      ),
    );
  }

  void _openPublicShowcase() {
    HapticFeedback.selectionClick();
    final teamId = _effectiveTeamId;
    if (teamId.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CompanyPublicProfileScreen(
          companyId: teamId,
          teamId: teamId,
          talentUid: FirebaseAuth.instance.currentUser?.uid ?? '',
        ),
      ),
    );
  }

  void _goToTalentPool() {
    HapticFeedback.selectionClick();
    widget.onOpenTalentPool?.call();
  }

  int _vitaCompletenessCount(Map<String, dynamic>? data) {
    if (data == null) return 0;
    final hasName = (data['name'] as String?)?.trim().isNotEmpty ?? false;
    final hasIndustry =
        (data['industry'] as String?)?.trim().isNotEmpty ?? false;
    final hasLocation =
        (data['location'] as String?)?.trim().isNotEmpty ?? false;
    final rawValues = data['values'] ?? data['cultureTags'];
    final hasValues = rawValues is List && rawValues.isNotEmpty;

    return [hasName, hasIndustry, hasLocation, hasValues]
        .where((ok) => ok)
        .length;
  }

  Widget _buildVitaProgressBar(
    StoryJobPalette palette,
    int completedCount,
  ) {
    const total = 4;
    final ratio = (completedCount / total).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'UNTERNEHMENS-VITA',
              style: TextStyle(
                color: palette.mutedText,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
            Text(
              '$completedCount / $total',
              style: TextStyle(
                color: palette.cyanAccent,
                fontSize: 11.5,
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
            valueColor: AlwaysStoppedAnimation<Color>(palette.cyanAccent),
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
        final topInset =
            MediaQuery.of(context).padding.top + kToolbarHeight + 12;
        final teamId = _effectiveTeamId;
        final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
        final primaryButtonFg =
            isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

        if (teamId.isEmpty) {
          return Scaffold(
            backgroundColor: palette.workspaceBackground,
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  'Kein aktives Team-Konto gefunden. Bitte mit dem Team-Zugang anmelden.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.secondaryText,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: palette.workspaceBackground,
          body: Stack(
            children: [
              Positioned(
                top: -75,
                right: -50,
                child: GlowOrb(
                  color: palette.primaryViolet,
                  size: 220,
                ),
              ),
              StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('companies')
                    .doc(teamId)
                    .snapshots(),
                builder: (context, teamSnapshot) {
                  final teamData = teamSnapshot.data?.data();
                  final rawName = teamData?['name'];
                  final teamName =
                      (rawName is String && rawName.trim().isNotEmpty)
                          ? rawName.trim()
                          : 'Team';
                  final completedCount = _vitaCompletenessCount(teamData);

                  return ListView(
                    padding: EdgeInsets.fromLTRB(16.0, topInset, 16.0, 110.0),
                    physics: const ClampingScrollPhysics(),
                    children: [
                      StoryPulseStatusBar(
                        isteam: true,
                        currentUserName: teamName,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Guten Tag,\n$teamName',
                        style: TextStyle(
                          color: palette.primaryText,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Unternehmens-Vita pflegen und Resonanzen mit Einzelpersonen aufbauen.',
                        style: TextStyle(
                          color: palette.secondaryText,
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: palette.primaryViolet,
                            foregroundColor: primaryButtonFg,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24),
                            ),
                          ),
                          onPressed: _openTeamIdentity,
                          icon: const Icon(Icons.tune_rounded, size: 19),
                          label: const Text(
                            'Team-DNA & Vita pflegen',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.primaryText,
                            side: BorderSide(
                              color:
                                  palette.primaryViolet.withValues(alpha: 0.40),
                              width: 0.9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(23),
                            ),
                          ),
                          onPressed: _openPublicShowcase,
                          icon: Icon(
                            Icons.visibility_outlined,
                            size: 18,
                            color: palette.cyanAccent,
                          ),
                          label: const Text(
                            'Unternehmens-Vita ansehen',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 26),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Resonanzen & Pool',
                            style: TextStyle(
                              color: palette.primaryText,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                            ),
                          ),
                          TextButton(
                            onPressed: _goToTalentPool,
                            child: Text(
                              'Pool öffnen',
                              style: TextStyle(
                                color: palette.cyanAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: palette.surfaceElevated,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: palette.borderSubtle,
                            width: 0.8,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: palette.primaryViolet
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.people_outline_rounded,
                                    color: palette.cyanAccent,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Resonanz-Pool & Impulse',
                                    style: TextStyle(
                                      color: palette.primaryText,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildVitaProgressBar(palette, completedCount),
                            const SizedBox(height: 12),
                            Text(
                              'Ankerpunkte entstehen, sobald die Vita gepflegt ist und Einzelpersonen ihre DNA teilen.',
                              style: TextStyle(
                                color: palette.secondaryText,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 40,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: palette.primaryText,
                                  side: BorderSide(
                                    color: palette.borderSubtle,
                                    width: 0.8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                                onPressed: _goToTalentPool,
                                child: const Text(
                                  'Pool ansehen',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
