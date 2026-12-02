// lib/core/matching/explainable_resonance_card.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:storyjob/core/matching/matching_blackbox.dart';
import 'package:storyjob/core/theme/storyjob_theme.dart';
import 'package:storyjob/core/theme/storyjob_theme_controller.dart';

/// Erlebbare StoryJob™ Match-Karte für Verbindungen zwischen DNA und Teams.
/// Zeigt visuell und sachlich, was verbindet, was sich ergänzt und was
/// im Gespräch geklärt werden kann – ohne Prozent-Urteil.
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
        return 'Keine konkreten Ergänzungen hinterlegt – im Dialog lassen sich unterschiedliche Stärken entdecken.';
      case 2:
        return 'Keine offenen Rückfragen zu unterschiedlichen Vorstellungen.';
      case 0:
      default:
        return 'Noch wenige gemeinsame Ankerpunkte erfasst – ein offener Einstieg bringt oft die wichtigsten Gemeinsamkeiten hervor.';
    }
  }

  String _dataBasisShort(double confidence) {
    if (confidence >= 0.75) return 'Datenbasis: Vollständig';
    if (confidence >= 0.45) return 'Datenbasis: Teilweise';
    return 'Datenbasis: Offen';
  }

  Color _primaryAccent(StoryJobPalette palette) =>
      palette.isLightAiry ? const Color(0xFF0E7490) : StoryJobTheme.cyanAccent;

  Color _cardSurface(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFFFAF9F6)
      : StoryJobTheme.backgroundElevated;

  Color _warmSurface(StoryJobPalette palette) =>
      palette.isLightAiry ? const Color(0xFFF3F1EC) : StoryJobTheme.cardSurface;

  Color _hairline(StoryJobPalette palette) =>
      palette.isLightAiry ? const Color(0xFFE3E0D8) : StoryJobTheme.cardBorder;

  Color _inkPrimary(StoryJobPalette palette) =>
      palette.isLightAiry ? const Color(0xFF14161A) : StoryJobTheme.textPrimary;

  Color _inkSecondary(StoryJobPalette palette) => palette.isLightAiry
      ? const Color(0xFF4B505A)
      : StoryJobTheme.textSecondary;

  Color _inkMuted(StoryJobPalette palette) =>
      palette.isLightAiry ? const Color(0xFF6E7480) : StoryJobTheme.textMuted;

  Future<void> _handleStarterAction(
    Color surfaceColor,
    Color inkPrimary,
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

  Widget _buildSpectrumChart({
    required ExplainableMatchSnapshot snap,
    required Color accent,
    required Color warmBg,
    required Color line,
    required Color ink,
    required Color inkMuted,
  }) {
    final cCount = snap.commonalities.length;
    final compCount = snap.complementarities.length;
    final clarCount = snap.clarifications.length;
    final total = (cCount + compCount + clarCount).clamp(1, 99);

    final cRatio = cCount / total;
    final compRatio = compCount / total;
    final clarRatio = clarCount / total;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warmBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: line, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'RESONANZ-SPEKTRUM',
                style: TextStyle(
                  color: inkMuted,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                _dataBasisShort(snap.combinedSignalConfidence),
                style: TextStyle(
                  color: accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Segmentierter 3-Farben-Balken
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  if (cCount > 0)
                    Expanded(
                      flex: (cRatio * 100).round().clamp(1, 100),
                      child: Container(color: accent),
                    ),
                  if (compCount > 0) ...[
                    if (cCount > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: (compRatio * 100).round().clamp(1, 100),
                      child: Container(color: StoryJobTheme.primaryViolet),
                    ),
                  ],
                  if (clarCount > 0) ...[
                    if (cCount > 0 || compCount > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: (clarRatio * 100).round().clamp(1, 100),
                      child: Container(color: StoryJobTheme.amberEnergy),
                    ),
                  ],
                  if (cCount == 0 && compCount == 0 && clarCount == 0)
                    Expanded(
                      child: Container(color: line),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // 3 kompakte Kennzahlen-Spalten
          Row(
            children: [
              _buildMetricColumn(
                label: 'Verbindet',
                value: '$cCount',
                dotColor: accent,
                ink: ink,
                inkMuted: inkMuted,
              ),
              _buildMetricColumn(
                label: 'Ergänzung',
                value: '$compCount',
                dotColor: StoryJobTheme.primaryViolet,
                ink: ink,
                inkMuted: inkMuted,
              ),
              _buildMetricColumn(
                label: 'Besprechen',
                value: '$clarCount',
                dotColor: StoryJobTheme.amberEnergy,
                ink: ink,
                inkMuted: inkMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricColumn({
    required String label,
    required String value,
    required Color dotColor,
    required Color ink,
    required Color inkMuted,
  }) {
    return Expanded(
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dotColor,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: TextStyle(
              color: ink,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: inkMuted,
                fontSize: 11,
              ),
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
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: line, width: 0.9),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      widget.partyDisplayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ),
                  if (widget.onOpenFullDetails != null)
                    IconButton(
                      onPressed: widget.onOpenFullDetails,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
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
              _buildSpectrumChart(
                snap: snap,
                accent: accent,
                warmBg: warmBg,
                line: line,
                ink: ink,
                inkMuted: inkMuted,
              ),
              const SizedBox(height: 12),
              Text(
                snap.explainableSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: inkSub,
                  fontSize: 13,
                  height: 1.42,
                ),
              ),
              const SizedBox(height: 16),
              // Klare Linien-Tabs statt voller Pill-Buttons
              Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: line, width: 0.8),
                  ),
                ),
                child: Row(
                  children: [
                    _buildLineTab(
                      index: 0,
                      label: 'Verbindet',
                      count: snap.commonalities.length,
                      accent: accent,
                      ink: ink,
                      inkSub: inkSub,
                    ),
                    _buildLineTab(
                      index: 1,
                      label: 'Ergänzung',
                      count: snap.complementarities.length,
                      accent: accent,
                      ink: ink,
                      inkSub: inkSub,
                    ),
                    _buildLineTab(
                      index: 2,
                      label: 'Besprechen',
                      count: snap.clarifications.length,
                      accent: accent,
                      ink: ink,
                      inkSub: inkSub,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_activeFindings.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _emptySectionText,
                    style: TextStyle(
                      color: inkSub,
                      fontSize: 12.5,
                      height: 1.42,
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
                        'Offene Felder werden nicht abgewertet.',
                        style: TextStyle(
                          color: inkMuted,
                          fontSize: 11.5,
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
                      'Gesprächsimpuls',
                      style: TextStyle(
                        color: accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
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
                        onPressed: () => _handleStarterAction(warmBg, ink),
                        icon: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 17,
                        ),
                        label: const Text(
                          'Gespräch beginnen',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: palette.isLightAiry
                              ? Colors.white
                              : const Color(0xFF0A0B10),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 12),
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

  Widget _buildLineTab({
    required int index,
    required String label,
    required int count,
    required Color accent,
    required Color ink,
    required Color inkSub,
  }) {
    final bool selected = _selectedSection == index;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedSection = index);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? accent : Colors.transparent,
                width: 2.0,
              ),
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
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '($count)',
                style: TextStyle(
                  color: selected ? accent : inkSub,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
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
                    'Frage: „${finding.conversationPrompt}“',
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
