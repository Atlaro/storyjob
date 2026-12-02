// lib/features/messages/screens/dialog_list_screen.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glow_orb.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/messages/screens/story_dialog_screen.dart';
import 'package:storyjob/features/profile/widgets/security_trust_widget.dart';

class DialogListScreen extends StatefulWidget {
  final int initialTabIndex;
  final bool isTeamView;

  const DialogListScreen({
    super.key,
    this.initialTabIndex = 0,
    this.isTeamView = false,
  });

  @override
  State<DialogListScreen> createState() => _DialogListScreenState();
}

class _DialogListScreenState extends State<DialogListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _buildDialogId(String? currentUserId, String fallbackPartnerKey) {
    final cleanPartner =
        fallbackPartnerKey.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
    if (currentUserId == null || currentUserId.isEmpty) {
      return 'dialog_$cleanPartner';
    }
    final pair = [currentUserId, cleanPartner]..sort();
    return 'dialog_${pair.first}_${pair.last}';
  }

  bool _ensureAccountForDialog(BuildContext context) {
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final currentUserId = FirebaseAuth.instance.currentUser?.uid;
        final roleAccent =
            widget.isTeamView ? palette.primaryViolet : palette.cyanAccent;

        return Scaffold(
          backgroundColor: palette.backgroundBase,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: Navigator.canPop(context)
                ? IconButton(
                    icon: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: palette.textPrimary,
                      size: 18,
                    ),
                    onPressed: () => Navigator.pop(context),
                  )
                : null,
            title: Row(
              children: [
                Text(
                  'Dialoge',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: roleAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: roleAccent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    widget.isTeamView ? 'TEAMS' : 'DNA',
                    style: TextStyle(
                      color: roleAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Datensicherheit',
                icon: Icon(
                  Icons.shield_outlined,
                  color: palette.textSecondary,
                  size: 20,
                ),
                onPressed: () => SecurityTrustWidget.show(context),
              ),
              const SizedBox(width: 8),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: palette.cardSurfaceElevated,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.cardBorder),
                  ),
                  child: TabBar(
                    controller: _tabController,
                    onTap: (_) => HapticFeedback.selectionClick(),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    indicator: BoxDecoration(
                      color: palette.primaryViolet.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: palette.primaryViolet.withValues(alpha: 0.45),
                      ),
                    ),
                    labelColor: palette.textPrimary,
                    unselectedLabelColor: palette.textSecondary,
                    labelStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                    tabs: const [
                      Tab(text: 'Nachrichten'),
                      Tab(text: 'Hinweise'),
                    ],
                  ),
                ),
              ),
            ),
          ),
          body: Stack(
            children: [
              Positioned(
                top: -75,
                right: -50,
                child: GlowOrb(
                  color: roleAccent,
                  size: 220,
                ),
              ),
              SafeArea(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _MessagesTab(
                      palette: palette,
                      currentUserId: currentUserId,
                      isTeamView: widget.isTeamView,
                      buildDialogId: _buildDialogId,
                      ensureAccount: () => _ensureAccountForDialog(context),
                    ),
                    _NotificationsTab(
                      palette: palette,
                      currentUserId: currentUserId,
                      isTeamView: widget.isTeamView,
                      buildDialogId: _buildDialogId,
                      ensureAccount: () => _ensureAccountForDialog(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MessagesTab extends StatelessWidget {
  final StoryJobPalette palette;
  final String? currentUserId;
  final bool isTeamView;
  final String Function(String? currentUserId, String fallbackPartnerKey)
      buildDialogId;
  final bool Function() ensureAccount;

  const _MessagesTab({
    required this.palette,
    required this.currentUserId,
    required this.isTeamView,
    required this.buildDialogId,
    required this.ensureAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 10),
          child: Text(
            isTeamView
                ? 'Gespräche mit Profilen auf Augenhöhe.'
                : 'Gespräche mit Teams auf gemeinsamer Basis.',
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: currentUserId != null && currentUserId!.isNotEmpty
                ? FirebaseFirestore.instance
                    .collection('dialogs')
                    .where('participants', arrayContains: currentUserId)
                    .orderBy('lastMessageTimestamp', descending: true)
                    .snapshots()
                : FirebaseFirestore.instance
                    .collection('dialogs')
                    .limit(20)
                    .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _buildLegacyStream(context);
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return Center(
                  child: CircularProgressIndicator(
                    color: palette.cyanAccent,
                    strokeWidth: 2,
                  ),
                );
              }
              final docs = snapshot.data?.docs ?? const [];
              if (docs.isEmpty) {
                return _buildLegacyStream(context);
              }
              return _buildDialogListView(context, docs);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLegacyStream(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('story_dialogs').snapshots(),
      builder: (context, legacySnap) {
        if (legacySnap.connectionState == ConnectionState.waiting &&
            !legacySnap.hasData) {
          return Center(
            child: CircularProgressIndicator(
              color: palette.cyanAccent,
              strokeWidth: 2,
            ),
          );
        }
        final legacyDocs = legacySnap.data?.docs ?? const [];
        if (legacyDocs.isEmpty) {
          return _EmptyInfoState(
            palette: palette,
            icon: Icons.forum_outlined,
            title: 'Noch keine aktiven Dialoge',
            subtitle:
                'Sobald zwischen Profilen Resonanz entsteht, startet der Dialog hier.',
          );
        }
        return _buildDialogListView(context, legacyDocs);
      },
    );
  }

  Widget _buildDialogListView(
    BuildContext context,
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 40),
      itemCount: docs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final doc = docs[index];
        final data = doc.data();

        final partnerName = (data['partnerName'] as String?) ??
            (data['targetName'] as String?) ??
            'Kontakt';
        final roleTitle = (data['roleTitle'] as String?) ??
            (data['roleContext'] as String?) ??
            'Austausch auf Augenhöhe';
        final matchScore = (data['matchScore'] as String?) ??
            (data['resonanceLevel'] as String?) ??
            'Resonanz';
        final lastMessage =
            (data['lastMessage'] as String?) ?? 'Dialog gestartet';
        final timeStr = (data['time'] as String?) ?? 'Heute';

        return Container(
          decoration: BoxDecoration(
            color: palette.cardSurfaceElevated,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.cardBorder),
          ),
          child: ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            leading: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.cardSurface,
                border: Border.all(
                  color: palette.primaryViolet.withValues(alpha: 0.45),
                  width: 1.2,
                ),
              ),
              child: Center(
                child: Text(
                  partnerName.isNotEmpty ? partnerName[0].toUpperCase() : 'S',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    partnerName,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  timeStr,
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        roleTitle,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.cyanAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        matchScore,
                        style: TextStyle(
                          color: palette.cyanAccent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  lastMessage,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12.5,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            trailing: Icon(
              Icons.arrow_forward_ios_rounded,
              color: palette.textMuted,
              size: 12,
            ),
            onTap: () {
              if (!ensureAccount()) return;
              HapticFeedback.selectionClick();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => StoryDialogScreen(
                    chatId: doc.id,
                    targetName: partnerName,
                    roleContext: roleTitle,
                    matchScore: matchScore,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _NotificationsTab extends StatelessWidget {
  final StoryJobPalette palette;
  final String? currentUserId;
  final bool isTeamView;
  final String Function(String? currentUserId, String fallbackPartnerKey)
      buildDialogId;
  final bool Function() ensureAccount;

  const _NotificationsTab({
    required this.palette,
    required this.currentUserId,
    required this.isTeamView,
    required this.buildDialogId,
    required this.ensureAccount,
  });

  Widget _buildUnreadLine(int unreadCount, int totalCount) {
    final ratio =
        totalCount <= 0 ? 0.0 : (unreadCount / totalCount).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'UNGELESENE HINWEISE',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                '$unreadCount / $totalCount',
                style: TextStyle(
                  color: palette.cyanAccent,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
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
              minHeight: 4,
              backgroundColor: palette.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(palette.cyanAccent),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (currentUserId == null || currentUserId!.isEmpty) {
      return _EmptyInfoState(
        palette: palette,
        icon: Icons.notifications_none_rounded,
        title: 'Noch keine Hinweise',
        subtitle: 'Merklisten, Story-Aufrufe und neue Impulse erscheinen hier.',
      );
    }

    final isBrightPrimary = palette.primaryViolet.computeLuminance() > 0.45;
    final buttonFg = isBrightPrimary ? const Color(0xFF0A0B10) : Colors.white;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('recipientId', isEqualTo: currentUserId)
          .orderBy('createdAt', descending: true)
          .limit(30)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _EmptyInfoState(
            palette: palette,
            icon: Icons.notifications_none_rounded,
            title: 'Hinweise werden vorbereitet',
            subtitle:
                'Sobald Teams oder Profile auf deine Stories reagieren, siehst du es hier.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(
              color: palette.cyanAccent,
              strokeWidth: 2,
            ),
          );
        }

        final docs = snapshot.data?.docs ?? const [];
        if (docs.isEmpty) {
          return _EmptyInfoState(
            palette: palette,
            icon: Icons.favorite_border_rounded,
            title: isTeamView
                ? 'Noch keine Profil-Signale'
                : 'Noch keine Team-Signale',
            subtitle: isTeamView
                ? 'Wenn Profile eure Team-Story merken oder anhören, könnt ihr hier direkt starten.'
                : 'Wenn Teams deine Story merken oder anhören, kannst du hier direkt antworten.',
          );
        }

        final unreadCount = docs.where((d) => d.data()['read'] != true).length;

        return Column(
          children: [
            _buildUnreadLine(unreadCount, docs.length),
            Expanded(
              child: ListView.separated(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
                itemCount: docs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();

                  final actorName = (data['actorName'] as String?) ?? 'Kontakt';
                  final storyTitle = (data['storyTitle'] as String?) ??
                      (data['roleContext'] as String?) ??
                      'Story';
                  final actionType = (data['type'] as String?) ?? 'favorite';
                  final matchScore =
                      (data['matchScore'] as String?) ?? 'Resonanz';
                  final isUnread = data['read'] != true;

                  final actionText = actionType == 'favorite'
                      ? 'hat „$storyTitle“ gemerkt.'
                      : actionType == 'listen'
                          ? 'hat „$storyTitle“ angehört.'
                          : 'zeigt Interesse an „$storyTitle“.';

                  final ctaLabel =
                      isTeamView ? 'Dialog starten' : 'Nachricht senden';

                  return Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: palette.cardSurfaceElevated,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isUnread
                            ? palette.cyanAccent.withValues(alpha: 0.40)
                            : palette.cardBorder,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    palette.cyanAccent.withValues(alpha: 0.14),
                              ),
                              child: Icon(
                                actionType == 'favorite'
                                    ? Icons.bookmark_rounded
                                    : Icons.graphic_eq_rounded,
                                color: palette.cyanAccent,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: palette.textSecondary,
                                    height: 1.35,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: actorName,
                                      style: TextStyle(
                                        color: palette.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const TextSpan(text: ' '),
                                    TextSpan(text: actionText),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: palette.primaryViolet
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                matchScore,
                                style: TextStyle(
                                  color: palette.textPrimary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              if (!ensureAccount()) return;
                              HapticFeedback.mediumImpact();
                              if (isUnread) {
                                await doc.reference.update({'read': true});
                              }
                              if (!context.mounted) return;
                              final rawChatId = data['chatId'] as String?;
                              final targetChatId =
                                  (rawChatId != null && rawChatId.isNotEmpty)
                                      ? rawChatId
                                      : buildDialogId(currentUserId, actorName);
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => StoryDialogScreen(
                                    chatId: targetChatId,
                                    targetName: actorName,
                                    roleContext: storyTitle,
                                    matchScore: matchScore,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.forum_rounded, size: 14),
                            label: Text(
                              ctaLabel,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: palette.primaryViolet,
                              foregroundColor: buttonFg,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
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
        );
      },
    );
  }
}

class _EmptyInfoState extends StatelessWidget {
  final StoryJobPalette palette;
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyInfoState({
    required this.palette,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated,
                shape: BoxShape.circle,
                border: Border.all(color: palette.cardBorder),
              ),
              child: Icon(
                icon,
                size: 36,
                color: palette.cyanAccent,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: palette.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
