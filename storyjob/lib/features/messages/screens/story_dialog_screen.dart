// lib/features/messages/screens/story_dialog_screen.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/services/app_services.dart';
import 'package:storyjob/core/services/audio_service.dart';
import 'package:storyjob/core/services/match_analytics_service.dart';
import 'package:storyjob/core/services/story_symbiosis_service.dart';
import 'package:storyjob/core/services/story_symbiosis_telemetry.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';
import 'package:storyjob/core/widgets/glass_card.dart';
import 'package:storyjob/core/widgets/story_waveform_widget.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';
import 'package:storyjob/features/auth/screens/guest_upgrade_screen.dart';
import 'package:storyjob/features/match/services/match_intelligence_service.dart';
import 'package:storyjob/features/messages/models/message_model.dart';
import 'package:storyjob/features/messages/widgets/appointment_request_widget.dart';

class StoryDialogScreen extends StatefulWidget {
  final String chatId;
  final String? recipientId;
  final String? targetName;
  final String? partnerName;
  final String? teamName;
  final String roleContext;
  final String? roleTitle;
  final String matchScore;
  final String? initialResonanceTopic;
  final List<String> sharedValues;
  final bool startWithVoice;
  final bool isProfileUnlocked;

  const StoryDialogScreen({
    super.key,
    required this.chatId,
    this.recipientId,
    this.targetName,
    this.partnerName,
    this.teamName,
    this.roleContext = '',
    this.roleTitle,
    this.matchScore = 'Dialog auf Augenhhe',
    this.initialResonanceTopic,
    this.sharedValues = const [],
    this.startWithVoice = false,
    this.isProfileUnlocked = true,
  });

  String get effectiveName =>
      targetName ?? partnerName ?? teamName ?? 'Partner';

  String get effectiveRole =>
      roleTitle ??
      (roleContext.isNotEmpty ? roleContext : 'Begegnung auf Augenhhe');

  @override
  State<StoryDialogScreen> createState() => _StoryDialogScreenState();
}

class _StoryDialogScreenState extends State<StoryDialogScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final MatchAnalyticsService _analytics = MatchAnalyticsService();
  final MatchIntelligenceService _resonanceService = MatchIntelligenceService();
  final SubtleConfettiController _confettiController =
      SubtleConfettiController();

  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;

  String? _currentlyPlayingAudioUrl;
  double _playbackProgress = 0.0;
  String? _activePromptAnchor;
  DateTime? _screenEnterTime;

  bool _autoTranslateIncoming = false;
  String _targetLanguageCode = 'EN';
  final Set<String> _expandedTranslationIds = <String>{};
  final Map<String, String> _translationCache = <String, String>{};

  static const LinearGradient _audioAuraGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFFF8A4C),
      Color(0xFFEC4899),
      Color(0xFF8B5CF6),
      Color(0xFF22D3EE),
    ],
  );

  static const LinearGradient _outgoingBubbleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF6366F1),
      Color(0xFF22D3EE),
    ],
  );

  static const List<String> _conversationStarters = [
    'Wie sieht euer Alltag im Team wirklich aus?',
    'Kurz per Stimme: Was treibt dich gerade an?',
    'Worauf legen wir im Miteinander den grten Wert?',
    'Lust auf ein lockeres Kennenlernen per Stimme?',
  ];

  @override
  void initState() {
    super.initState();
    _screenEnterTime = DateTime.now();
    _activePromptAnchor = widget.initialResonanceTopic;

    _analytics.track(
      eventType: 'dialog_viewed',
      targetId: widget.chatId,
      targetRole: 'dialog_partner',
      screen: 'story_dialog',
      details: {
        'partnerName': widget.effectiveName,
        'roleContext': widget.effectiveRole,
        'initialTopic': widget.initialResonanceTopic,
        'isUnlocked': widget.isProfileUnlocked,
      },
    );

    StorySymbiosisTelemetry.recordEcosystemEvent(
      eventName: 'story_dialog_opened',
      roleContext: 'dialog',
      targetId: widget.recipientId ?? widget.chatId,
      category: widget.effectiveRole,
    );

    if (widget.startWithVoice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _toggleVoiceRecording();
      });
    }
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _recordTimer?.cancel();
    _textController.dispose();
    _scrollController.dispose();
    AudioService.stopAudio();
    super.dispose();
  }

  bool _ensureAccountForDialog() {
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

  String _buildTranslatedPreview(String source, String targetLang) {
    final cacheKey = '$targetLang::$source';
    if (_translationCache.containsKey(cacheKey)) {
      return _translationCache[cacheKey]!;
    }
    final translated = targetLang == 'EN'
        ? '[EN] $source'
        : '[DE] ${source.replaceFirst(RegExp(r'^\[EN\]\s*'), '')}';
    _translationCache[cacheKey] = translated;
    return translated;
  }

  void _translateOutgoingDraft() {
    final current = _textController.text.trim();
    if (current.isEmpty) return;
    HapticFeedback.selectionClick();
    final converted = _buildTranslatedPreview(current, _targetLanguageCode);
    setState(() {
      _textController.text = converted;
      _textController.selection = TextSelection.fromPosition(
        TextPosition(offset: _textController.text.length),
      );
    });
    _triggerSubtleCompletion(
      'Entwurf fr $_targetLanguageCode vorbereitet.',
    );
  }

  void _triggerSubtleCompletion(String message) {
    if (!mounted) return;
    final palette = StoryJobPalette.resolve(context);
    _confettiController.celebrate(haptic: true);
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                size: 16,
                color: palette.cyanAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: palette.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2000),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: palette.cardBorder, width: 0.8),
          ),
        ),
      );
  }

  List<String> get _resolvedValues {
    if (widget.sharedValues.isNotEmpty) {
      return widget.sharedValues.take(3).toList();
    }
    if (widget.initialResonanceTopic != null &&
        widget.initialResonanceTopic!.trim().isNotEmpty) {
      return [widget.initialResonanceTopic!.trim()];
    }
    return const ['Augenhhe', 'Eigenverantwortung', 'Praxis'];
  }

  void _selectConversationStarter(String starter) {
    HapticFeedback.selectionClick();
    setState(() {
      _activePromptAnchor = starter;
      if (_textController.text.trim().isEmpty) {
        _textController.text = '$starter ';
        _textController.selection = TextSelection.fromPosition(
          TextPosition(offset: _textController.text.length),
        );
      }
    });
    _triggerSubtleCompletion('Gesprchsimpuls bernommen.');
  }

  Future<void> _sendTextMessage([String? presetText]) async {
    if (!_ensureAccountForDialog()) return;
    final text = presetText ?? _textController.text.trim();
    if (text.isEmpty) return;

    if (presetText == null) {
      _textController.clear();
    }
    HapticFeedback.lightImpact();

    final isAppointmentResponse =
        text.startsWith('Zusage:') || text.startsWith('Passt mir leider nicht');
    final latencySec = _screenEnterTime != null
        ? DateTime.now().difference(_screenEnterTime!).inSeconds
        : 0;

    _analytics.track(
      eventType: isAppointmentResponse
          ? 'appointment_action_logged'
          : 'dialog_message_sent',
      targetId: widget.chatId,
      targetRole: 'dialog_partner',
      screen: 'story_dialog',
      details: {
        'type': 'text',
        'characterLength': text.length,
        'latencySec': latencySec,
        'isAppointmentAction': isAppointmentResponse,
        'actionText': text,
        'anchorTopic': _activePromptAnchor,
      },
    );

    try {
      await AppServices.sendMessage(
        widget.chatId,
        text,
        type: 'text',
      );

      await StorySymbiosisTelemetry.recordEcosystemEvent(
        eventName: isAppointmentResponse
            ? 'dialog_appointment_response'
            : 'dialog_text_message_sent',
        roleContext: 'dialog',
        targetId: widget.recipientId ?? widget.chatId,
        category: widget.effectiveRole,
      );

      if (mounted && presetText == null) {
        setState(() => _activePromptAnchor = null);
      }
      _triggerSubtleCompletion(
        isAppointmentResponse
            ? 'Termin-Antwort gesendet.'
            : 'Nachricht gesendet.',
      );
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      final palette = StoryJobPalette.resolve(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Fehler beim Senden: $e'),
          backgroundColor: palette.cardSurfaceElevated,
        ),
      );
    }
  }

  Future<void> _toggleVoiceRecording() async {
    if (!_isRecording && !_ensureAccountForDialog()) return;
    HapticFeedback.mediumImpact();

    if (_isRecording) {
      _recordTimer?.cancel();
      final recordedSec = _recordSeconds;
      final anchorSnapshot = _activePromptAnchor;
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });

      try {
        final path = await AppServices.stopRecording();
        if (path != null) {
          final durationLabel =
              '${recordedSec ~/ 60}:${(recordedSec % 60).toString().padLeft(2, '0')}';
          final anchorSuffix =
              (anchorSnapshot != null && anchorSnapshot.trim().isNotEmpty)
                  ? '  ${anchorSnapshot.trim()}'
                  : '';

          _analytics.track(
            eventType: 'dialog_voice_exchanged',
            targetId: widget.chatId,
            targetRole: 'dialog_partner',
            screen: 'story_dialog',
            details: {
              'audioDurationSec': recordedSec,
              'anchorTopic': anchorSnapshot,
            },
          );

          await _resonanceService.recordVoiceInteraction(
            targetId: widget.chatId,
            listenedSeconds: recordedSec,
          );

          await AppServices.sendMessage(
            widget.chatId,
            'Sprachnachricht ($durationLabel Min.$anchorSuffix)',
            type: 'audio',
            audioUrl: path,
          );

          await StorySymbiosisTelemetry.recordEcosystemEvent(
            eventName: 'dialog_voice_message_sent',
            roleContext: 'dialog',
            targetId: widget.recipientId ?? widget.chatId,
            category: widget.effectiveRole,
          );

          if (mounted) {
            setState(() => _activePromptAnchor = null);
          }
          _triggerSubtleCompletion('Sprachnachricht geteilt.');
          _scrollToBottom();
        }
      } catch (e) {
        if (!mounted) return;
        final palette = StoryJobPalette.resolve(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Aufnahme abgeschlossen: $e'),
            backgroundColor: palette.cardSurfaceElevated,
          ),
        );
      }
    } else {
      try {
        await AppServices.startRecording();
        setState(() {
          _isRecording = true;
          _recordSeconds = 0;
        });

        _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) return;
          setState(() {
            _recordSeconds++;
          });
          if (_recordSeconds >= 60) {
            _toggleVoiceRecording();
          }
        });
      } catch (e) {
        if (!mounted) return;
        final palette = StoryJobPalette.resolve(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Mikrofonfehler: $e'),
            backgroundColor: palette.cardSurfaceElevated,
          ),
        );
      }
    }
  }

  Future<void> _playAudio(String? audioUrl, {double? seekRatio}) async {
    if (audioUrl == null || audioUrl.isEmpty) return;

    HapticFeedback.selectionClick();

    if (seekRatio != null) {
      setState(() {
        _currentlyPlayingAudioUrl = audioUrl;
        _playbackProgress = seekRatio.clamp(0.0, 1.0);
      });
      await AudioService.playAudio(audioUrl);
      return;
    }

    if (_currentlyPlayingAudioUrl == audioUrl) {
      await AudioService.stopAudio();
      setState(() {
        _currentlyPlayingAudioUrl = null;
        _playbackProgress = 0.0;
      });
    } else {
      await AudioService.playAudio(audioUrl);
      setState(() {
        _currentlyPlayingAudioUrl = audioUrl;
        _playbackProgress = _playbackProgress > 0.0 ? _playbackProgress : 0.25;
      });

      _analytics.track(
        eventType: 'dialog_voice_played',
        targetId: widget.chatId,
        targetRole: 'dialog_partner',
        screen: 'story_dialog',
        details: {'audioUrl': audioUrl},
      );
    }
  }

  Future<void> _sendQuickImpulseToPartner() async {
    if (!_ensureAccountForDialog()) return;
    final recipient = widget.recipientId?.trim() ?? '';
    if (recipient.isEmpty) return;

    HapticFeedback.lightImpact();
    await StorySymbiosisService.sendStoryImpulse(
      recipientId: recipient,
      targetName: widget.effectiveName,
      storyTitle: widget.effectiveRole,
      matchScore: 'Dialog-Impuls',
      type: 'dialog_spark',
    );

    if (!mounted) return;
    _triggerSubtleCompletion('Impuls an ${widget.effectiveName} gesendet.');
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 100,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final currentUserId =
            FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';

        return SubtleConfettiOverlay(
          controller: _confettiController,
          child: Scaffold(
            backgroundColor: palette.backgroundBase,
            body: Stack(
              children: [
                Positioned(
                  top: -90,
                  left: -70,
                  child: Container(
                    width: 250,
                    height: 250,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.primaryViolet.withValues(alpha: 0.14),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 70,
                  right: -80,
                  child: Container(
                    width: 230,
                    height: 230,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: palette.cyanAccent.withValues(alpha: 0.10),
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      _buildCustomHeader(context, palette),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                              stream:
                                  AppServices.getChatMessages(widget.chatId),
                              builder: (context, snapshot) {
                                final docs = snapshot.data?.docs ?? [];
                                final messages = docs
                                    .map((d) => MessageModel.fromFirestore(d))
                                    .toList();

                                return ListView(
                                  controller: _scrollController,
                                  physics: const BouncingScrollPhysics(),
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 10, 16, 14),
                                  children: [
                                    _buildSystemSparkCard(
                                        palette, messages.length),
                                    const SizedBox(height: 16),
                                    ...messages.map((message) {
                                      final isMe =
                                          message.isMine(currentUserId);
                                      return _buildMessageBubble(
                                          message, isMe, palette);
                                    }),
                                  ],
                                );
                              },
                            ),
                      ),
                      AppointmentRequestWidget(
                        chatId: widget.chatId,
                        currentUserId: currentUserId,
                        partnerName: widget.effectiveName,
                      ),
                      if (!_isRecording)
                        _buildConversationStarterStrip(palette),
                      _buildBottomInputBar(palette),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomHeader(BuildContext context, StoryJobPalette palette) {
    final values = _resolvedValues;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.cardSurfaceElevated.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: palette.cyanAccent.withValues(alpha: 0.32),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Semantics(
                label: 'Zurck',
                button: true,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: palette.textSecondary,
                    size: 18,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(width: 10),
              _buildPartnerAvatar(palette: palette, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.effectiveName,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isProfileUnlocked
                                ? palette.mintSuccess.withValues(alpha: 0.15)
                                : palette.cyanAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: widget.isProfileUnlocked
                                  ? palette.mintSuccess.withValues(alpha: 0.4)
                                  : palette.cyanAccent.withValues(alpha: 0.4),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            widget.isProfileUnlocked ? 'Freigegeben' : 'Gast',
                            style: TextStyle(
                              color: widget.isProfileUnlocked
                                  ? palette.mintSuccess
                                  : palette.cyanAccent,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.effectiveRole,
                      style: TextStyle(
                        color: palette.textSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () {
                  setState(() {
                    if (!_autoTranslateIncoming) {
                      _autoTranslateIncoming = true;
                      _targetLanguageCode = 'EN';
                    } else if (_targetLanguageCode == 'EN') {
                      _targetLanguageCode = 'DE';
                    } else {
                      _autoTranslateIncoming = false;
                      _targetLanguageCode = 'EN';
                    }
                  });
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: _autoTranslateIncoming
                        ? palette.cyanAccent.withValues(alpha: 0.16)
                        : palette.cardSurface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: _autoTranslateIncoming
                          ? palette.cyanAccent.withValues(alpha: 0.5)
                          : palette.cardBorder,
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    _autoTranslateIncoming
                        ? 'Auto $_targetLanguageCode'
                        : 'bersetzen',
                    style: TextStyle(
                      color: _autoTranslateIncoming
                          ? palette.cyanAccent
                          : palette.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Semantics(
                label: 'Impuls senden',
                button: true,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  icon: Icon(
                    Icons.bolt_rounded,
                    color: palette.cyanAccent,
                    size: 21,
                  ),
                  onPressed: _sendQuickImpulseToPartner,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          StreamBuilder<dynamic>(
            stream: _resonanceService.streamPairData(widget.chatId),
            builder: (context, snapshot) {
              final pair = snapshot.data;
              final stageLabel = pair?.stageLabel ?? 'Dialog auf Augenhhe';
              final badgeText = widget.matchScore.contains('%')
                  ? 'StoryJob Dialog'
                  : widget.matchScore;

              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: palette.cardSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.cardBorder, width: 0.8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      color: palette.cyanAccent,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      badgeText,
                      style: TextStyle(
                        color: palette.cyanAccent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 3,
                      height: 3,
                      decoration: BoxDecoration(
                        color: palette.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        stageLabel,
                        style: TextStyle(
                          color: palette.textSecondary,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (values.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: values.map((val) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: palette.primaryViolet.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: palette.primaryViolet.withValues(alpha: 0.35),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    val,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPartnerAvatar({
    required StoryJobPalette palette,
    double size = 34,
    bool showOnlineDot = true,
  }) {
    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFF8A4C),
                Color(0xFFEC4899),
                Color(0xFF8B5CF6),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 0.8,
            ),
          ),
          child: Center(
            child: widget.isProfileUnlocked
                ? Text(
                    widget.effectiveName.isNotEmpty
                        ? widget.effectiveName[0].toUpperCase()
                        : 'S',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: size * 0.40,
                    ),
                  )
                : Icon(
                    Icons.shield_rounded,
                    color: Colors.white,
                    size: size * 0.48,
                  ),
          ),
        ),
        if (showOnlineDot)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: size * 0.25,
              height: size * 0.25,
              decoration: BoxDecoration(
                color: palette.mintSuccess,
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.cardSurfaceElevated,
                  width: 0.8,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildSystemSparkCard(StoryJobPalette palette, int messageCount) {
    final topic = widget.initialResonanceTopic ?? 'Arbeitsweise & Miteinander';
    final progressRatio = ((messageCount + 1) / 8).clamp(0.15, 1.0);

    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(15),
      borderGradient: StoryJobTheme.dnaCardBorder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.graphic_eq_rounded,
                    color: palette.cyanAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'GESPRCHS-ANKER',
                    style: TextStyle(
                      color: palette.cyanAccent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ],
              ),
              Text(
                '$messageCount Beitrge',
                style: TextStyle(
                  color: palette.mutedText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$topic  kurz per Stimme oder Text austauschen, was im Alltag zhlt.',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progressRatio,
              minHeight: 4,
              backgroundColor: palette.borderSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(palette.cyanAccent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConversationStarterStrip(StoryJobPalette palette) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_activePromptAnchor != null &&
            _activePromptAnchor!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              children: [
                Icon(
                  Icons.mic_external_on_rounded,
                  size: 13,
                  color: palette.cyanAccent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Aktiver Impuls: ${_activePromptAnchor!}',
                    style: TextStyle(
                      color: palette.cyanAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _activePromptAnchor = null),
                  child: Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _conversationStarters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final starter = _conversationStarters[index];
              final isSelected = _activePromptAnchor == starter;
              return GestureDetector(
                onTap: () => _selectConversationStarter(starter),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.primaryViolet.withValues(alpha: 0.24)
                        : palette.cardSurfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: isSelected
                          ? palette.cyanAccent.withValues(alpha: 0.65)
                          : palette.cardBorder,
                      width: 0.8,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      starter,
                      style: TextStyle(
                        color: isSelected
                            ? palette.textPrimary
                            : palette.textSecondary,
                        fontSize: 11.5,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTranslationFooter(
    MessageModel message,
    bool isMe,
    StoryJobPalette palette,
  ) {
    final isExpanded =
        _autoTranslateIncoming || _expandedTranslationIds.contains(message.id);
    final translatedText =
        _buildTranslatedPreview(message.text, _targetLanguageCode);

    return Column(
      crossAxisAlignment:
          isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        if (isExpanded) ...[
          const SizedBox(height: 6),
          Text(
            translatedText,
            style: TextStyle(
              color: isMe
                  ? Colors.white.withValues(alpha: 0.94)
                  : palette.cyanAccent,
              fontSize: 12,
              height: 1.35,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'bersetzt  $_targetLanguageCode',
            style: TextStyle(
              color: isMe ? Colors.white70 : palette.textMuted,
              fontSize: 10,
            ),
          ),
        ],
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () {
            setState(() {
              if (_expandedTranslationIds.contains(message.id)) {
                _expandedTranslationIds.remove(message.id);
              } else {
                _expandedTranslationIds.add(message.id);
              }
            });
          },
          child: Text(
            isExpanded ? 'Original' : 'bersetzen',
            style: TextStyle(
              color: isMe ? Colors.white70 : palette.cyanAccent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageBubble(
    MessageModel message,
    bool isMe,
    StoryJobPalette palette,
  ) {
    final isAppointmentCard = message.text.startsWith('Terminvorschlag:') ||
        message.text.contains('Terminvorschlag:');

    if (isAppointmentCard) {
      final cleanBody = message.text
          .replaceFirst(RegExp(r'^.*?Terminvorschlag:\s*'), '')
          .trim();
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.82,
          ),
          decoration: BoxDecoration(
            color: palette.cardSurfaceElevated,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: palette.cyanAccent.withValues(alpha: 0.40),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    color: palette.cyanAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Kennenlern-Termin',
                    style: TextStyle(
                      color: palette.cyanAccent,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                cleanBody,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
              if (!isMe) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              palette.cyanAccent.withValues(alpha: 0.18),
                          foregroundColor: palette.cyanAccent,
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(
                              color: palette.cyanAccent.withValues(alpha: 0.45),
                              width: 0.8,
                            ),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () => _sendTextMessage(
                          'Zusage: Passt gut fr ein Kennenlernen.',
                        ),
                        child: const Text(
                          'Annehmen',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: palette.textSecondary,
                          side: BorderSide(
                            color: palette.cardBorder,
                            width: 0.8,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed: () => _sendTextMessage(
                          'Passt mir leider nicht ganz. Gibt es einen Alternativtermin?',
                        ),
                        child: const Text(
                          'Verschieben',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    }

    if (message.isAudio) {
      final isPlaying = _currentlyPlayingAudioUrl == message.audioUrl;
      final parts = message.text.split('');
      final durationMeta = parts.first
          .replaceAll('Sprachnachricht', '')
          .replaceAll('(', '')
          .replaceAll(')', '')
          .trim();
      final topicTag = parts.length > 1 ? parts.sublist(1).join('').trim() : '';

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment:
              isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (!isMe) ...[
              _buildPartnerAvatar(
                  palette: palette, size: 32, showOnlineDot: false),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.80,
                ),
                padding: const EdgeInsets.all(0.8),
                decoration: BoxDecoration(
                  gradient: _audioAuraGradient,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B5CF6).withValues(alpha: 0.22),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: palette.cardSurfaceElevated,
                    borderRadius: BorderRadius.circular(21.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (topicTag.isNotEmpty) ...[
                        Text(
                          topicTag,
                          style: TextStyle(
                            color: palette.cyanAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                      ],
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Semantics(
                            label: isPlaying
                                ? 'Sprachnachricht pausieren'
                                : 'Sprachnachricht abspielen',
                            button: true,
                            child: GestureDetector(
                              onTap: () => _playAudio(message.audioUrl),
                              child: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFF8A4C),
                                      Color(0xFFEC4899),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFEC4899)
                                          .withValues(alpha: 0.40),
                                      blurRadius: 10,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  isPlaying
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: StoryWaveformWidget(
                              isPlaying: isPlaying,
                              progress: isPlaying ? _playbackProgress : 0.0,
                              interactiveSeek: true,
                              onSeek: (ratio) => _playAudio(message.audioUrl,
                                  seekRatio: ratio),
                              barCount: 22,
                              maxHeight: 28,
                              activeColor: palette.cyanAccent,
                              inactiveColor:
                                  palette.primaryViolet.withValues(alpha: 0.65),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            durationMeta.isNotEmpty ? durationMeta : 'Voice',
                            style: TextStyle(
                              color: palette.textSecondary,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (isMe) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.76,
          ),
          decoration: BoxDecoration(
            gradient: _outgoingBubbleGradient,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(6),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withValues(alpha: 0.28),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                message.text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  height: 1.38,
                  fontWeight: FontWeight.w500,
                ),
              ),
              _buildTranslationFooter(message, true, palette),
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildPartnerAvatar(palette: palette, size: 32, showOnlineDot: false),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.72,
              ),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(6),
                  bottomRight: Radius.circular(20),
                ),
                border: Border.all(
                  color: palette.cardBorder,
                  width: 0.8,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 13.5,
                      height: 1.38,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  _buildTranslationFooter(message, false, palette),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomInputBar(StoryJobPalette palette) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: palette.backgroundBase.withValues(alpha: 0.96),
        border: Border(
          top: BorderSide(color: palette.cardBorder, width: 0.8),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: palette.cardSurfaceElevated,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _isRecording
                      ? palette.cyanAccent.withValues(alpha: 0.55)
                      : palette.cardBorder,
                  width: 0.8,
                ),
              ),
              child: _isRecording
                  ? Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StoryWaveformWidget(
                            isRecording: true,
                            barCount: 18,
                            maxHeight: 24,
                            gradient: _audioAuraGradient,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${_recordSeconds ~/ 60}:${(_recordSeconds % 60).toString().padLeft(2, '0')}',
                          style: TextStyle(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _textController,
                            style: TextStyle(
                              color: palette.textPrimary,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Antwort schreiben oder einsprechen...',
                              hintStyle: TextStyle(
                                color: palette.textMuted,
                                fontSize: 13,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                            onSubmitted: (_) => _sendTextMessage(),
                          ),
                        ),
                        Semantics(
                          label: 'Entwurf bersetzen',
                          button: true,
                          child: IconButton(
                            padding: const EdgeInsets.only(right: 6),
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              Icons.translate_rounded,
                              color: palette.textSecondary,
                              size: 18,
                            ),
                            onPressed: _translateOutgoingDraft,
                          ),
                        ),
                        Semantics(
                          label: 'Nachricht senden',
                          button: true,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              Icons.arrow_upward_rounded,
                              color: palette.cyanAccent,
                              size: 20,
                            ),
                            onPressed: () => _sendTextMessage(),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: _isRecording
                ? 'Sprachaufnahme stoppen'
                : 'Sprachaufnahme starten',
            button: true,
            child: GestureDetector(
              onTap: _toggleVoiceRecording,
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _isRecording
                      ? const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFFDC2626)],
                        )
                      : const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF22D3EE),
                            Color(0xFF8B5CF6),
                            Color(0xFFEC4899),
                          ],
                        ),
                  boxShadow: [
                    BoxShadow(
                      color: (_isRecording
                              ? const Color(0xFFEF4444)
                              : const Color(0xFF8B5CF6))
                          .withValues(alpha: 0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
