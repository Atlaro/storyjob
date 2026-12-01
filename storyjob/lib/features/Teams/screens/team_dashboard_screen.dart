// lib/features/Teams/screens/team_dashboard_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/story_pulse_status_bar.dart';
import 'package:storyjob/features/Teams/screens/company_public_profile_screen.dart';
import 'package:storyjob/features/Teams/screens/teams_dna_screen.dart';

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

  void _openTeamIdentity() {
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const TeamsDnaScreen(),
      ),
    );
  }

  void _openPublicShowcase() {
    HapticFeedback.selectionClick();
    final teamId = _effectiveTeamId;
    if (teamId.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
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

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top + kToolbarHeight + 12;
    final teamId = _effectiveTeamId;

    if (teamId.isEmpty) {
      return const Scaffold(
        backgroundColor: StoryJobTheme.backgroundBase,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: Text(
              'Kein aktives Team-Konto gefunden. Bitte melde dich mit deinem Team-Zugang an.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: StoryJobTheme.textSecondary,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundBase,
      body: StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('companies')
            .doc(teamId)
            .snapshots(),
        builder: (context, teamSnapshot) {
          final rawData = teamSnapshot.data?.data();
          final teamData = rawData is Map ? rawData : null;
          final rawName = teamData?['name'];
          final teamName = (rawName is String && rawName.trim().isNotEmpty)
              ? rawName.trim()
              : 'Team';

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
                style: const TextStyle(
                  color: StoryJobTheme.textPrimary,
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Gruppe & Unternehmen: Präsentiere eure Kultur und finde passende Einzelpersonen auf Augenhöhe.',
                style: TextStyle(
                  color: StoryJobTheme.textSecondary,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: StoryJobTheme.primaryViolet,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onPressed: _openTeamIdentity,
                  icon: const Icon(Icons.auto_awesome_rounded, size: 19),
                  label: const Text(
                    'Team-DNA & Werte definieren',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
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
                    foregroundColor: StoryJobTheme.textPrimary,
                    side: BorderSide(
                      color: StoryJobTheme.primaryViolet.withValues(alpha: 0.40),
                      width: 0.9,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(23),
                    ),
                  ),
                  onPressed: _openPublicShowcase,
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 18,
                    color: StoryJobTheme.cyanAccent,
                  ),
                  label: const Text(
                    'Öffentliches Schaufenster ansehen',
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
                  const Text(
                    'Passende Talente & Impulse',
                    style: TextStyle(
                      color: StoryJobTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  TextButton(
                    onPressed: _goToTalentPool,
                    child: const Text(
                      'Pool öffnen',
                      style: TextStyle(
                        color: StoryJobTheme.cyanAccent,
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
                  color: StoryJobTheme.cardSurfaceElevated,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: StoryJobTheme.cardBorder,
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
                            color: StoryJobTheme.primaryViolet
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.people_outline_rounded,
                            color: StoryJobTheme.cyanAccent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Werte-Pool & Resonanzen',
                            style: TextStyle(
                              color: StoryJobTheme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Echte Werte-Passungen entstehen, sobald eure Team-DNA gepflegt ist und Einzelpersonen ihre Stärken-DNA teilen.',
                      style: TextStyle(
                        color: StoryJobTheme.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 40,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: StoryJobTheme.textPrimary,
                          side: const BorderSide(
                            color: StoryJobTheme.cardBorder,
                            width: 0.8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        onPressed: _goToTalentPool,
                        child: const Text(
                          'Talent-Pool ansehen',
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
    );
  }
}