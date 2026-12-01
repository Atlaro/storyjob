// lib/features/Teams/screens/team_navigation_screen.dart
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/storyjob_crown_header.dart';
import 'package:storyjob/features/Teams/screens/company_public_profile_screen.dart';
import 'package:storyjob/features/Teams/screens/team_dashboard_screen.dart';
import 'package:storyjob/features/Teams/screens/team_talent_pool_screen.dart';
import 'package:storyjob/features/Teams/screens/teams_dna_screen.dart';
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
    HapticFeedback.selectionClick();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DialogListScreen(
          isTeamView: true,
          initialTabIndex: 0,
        ),
      ),
    );
  }

  void _openTeamCreationHub() {
    HapticFeedback.heavyImpact();
    showModalBottomSheet(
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
              color: StoryJobTheme.cardSurfaceElevated.withValues(alpha: 0.96),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(32)),
              border: Border(
                top: BorderSide(
                  color: StoryJobTheme.primaryViolet.withValues(alpha: 0.45),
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
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'Team-Story & Kultur teilen',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: StoryJobTheme.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Zeigt echte Menschen, Werte und euren Arbeitsalltag auf Augenhöhe.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: StoryJobTheme.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                _buildCreationCard(
                  icon: Icons.mic_rounded,
                  iconColor: StoryJobTheme.cyanAccent,
                  badgeText: '30 Sek.',
                  title: '🎙️  Team Voice Story',
                  subtitle: 'Eure Stimmen, Kultur & Teamgeist.',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const VoiceStoryRecorderScreen(isTeam: true),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationCard(
                  icon: Icons.videocam_rounded,
                  iconColor: StoryJobTheme.pinkMagenta,
                  badgeText: 'Kurzclip',
                  title: '📹  Team Video Story',
                  subtitle: 'Einblick ins Team und eure Zusammenarbeit.',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const VideoRecordingScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                _buildCreationCard(
                  icon: Icons.tune_rounded,
                  iconColor: StoryJobTheme.primaryViolet,
                  badgeText: 'Werte',
                  title: '✨  StoryJob® Teams DNA',
                  subtitle: 'Kultur, Werte & Zukunftsfähigkeit schärfen.',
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
                        style: const TextStyle(
                          color: StoryJobTheme.textPrimary,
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
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: StoryJobTheme.textSecondary,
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
            color: StoryJobTheme.textMuted.withValues(alpha: 0.7),
            size: 14,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        companyId: currentUserId,
        currentUserId: currentUserId,
      ),
    ];

    return Scaffold(
      backgroundColor: StoryJobTheme.backgroundBase,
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
                      color: StoryJobTheme.cardSurfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color:
                            StoryJobTheme.primaryViolet.withValues(alpha: 0.35),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: StoryJobTheme.primaryViolet
                              .withValues(alpha: 0.22),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.forum_rounded,
                      color: StoryJobTheme.cyanAccent,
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
        color: StoryJobTheme.primaryViolet,
        backgroundColor: StoryJobTheme.cardSurfaceElevated,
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
                  painter: _TeamNotchedNavBorderPainter(),
                ),
              ),
            ),
            SizedBox(
              height: 70,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(
                    icon: Icons.groups_outlined,
                    activeIcon: Icons.groups_rounded,
                    label: 'Teams',
                    index: 0,
                    activeColor: StoryJobTheme.cyanAccent,
                  ),
                  _buildNavItem(
                    icon: Icons.bolt_outlined,
                    activeIcon: Icons.bolt_rounded,
                    label: 'Match',
                    index: 1,
                    activeColor: StoryJobTheme.primaryViolet,
                    badgeCount: _matchBadgeCount,
                  ),
                  const SizedBox(width: 56),
                  _buildNavItem(
                    icon: Icons.tune_outlined,
                    activeIcon: Icons.tune_rounded,
                    label: 'DNA',
                    index: 2,
                    activeColor: StoryJobTheme.pinkMagenta,
                  ),
                  _buildNavItem(
                    icon: Icons.storefront_outlined,
                    activeIcon: Icons.storefront_rounded,
                    label: 'Profil',
                    index: 3,
                    activeColor: StoryJobTheme.cyanAccent,
                  ),
                ],
              ),
            ),
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                final double verticalOffset =
                    -12 + (_pulseAnimation.value - 1.0) * 8;

                return Positioned(
                  top: verticalOffset,
                  child: GestureDetector(
                    onTap: _openTeamCreationHub,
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
                                color: StoryJobTheme.primaryViolet
                                    .withValues(alpha: 0.35),
                                blurRadius: 18,
                                spreadRadius: 1,
                              ),
                              BoxShadow(
                                color: StoryJobTheme.cyanAccent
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
                            gradient: const LinearGradient(
                              colors: [
                                StoryJobTheme.cyanAccent,
                                StoryJobTheme.primaryViolet,
                                StoryJobTheme.pinkMagenta,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.50),
                              width: 1.3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.45),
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
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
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
                  color: isSelected ? activeColor : StoryJobTheme.textMuted,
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
                        color: StoryJobTheme.pinkMagenta,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$badgeCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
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
                color: isSelected
                    ? StoryJobTheme.textPrimary
                    : StoryJobTheme.textMuted,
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
  final String companyId;
  final String currentUserId;

  const _TeamProfileTab({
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
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: StoryJobTheme.cardSurfaceElevated.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  border: Border.all(color: StoryJobTheme.cardBorder),
                ),
                child: const Icon(
                  Icons.settings_outlined,
                  color: StoryJobTheme.textPrimary,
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
  @override
  void paint(Canvas canvas, Size size) {
    final double width = size.width;
    final double height = size.height;
    final double center = width / 2;
    const double notchRadius = 35.0;
    const double notchDepth = 13.0;
    const double shoulderWidth = 14.0;

    final fillPaint = Paint()
      ..color = StoryJobTheme.backgroundBase.withValues(alpha: 0.88)
      ..style = PaintingStyle.fill;
    final linePaint = Paint()
      ..color = StoryJobTheme.cardBorder.withValues(alpha: 0.8)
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}