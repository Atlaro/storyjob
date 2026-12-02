// lib/features/talent/screens/talent_navigation_screen.dart
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/story_pulse_status_bar.dart';
import 'package:storyjob/core/widgets/storyjob_crown_header.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/identity/models/story_identity.dart';
import 'package:storyjob/features/match/screens/story_match_screen.dart';
import 'package:storyjob/features/messages/screens/dialog_list_screen.dart';
import 'package:storyjob/features/profile/screens/my_story_screen.dart';
import 'package:storyjob/features/profile/screens/user_growth_profile_screen.dart';
import 'package:storyjob/features/record/screens/video_recording_screen.dart';
import 'package:storyjob/features/voice/screens/voice_story_recorder_screen.dart';

class TalentNavigationScreen extends StatefulWidget {
  const TalentNavigationScreen({super.key});

  @override
  State<TalentNavigationScreen> createState() => _TalentNavigationScreenState();
}

class _TalentNavigationScreenState extends State<TalentNavigationScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _currentIndex = 0;
  int _matchBadgeCount = 0;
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

  /// Erzwingt das Konto erst bei Speichern, Aufnehmen oder Dialog-Start –
  /// Erkunden und Filtern bleiben als Gast frei.
  bool _ensureAuthenticatedForAction() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.isAnonymous) {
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

  void _onItemTapped(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _currentIndex = index;
      if (index == 1) {
        _matchBadgeCount = 0;
      }
    });

    if (index == 0) {
      if (!_pulseController.isAnimating) _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  void _openStoryCreationHub(StoryJobPalette palette) {
    if (!_ensureAuthenticatedForAction()) return;
    HapticFeedback.selectionClick();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      isScrollControlled: true,
      builder: (ctx) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 36),
            decoration: BoxDecoration(
              color: palette.cardSurfaceElevated.withValues(alpha: 0.96),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(
                  color: palette.cyanAccent.withValues(alpha: 0.35),
                  width: 0.8,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 3.5,
                  decoration: BoxDecoration(
                    color: palette.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Stimme & Story teilen',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Zeig in eigenen Worten, was dich antreibt und ausmacht.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 24),
                _buildModernStoryCard(
                  palette: palette,
                  icon: Icons.mic_rounded,
                  iconColor: palette.cyanAccent,
                  badgeText: '30 Sek.',
                  title: 'Voice Story',
                  subtitle: 'Kurz und echt per Stimme einsprechen',
                  onTap: () {
                    Navigator.pop(ctx);
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            const VoiceStoryRecorderScreen(isTeam: false),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 14),
                _buildModernStoryCard(
                  palette: palette,
                  icon: Icons.videocam_rounded,
                  iconColor: palette.pinkMagenta,
                  badgeText: 'Kurzclip',
                  title: 'Video Story',
                  subtitle: 'Einblick in deinen Alltag & deine Arbeitsweise',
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModernStoryCard({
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
      hasNeonGlow: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconColor.withValues(alpha: 0.14),
              border: Border.all(
                color: iconColor.withValues(alpha: 0.42),
                width: 0.8,
              ),
            ),
            child: Icon(icon, color: iconColor, size: 23),
          ),
          const SizedBox(width: 16),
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
                          fontSize: 16,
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
                        color: iconColor.withValues(alpha: 0.14),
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
                const SizedBox(height: 4),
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

        final pages = [
          _TalentStoriesTab(
            palette: palette,
            onOpenCreationHub: () => _openStoryCreationHub(palette),
            onNavigateToTab: _onItemTapped,
            onEnsureAuth: _ensureAuthenticatedForAction,
          ),
          StoryMatchScreen(
            onOpenDna: () => _onItemTapped(2),
          ),
          _LiveDnaTab(userId: currentUserId),
          const MyStoryScreen(),
        ];

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          body: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
          extendBody: true,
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
                      painter: _NotchedNavBorderPainter(
                        fillColor:
                            palette.backgroundBase.withValues(alpha: 0.92),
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
                        icon: Icons.explore_outlined,
                        activeIcon: Icons.explore_rounded,
                        label: 'Stories',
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
                        icon: Icons.fingerprint_rounded,
                        activeIcon: Icons.fingerprint_rounded,
                        label: 'DNA',
                        index: 2,
                        activeColor: palette.pinkMagenta,
                      ),
                      _buildNavItem(
                        palette: palette,
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profil',
                        index: 3,
                        activeColor: palette.cyanAccent,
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
                        onTap: () => _openStoryCreationHub(palette),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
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
                              color: Colors.white.withValues(alpha: 0.45),
                              width: 0.9,
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.add_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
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

class _LiveDnaTab extends StatelessWidget {
  final String userId;

  const _LiveDnaTab({required this.userId});

  @override
  Widget build(BuildContext context) {
    if (userId.isEmpty) {
      return const UserGrowthProfileScreen(
        userId: '',
        identity: StoryIdentity(),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('story_identities')
          .doc(userId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? const <String, dynamic>{};
        final identity = data.isNotEmpty
            ? StoryIdentity.fromMap(data)
            : const StoryIdentity();

        return UserGrowthProfileScreen(
          userId: userId,
          identity: identity,
        );
      },
    );
  }
}

class _NotchedNavBorderPainter extends CustomPainter {
  final Color fillColor;
  final Color borderColor;

  const _NotchedNavBorderPainter({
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
      ..strokeWidth = 0.8;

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
  bool shouldRepaint(covariant _NotchedNavBorderPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor ||
      oldDelegate.borderColor != borderColor;
}

class _TalentStoriesTab extends StatefulWidget {
  final StoryJobPalette palette;
  final VoidCallback onOpenCreationHub;
  final void Function(int) onNavigateToTab;
  final bool Function() onEnsureAuth;

  const _TalentStoriesTab({
    required this.palette,
    required this.onOpenCreationHub,
    required this.onNavigateToTab,
    required this.onEnsureAuth,
  });

  @override
  State<_TalentStoriesTab> createState() => _TalentStoriesTabState();
}

class _TalentStoriesTabState extends State<_TalentStoriesTab> {
  int _refreshSeed = 0;

  Future<void> _onRefreshTab() async {
    HapticFeedback.selectionClick();
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() => _refreshSeed++);
  }

  Widget _buildConnectionPill(
    StoryJobPalette palette,
    String title,
    String detail,
    Color accent,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: 0.24),
          width: 0.8,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            detail,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final user = FirebaseAuth.instance.currentUser;
    final bool isGuest = user == null || user.isAnonymous;
    final firstName =
        (user?.displayName != null && user!.displayName!.isNotEmpty)
            ? user.displayName!.split(' ').first
            : (isGuest ? 'Gast' : 'Mitglied');

    final double screenHeight = MediaQuery.of(context).size.height;
    final bool isSmallScreen = screenHeight < 700;
    final double bottomPadding = isSmallScreen ? 130.0 : 110.0;

    final isBrightCyan = palette.cyanAccent.computeLuminance() > 0.45;
    final ctaFg = isBrightCyan ? const Color(0xFF0A0B10) : Colors.white;
    final isBrightViolet = palette.primaryViolet.computeLuminance() > 0.45;
    final secondaryBtnFg =
        isBrightViolet ? const Color(0xFF0A0B10) : Colors.white;

    return Scaffold(
      backgroundColor: palette.backgroundBase,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: palette.cyanAccent,
          backgroundColor: palette.cardSurfaceElevated,
          onRefresh: _onRefreshTab,
          child: SingleChildScrollView(
            key: ValueKey<int>(_refreshSeed),
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(11),
                          child: Image.asset(
                            palette.isLightAiry
                                ? 'assets/images/splash/branding_dark.png'
                                : 'assets/images/splash/branding.png',
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.auto_awesome_rounded,
                              color: palette.cyanAccent,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                            children: [
                              TextSpan(
                                text: 'Story',
                                style: TextStyle(color: palette.textPrimary),
                              ),
                              TextSpan(
                                text: 'Job\u2122',
                                style: TextStyle(color: palette.cyanAccent),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const StoryJobCrownHeader(
                      isTeam: false,
                      label: 'DNA',
                    ),
                    Semantics(
                      label: 'Gespräche öffnen',
                      button: true,
                      child: GestureDetector(
                        onTap: () {
                          if (!widget.onEnsureAuth()) return;
                          HapticFeedback.selectionClick();
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const DialogListScreen(
                                isTeamView: false,
                                initialTabIndex: 1,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: palette.cardSurfaceElevated,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: palette.cardBorder,
                              width: 0.8,
                            ),
                          ),
                          child: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: palette.textPrimary,
                            size: 19,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                StoryPulseStatusBar(
                  isteam: false,
                  currentUserName: firstName,
                ),
                const SizedBox(height: 22),
                Text(
                  'Hallo, $firstName',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isGuest
                      ? 'Potenzial sichtbar machen · Erst testen, Konto nur für Gespräche & Speichern.'
                      : 'Wer bin ich & was verbindet uns? · Deine Stimme und Impulse auf einen Blick.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                if (isGuest) ...[
                  const SizedBox(height: 12),
                  ActionChip(
                    avatar: Icon(
                      Icons.bookmark_add_outlined,
                      size: 16,
                      color: palette.cyanAccent,
                    ),
                    label: const Text('Konto für Gespräche & Speichern'),
                    backgroundColor: palette.cyanAccent.withValues(alpha: 0.12),
                    side: BorderSide(
                      color: palette.cyanAccent.withValues(alpha: 0.35),
                      width: 0.8,
                    ),
                    labelStyle: TextStyle(
                      color: palette.cyanAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    onPressed: widget.onEnsureAuth,
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: widget.onOpenCreationHub,
                    icon: Icon(
                      Icons.mic_rounded,
                      size: 21,
                      color: ctaFg,
                    ),
                    label: Text(
                      'Stimme aufnehmen',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: ctaFg,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.cyanAccent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Klartext-Brücke statt Prozentbalken
                GlassCard(
                  borderRadius: 22,
                  borderGradient: StoryJobTheme.dnaCardBorder,
                  hasNeonGlow: false,
                  padding: const EdgeInsets.all(18),
                  onTap: () => widget.onNavigateToTab(1),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Was verbindet uns?',
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: palette.cyanAccent,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildConnectionPill(
                        palette,
                        'Arbeitsweise & Alltag',
                        'Wie ihr zusammenarbeitet, entscheidet und Verantwortung teilt.',
                        palette.cyanAccent,
                      ),
                      const SizedBox(height: 10),
                      _buildConnectionPill(
                        palette,
                        'Werte & Haltung',
                        'Wofür ihr steht – jenseits von Lebenslauf-Schubladen.',
                        palette.primaryViolet,
                      ),
                      const SizedBox(height: 10),
                      _buildConnectionPill(
                        palette,
                        'Gemeinsame Wege',
                        'Wo sich eure Stärken und nächsten Schritte sinnvoll ergänzen.',
                        palette.pinkMagenta,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Echte Gesprächseinstiege aus geteilter Haltung – ohne Bewertung.',
                        style: TextStyle(
                          color: palette.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Kompakte DNA-Kurzaktion
                GlassCard(
                  borderRadius: 22,
                  hasNeonGlow: false,
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: LinearGradient(
                            colors: [
                              palette.primaryViolet,
                              palette.pinkMagenta,
                            ],
                          ),
                        ),
                        child: const Icon(
                          Icons.fingerprint_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'DNA · Wer bin ich?',
                              style: TextStyle(
                                color: palette.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Stärken, Werte & Stimme in 30 Sek.',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: () => widget.onNavigateToTab(2),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: palette.textPrimary,
                                    side: BorderSide(
                                      color: palette.borderSubtle,
                                      width: 0.8,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: const Text(
                                    'DNA öffnen',
                                    style: TextStyle(fontSize: 12.5),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () {
                                    if (!widget.onEnsureAuth()) return;
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            const VoiceStoryRecorderScreen(
                                          isTeam: false,
                                        ),
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: palette.primaryViolet,
                                    foregroundColor: secondaryBtnFg,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: const Text(
                                    'Einsprechen',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
