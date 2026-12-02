// lib/core/matching/encounter_wow_stage.dart
import 'package:flutter/material.dart';

import 'package:storyjob/core/matching/dna_canon_integration.dart';
import 'package:storyjob/core/matching/dna_signal_model.dart';
import 'package:storyjob/core/matching/explainable_resonance_card.dart';
import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/widgets/subtle_confetti_burst.dart';

/// Verbindet Begegnung (Talent <-> Team), Resonanz-Karte, subtile Konfetti-Momente
/// und Erledigungs-Feedback für die UI-Screens.
class EncounterWowStage extends StatefulWidget {
  final PartyDnaDeclaration talent;
  final PartyDnaDeclaration team;
  final String partyDisplayName;
  final ValueChanged<String>? onUseMessageStarter;
  final VoidCallback? onOpenFullDetails;
  final Widget? child;
  final bool celebrateOnFirstBuild;

  const EncounterWowStage({
    super.key,
    required this.talent,
    required this.team,
    required this.partyDisplayName,
    this.onUseMessageStarter,
    this.onOpenFullDetails,
    this.child,
    this.celebrateOnFirstBuild = true,
  });

  @override
  State<EncounterWowStage> createState() => EncounterWowStageState();
}

class EncounterWowStageState extends State<EncounterWowStage> {
  final SubtleConfettiController _confettiController =
      SubtleConfettiController();
  late ExplainableMatchSnapshot _snapshot;
  bool _hasTriggeredInitialEncounter = false;

  ExplainableMatchSnapshot get snapshot => _snapshot;

  @override
  void initState() {
    super.initState();
    _recomputeSnapshot(
        triggerEncounterIfEligible: widget.celebrateOnFirstBuild);
  }

  @override
  void didUpdateWidget(covariant EncounterWowStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.talent != widget.talent || oldWidget.team != widget.team) {
      _recomputeSnapshot(triggerEncounterIfEligible: false);
    }
  }

  void _recomputeSnapshot({required bool triggerEncounterIfEligible}) {
    _snapshot = DnaCanonIntegration.evaluateWithCanon(
      talent: widget.talent,
      team: widget.team,
    );

    if (triggerEncounterIfEligible &&
        !_hasTriggeredInitialEncounter &&
        _snapshot.encounterMoment.triggerSubtleConfetti) {
      _hasTriggeredInitialEncounter = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _confettiController.celebrate(haptic: true);
        _showSubtleToast(_snapshot.encounterMoment.feedbackToast);
      });
    }
  }

  /// Löst bei einer Erledigung (Gesprächsimpuls übernommen, Nachricht gesendet,
  /// Story abgeschlossen) ein subtiles Erfolgserlebnis + klare Rückmeldung aus.
  void celebrateCompletion({
    String message =
        'Erledigt – der nächste Schritt für euren Austausch ist gesetzt.',
  }) {
    if (!mounted) return;
    _confettiController.celebrate(haptic: true);
    _showSubtleToast(message);
  }

  void _showSubtleToast(String message) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: StoryJobTheme.cardSurfaceElevated,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 2200),
          content: Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                size: 16,
                color: StoryJobTheme.cyanAccent,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    color: StoryJobTheme.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SubtleConfettiOverlay(
      controller: _confettiController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExplainableResonanceCard(
            snapshot: _snapshot,
            partyDisplayName: widget.partyDisplayName,
            onUseMessageStarter: (starter) {
              celebrateCompletion(
                message: 'Gesprächsimpuls übernommen – bereit für den Dialog.',
              );
              widget.onUseMessageStarter?.call(starter);
            },
            onOpenFullDetails: widget.onOpenFullDetails,
          ),
          if (widget.child != null) ...[
            const SizedBox(height: 14),
            widget.child!,
          ],
        ],
      ),
    );
  }
}
