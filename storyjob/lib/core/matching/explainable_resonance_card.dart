// lib/core/matching/explainable_resonance_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';

/// Erlebbare StoryJob™ Match-Karte für Verbindungen zwischen DNA und Teams.
/// Zeigt, was verbindet, was sich ergänzen könnte, was besprochen werden sollte
/// und worauf die Einschätzung beruht – ohne Prozent-Score oder Urteil.
class ExplainableResonanceCard extends StatefulWidget {
  final ExplainableMatchSnapshot snapshot;
  final String partyDisplayName;
  final ValueChanged<String>? onUseMessageStarter;
  final VoidCallback? onOpenFullDetails;

  const ExplainableResonanceCard({
    super.key,
    required this.snapshot,
    required this.partyDisplayName,
    this.onUseMessageStarter,
    this.onOpenFullDetails,
  });

  @override
  State<ExplainableResonanceCard> createState() =>
      _ExplainableResonanceCardState();
}

class _ExplainableResonanceCardState extends State<ExplainableResonanceCard> {
  int _selectedSection = 0;

  List<MatchDialogueFinding> get _activeFindings {
    switch (_selectedSection) {
      case 1:
        return widget.snapshot.complementarities;
      case 2:
        return widget.snapshot.clarifications;
      case 0:
      default:
        return widget.snapshot.commonalities;
    }
  }

  String get _emptySectionText {
    switch (_selectedSection) {
      case 1:
        return 'Noch keine konkreten Ergänzungen hinterlegt – im Gespräch lassen sich unterschiedliche Stärken und Perspektiven entdecken.';
      case 2:
        return 'Aktuell keine offenen Fragen zu unterschiedlichen Vorstellungen – ein guter Ausgangspunkt für ein lockeres Gespräch.';
      case 0:
      default:
        return 'Noch wenige gemeinsame Punkte erfasst – ein offener Einstieg bringt oft die wichtigsten Gemeinsamkeiten hervor.';
    }
  }

  String _dataBasisDescription(double confidence) {
    if (confidence >= 0.75) {
      return 'Datenbasis: Auf Basis der vorhandenen Angaben zu Werten & Arbeitsweise';
    }
    if (confidence >= 0.45) {
      return 'Datenbasis: Teilweise Angaben vorhanden – einige Punkte sind noch offen';
    }
    return 'Datenbasis: Noch wenige Angaben vorhanden – vieles ist noch unbekannt';
  }

  Color _primaryAccent(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFF0E7490)
      : StoryJobTheme.cyanAccent;

  Color _cardSurface(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFFFAF9F6)
      : StoryJobTheme.backgroundElevated;

  Color _warmSurface(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFFF3F1EC)
      : StoryJobTheme.cardSurface;

  Color _hairline(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFFE3E0D8)
      : StoryJobTheme.cardBorder;

  Color _inkPrimary(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFF14161A)
      : StoryJobTheme.textPrimary;

  Color _inkSecondary(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFF4B505A)
      : StoryJobTheme.textSecondary;

  Color _inkMuted(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFF6E7480)
      : StoryJobTheme.textMuted;

  Future<void> _handleStarterAction(
    Color surfaceColor,
    Color inkPrimary,
    Color accent,
  ) async {
    HapticFeedback.selectionClick();
    final starter = widget.snapshot.suggestedMessageStarter;
    await Clipboard.setData(ClipboardData(text: starter));

    if (!mounted) return;
    if (widget.onUseMessageStarter != null) {
      widget.onUseMessageStarter!(starter);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: surfaceColor,
        behavior: SnackBarBehavior.floating,
        content: Text(
          'Gesprächsimpuls kopiert – bereit für euer Gespräch.',
          style: TextStyle(color: inkPrimary),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: StoryJobThemeController.instance,
      builder: (context, _) {
        final palette = StoryJobPalette.resolve(context);
        final accent = _primaryAccent(palette);
        final cardBg = _cardSurface(palette);
        final warmBg = _warmSurface(palette);
        final line = _hairline(palette);
        final ink = _inkPrimary(palette);
        final inkSub = _inkSecondary(palette);
        final inkMuted = _inkMuted(palette);

        final snap = widget.snapshot;
        final hasMissingContext =
            snap.talentInterpretation.missingContextNotes.isNotEmpty ||
                snap.teamInterpretation.missingContextNotes.isNotEmpty;

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: line, width: 0.9),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(top: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'StoryJob™ Match · ${widget.partyDisplayName}',
                          style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _dataBasisDescription(snap.combinedSignalConfidence),
                          style: TextStyle(
                            color: inkSub,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.onOpenFullDetails != null)
                    IconButton(
                      onPressed: widget.onOpenFullDetails,
                      icon: Icon(
                        Icons.tune_rounded,
                        color: inkSub,
                        size: 20,
                      ),
                      tooltip: 'Details ansehen',
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: warmBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: line, width: 0.8),
                ),
                child: Text(
                  snap.explainableSummary,
                  style: TextStyle(
                    color: ink,
                    fontSize: 13,
                    height: 1.48,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  _buildTabChip(
                    index: 0,
                    label: 'Verbindet',
                    count: snap.commonalities.length,
                    accent: accent,
                    warmBg: warmBg,
                    line: line,
                    ink: ink,
                    inkSub: inkSub,
                    inkMuted: inkMuted,
                  ),
                  const SizedBox(width: 8),
                  _buildTabChip(
                    index: 1,
                    label: 'Ergänzung',
                    count: snap.complementarities.length,
                    accent: accent,
                    warmBg: warmBg,
                    line: line,
                    ink: ink,
                    inkSub: inkSub,
                    inkMuted: inkMuted,
                  ),
                  const SizedBox(width: 8),
                  _buildTabChip(
                    index: 2,
                    label: 'Besprechen',
                    count: snap.clarifications.length,
                    accent: accent,
                    warmBg: warmBg,
                    line: line,
                    ink: ink,
                    inkSub: inkSub,
                    inkMuted: inkMuted,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_activeFindings.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    _emptySectionText,
                    style: TextStyle(
                      color: inkSub,
                      fontSize: 12.5,
                      height: 1.45,
                    ),
                  ),
                )
              else
                ..._activeFindings.map(
                  (finding) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _FindingTile(
                      finding: finding,
                      accent: accent,
                      warmBg: warmBg,
                      line: line,
                      ink: ink,
                      inkSub: inkSub,
                      onTapPrompt: (prompt) async {
                        HapticFeedback.selectionClick();
                        if (widget.onUseMessageStarter != null) {
                          widget.onUseMessageStarter!(prompt);
                        } else {
                          await Clipboard.setData(ClipboardData(text: prompt));
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: warmBg,
                              behavior: SnackBarBehavior.floating,
                              content: Text(
                                'Gesprächsfrage übernommen: „$prompt“',
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
                ),
              if (hasMissingContext) ...[
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: inkMuted,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Noch nicht angegebene Punkte sind als offen markiert und führen nicht zu einer Abwertung.',
                        style: TextStyle(
                          color: inkMuted,
                          fontSize: 11.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: warmBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vorgeschlagener Gesprächseinstieg',
                      style: TextStyle(
                        color: accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '„${snap.suggestedMessageStarter}“',
                      style: TextStyle(
                        color: ink,
                        fontSize: 12.5,
                        fontStyle: FontStyle.italic,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () =>
                            _handleStarterAction(warmBg, ink, accent),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 17,
                        ),
                        label: const Text(
                          'Gespräch beginnen',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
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

  Widget _buildTabChip({
    required int index,
    required String label,
    required int count,
    required Color accent,
    required Color warmBg,
    required Color line,
    required Color ink,
    required Color inkSub,
    required Color inkMuted,
  }) {
    final bool selected = _selectedSection == index;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedSection = index);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.12) : warmBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? accent.withValues(alpha: 0.45) : line,
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? ink : inkSub,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected ? accent.withValues(alpha: 0.18) : line,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? accent : inkMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FindingTile extends StatelessWidget {
  final MatchDialogueFinding finding;
  final Color accent;
  final Color warmBg;
  final Color line;
  final Color ink;
  final Color inkSub;
  final ValueChanged<String> onTapPrompt;

  const _FindingTile({
    required this.finding,
    required this.accent,
    required this.warmBg,
    required this.line,
    required this.ink,
    required this.inkSub,
    required this.onTapPrompt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: warmBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: line, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            finding.title,
            style: TextStyle(
              color: ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            finding.explanation,
            style: TextStyle(
              color: inkSub,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          InkWell(
            borderRadius: BorderRadius.circular(6),
            onTap: () => onTapPrompt(finding.conversationPrompt),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 15,
                  color: accent,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Gesprächsfrage: „${finding.conversationPrompt}“',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}