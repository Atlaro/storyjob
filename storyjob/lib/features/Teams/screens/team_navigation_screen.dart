// lib/features/Teams/screens/team_navigation_screen.dart
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/storyjob_crown_header.dart';
import 'package:storyjob/features/Teams/screens/company_public_profile_screen.dart';
import 'package:storyjob/features/Teams/screens/team_dashboard_screen.dart';
import 'package:storyjob/features/Teams/screens/team_talent_pool_screen.dart';
import 'package:storyjob/features/Teams/screens/teams_dna_screen.dart';
import 'package:storyjob/features/auth/screens/dna_auth_screen.dart';
import 'package:storyjob/features/messages/screens/dialog_list_screen.dart';
import 'package:storyjob/features/record/screens/video_recording_screen.dart';
import 'package:storyjob/features/settings/screens/settings_screen.dart';
import 'package:storyjob/features/voice/screens/voice_story_recorder_screen.dart';

class TeamNavigationScreen extends StatefulWidget {
  const TeamNavigationScreen({super.key});

  @override
  State<TeamNavigationScreen> createState() => _TeamNavigationScreenState();
}

class _TeamNavigationScreenState extends State<TeamNavigationScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _currentIndex = 0;
  final int _matchBadgeCount = 0;
  int _refreshSeed = 0;
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.94, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_currentIndex == 0 && !_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    super.dispose();
  }

  /// Teams arbeiten mit einem Konto statt Gastzugang.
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

  Future<void> _onRefreshTeamSection() async {
    HapticFeedback.lightImpact();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() => _refreshSeed++);
  }

  void _onItemTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
    });

    if (index == 0) {
      if (!_pulseController.isAnimating) _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  void _openTeamDialogs() {
    if (!_ensureTeamAccount()) return;
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DialogListScreen(
          isTeamView: true,
          initialTabIndex: 0,
        ),
      ),
    );
  }

  void _openTeamCreationHub(StoryJobPalette palette) {
    if (!_ensureTeamAccount()) return;
    HapticFeedback.heavyImpact();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      isScrollControlled: true,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
            decoration: BoxDecoration(
              color: palette.cardSurfaceElevated.withValues(alpha: 0.96),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border(
                top: BorderSide(
                  color: palette.primaryViolet.withValues(alpha: 0.45),
                  width: 1.2,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.50),
                  blurRadius: 30,
                  offset: const Offset(0, -10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Team-Story & Alltag teilen',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Zusammenarbeit und Arbeitsalltag sichtbar machen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                _buildCreationCard(
                  palette: palette,
                  icon: Icons.mic_rounded,
                  iconColor: palette.cyanAccent,
                  badgeText: '30 Sek.',
                  title: 'Team Voice Story',
                  subtitle: 'Stimmen & Alltag im Team.',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const VoiceStoryRecorderScreen(isTeam: true),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                _buildCreationCard(
                  palette: palette,
                  icon: Icons.videocam_rounded,
                  iconColor: palette.pinkMagenta,
                  badgeText: 'Kurzclip',
                  title: 'Team Video Story',
                  subtitle: 'Einblick in Abläufe & Projekte.',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const VideoRecordingScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                _buildCreationCard(
                  palette: palette,
                  icon: Icons.tune_rounded,
                  iconColor: palette.primaryViolet,
                  badgeText: 'Vita',
                  title: 'StoryJob® Teams DNA',
                  subtitle: 'Arbeitsweise & Unternehmens-Vita pflegen.',
                  onTap: () {
                    Navigator.pop(ctx);
                    _onItemTapped(2);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCreationCard({
    required StoryJobPalette palette,
    required IconData icon,
    required Color iconColor,
    required String badgeText,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      borderRadius: 22,
      borderGradient: StoryJobTheme.dnaCardBorder,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.16),
              border: Border.all(
                color: iconColor.withValues(alpha: 0.45),
                width: 1.3,
              ),
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: palette.textPrimary,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: iconColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: iconColor.withValues(alpha: 0.35),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        badgeText,
                        style: TextStyle(
                          color: iconColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12.5,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.arrow_forward_ios_rounded,
            color: palette.textMuted.withValues(alpha: 0.7),
            size: 14,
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
        final currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

        final screens = [
          TeamDashboardScreen(
            teamId: currentUserId,
            onOpenTalentPool: () => _onItemTapped(1),
          ),
          TeamTalentPoolScreen(
            teamId: currentUserId,
          ),
          const TeamsDnaScreen(),
          _TeamProfileTab(
            palette: palette,
            companyId: currentUserId,
            currentUserId: currentUserId,
          ),
        ];

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          extendBodyBehindAppBar: true,
          extendBody: true,
          appBar: _currentIndex == 3
              ? null
              : AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  centerTitle: true,
                  title: const StoryJobCrownHeader(
                    isTeam: true,
                    label: 'Teams',
                  ),
                  actions: [
                    IconButton(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: palette.cardSurfaceElevated,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                palette.primaryViolet.withValues(alpha: 0.35),
                            width: 1.1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  palette.primaryViolet.withValues(alpha: 0.22),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.forum_rounded,
                          color: palette.cyanAccent,
                          size: 18,
                        ),
                      ),
                      onPressed: _openTeamDialogs,
                      tooltip: 'Team-Dialoge',
                    ),
                    const SizedBox(width: 8),
                  ],
                ),
          body: RefreshIndicator(
            color: palette.primaryViolet,
            backgroundColor: palette.cardSurfaceElevated,
            onRefresh: _onRefreshTeamSection,
            child: KeyedSubtree(
              key: ValueKey<int>(_refreshSeed),
              child: IndexedStack(
                index: _currentIndex,
                children: screens,
              ),
            ),
          ),
          bottomNavigationBar: SizedBox(
            height: 74,
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: CustomPaint(
                      size: const Size(double.infinity, 74),
                      painter: _TeamNotchedNavBorderPainter(
                        fillColor:
                            palette.backgroundBase.withValues(alpha: 0.90),
                        borderColor: palette.cardBorder,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 70,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildNavItem(
                        palette: palette,
                        icon: Icons.groups_outlined,
                        activeIcon: Icons.groups_rounded,
                        label: 'Teams',
                        index: 0,
                        activeColor: palette.cyanAccent,
                      ),
                      _buildNavItem(
                        palette: palette,
                        icon: Icons.bolt_outlined,
                        activeIcon: Icons.bolt_rounded,
                        label: 'Match',
                        index: 1,
                        activeColor: palette.primaryViolet,
                        badgeCount: _matchBadgeCount,
                      ),
                      const SizedBox(width: 56),
                      _buildNavItem(
                        palette: palette,
                        icon: Icons.tune_outlined,
                        activeIcon: Icons.tune_rounded,
                        label: 'DNA',
                        index: 2,
                        activeColor: palette.pinkMagenta,
                      ),
                      _buildNavItem(
                        palette: palette,
                        icon: Icons.storefront_outlined,
                        activeIcon: Icons.storefront_rounded,
                        label: 'Profil',
                        index: 3,
                        activeColor: palette.cyanAccent,
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: -12,
                  child: AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return GestureDetector(
                        onTap: () => _openTeamCreationHub(palette),
                        behavior: HitTestBehavior.opaque,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 56 * _pulseAnimation.value,
                              height: 56 * _pulseAnimation.value,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: palette.primaryViolet
                                        .withValues(alpha: 0.35),
                                    blurRadius: 18,
                                    spreadRadius: 1,
                                  ),
                                  BoxShadow(
                                    color: palette.cyanAccent
                                        .withValues(alpha: 0.25),
                                    blurRadius: 20,
                                    spreadRadius: 1,
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    palette.cyanAccent,
                                    palette.primaryViolet,
                                    palette.pinkMagenta,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                  color: palette.textPrimary
                                      .withValues(alpha: 0.35),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.35),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.add_rounded,
                                  color: Colors.white,
                                  size: 30,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNavItem({
    required StoryJobPalette palette,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int index,
    required Color activeColor,
    int badgeCount = 0,
  }) {
    final bool isSelected = _currentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onItemTapped(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  color: isSelected ? activeColor : palette.textMuted,
                  size: 21,
                ),
                if (badgeCount > 0)
                  Positioned(
                    right: -8,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4.5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: palette.pinkMagenta,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? palette.textPrimary : palette.textMuted,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamProfileTab extends StatelessWidget {
  final StoryJobPalette palette;
  final String companyId;
  final String currentUserId;

  const _TeamProfileTab({
    required this.palette,
    required this.companyId,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CompanyPublicProfileScreen(
          companyId: companyId,
          teamId: companyId,
          talentUid: currentUserId,
        ),
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: 16,
          child: Semantics(
            label: 'Einstellungen öffnen',
            button: true,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: palette.cardSurfaceElevated.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  border: Border.all(color: palette.cardBorder),
                ),
                child: Icon(
                  Icons.settings_outlined,
                  color: palette.textPrimary,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamNotchedNavBorderPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _TeamNotchedNavBorderPainter({
    required this.fillColor,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final double center = width / 2;
    const double notchRadius = 35.0;
    const double notchDepth = 13.0;
    const double shoulderWidth = 14.0;

    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final path = Path();
    path.moveTo(0, 0);
    path.lineTo(center - notchRadius - shoulderWidth, 0);
    path.cubicTo(
      center - notchRadius,
      0,
      center - notchRadius + 5,
      notchDepth,
      center,
      notchDepth,
    );
    path.cubicTo(
      center + notchRadius - 5,
      notchDepth,
      center + notchRadius,
      0,
      center + notchRadius + shoulderWidth,
      0,
    );
    path.lineTo(width, 0);
    path.lineTo(width, height);
    path.lineTo(0, height);
    path.close();

    canvas.drawPath(path, fillPaint);

    final borderPath = Path();
    borderPath.moveTo(0, 0);
    borderPath.lineTo(center - notchRadius - shoulderWidth, 0);
    borderPath.cubicTo(
      center - notchRadius,
      0,
      center - notchRadius + 5,
      notchDepth,
      center,
      notchDepth,
    );
    borderPath.cubicTo(
      center + notchRadius - 5,
      notchDepth,
      center + notchRadius,
      0,
      center + notchRadius + shoulderWidth,
      0,
    );
    borderPath.lineTo(width, 0);
    canvas.drawPath(borderPath, linePaint);
  }

  @override
  bool shouldRepaint(covariant _TeamNotchedNavBorderPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}
