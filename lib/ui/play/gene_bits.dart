// What a gene does, for the Genes screen and the free mutation card (06 §8):
// EffectList, FitPreview and SocietyLine.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/direction_mark.dart';
import '../widgets/game_frame.dart';
import '../widgets/labelled_button.dart';
import '../widgets/tap_ink.dart';
import 'gene_texts.dart';

/// The effects of a gene, each with its icon and whether it is good or bad;
/// what it costs to keep comes last, quieter.
final class EffectList extends StatelessWidget {
  const EffectList({super.key, required this.gene, required this.society, this.style = AppType.body, this.main});

  final GeneDef gene;

  /// What the [SocietyLine] beside it says.
  final SocietyEffect society;
  final TextStyle style;

  /// Only its first effect, or only the others; null for all.
  final bool? main;

  static const _icon = 16.0;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, e) in GeneTexts(context).effects(gene, society: society).indexed)
            if (main == null || main == (i == 0))
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  children: [
                    GameIconView(e.icon, color: e.upkeep ? AppColors.textSecondary : AppColors.textPrimary, size: _icon),
                    const SizedBox(width: AppSpace.s),
                    Expanded(
                      child: Text.rich(
                        TextSpan(children: [
                          if (e.good case final good?) directionMark(good: good),
                          TextSpan(text: e.text),
                        ]),
                        style: e.upkeep ? AppType.label.copyWith(color: AppColors.textSecondary) : style.copyWith(color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      );
}

/// What a gene would do to the player's populations: how many it helps,
/// leaves the same and hurts, now and under the event that is coming. With
/// [regions], a tap opens their names.
final class FitPreview extends StatelessWidget {
  const FitPreview({super.key, required this.preview, this.regions = false});

  final GenePreview preview;
  final bool regions;

  @override
  Widget build(BuildContext context) {
    final now = _FitCounts(preview: preview, regions: regions);
    final during = preview.during;
    // Only the lands it opens would change: there is nothing to count again.
    if (during == null || _counts(during.preview) == _counts(preview)) return now;
    // Where there's no room for both, today's opens under the one to come.
    final folds = !regions && !GameFrame.of(context).tall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!folds) ...[now, const SizedBox(height: AppSpace.xs)],
        _FitCounts(preview: during.preview, event: during.event, regions: regions, folded: folds ? now : null),
      ],
    );
  }
}

(int, int, int) _counts(GenePreview p) => (p.helped, p.unchanged, p.hurt);

/// The three counts, now or during [event]. A tap opens the names of the
/// regions, or [folded].
final class _FitCounts extends StatefulWidget {
  const _FitCounts({required this.preview, this.event, required this.regions, this.folded});

  final GenePreview preview;
  final EventId? event;
  final bool regions;
  final Widget? folded;

  @override
  State<_FitCounts> createState() => _FitCountsState();
}

final class _FitCountsState extends State<_FitCounts> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.preview;
    final texts = GeneTexts(context);
    final total = p.helped + p.unchanged + p.hurt;
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    // What is true stands out from the zeros.
    TextStyle count(int n, Color color) =>
        AppType.caption.copyWith(fontWeight: FontWeight.w600, color: n == 0 ? AppColors.textSecondary : color);
    final folded = widget.folded;
    final opens = folded != null || widget.regions && p.helpedRegions.length + p.hurtRegions.length > 0;
    final event = widget.event == null ? null : texts.names.eventInSentence(widget.event!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabelledButton(
          label: event == null
              ? l10n.a11yGenePreview(total, '${p.helped}', '${p.unchanged}', '${p.hurt}')
              : l10n.a11yGenePreviewDuring(event, '${p.helped}', '${p.unchanged}', '${p.hurt}'),
          expanded: opens ? _open : null,
          onTap: opens ? () => setState(() => _open = !_open) : null,
          builder: (onTap) => TapInk(
            borderRadius: BorderRadius.circular(AppRadius.chip),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: opens ? AppSize.touchTarget : 0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(event == null ? l10n.genePreviewTitle(total) : l10n.genePreviewDuring(event), style: caption)),
                      if (opens)
                        RotatedBox(
                          quarterTurns: _open ? 1 : 0,
                          child: const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 14),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: AppSpace.s,
                    children: [
                      Text('▲ ${l10n.genePreviewHelps('${p.helped}')}', style: count(p.helped, AppColors.accent)),
                      Text('● ${l10n.genePreviewSame('${p.unchanged}')}', style: count(p.unchanged, AppColors.textSecondary)),
                      Text('▼ ${l10n.genePreviewHurts('${p.hurt}')}', style: count(p.hurt, AppColors.danger)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_open && folded != null) folded,
        if (opens && _open && widget.regions) ...[
          if (p.helpedRegions.isNotEmpty) Text(l10n.geneHelpsIn(texts.regions(p.helpedRegions)), style: caption),
          if (p.hurtRegions.isNotEmpty) Text(l10n.geneHurtsIn(texts.regions(p.hurtRegions)), style: caption),
        ],
      ],
    );
  }
}

/// What a gene would do for the society (CR-09), or with [dropped] what losing
/// it would: up to two facts beside the society's icon. Nothing to say, no
/// line.
final class SocietyLine extends StatelessWidget {
  const SocietyLine({super.key, required this.effect, this.dropped = false});

  final SocietyEffect effect;
  final bool dropped;

  static const _icon = 14.0;

  @override
  Widget build(BuildContext context) {
    final facts = GeneTexts(context).societyFacts(effect, dropped: dropped);
    if (facts.isEmpty) return const SizedBox.shrink();
    final style = AppType.caption.copyWith(fontWeight: FontWeight.w600);
    return Semantics(
      container: true,
      label: facts.map((f) => f.text).join(', '),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AppSpace.xs),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: GameIconView(
                GameIcon.society,
                color: facts.first.up ? AppColors.accent : AppColors.danger,
                size: _icon,
              ),
            ),
            const SizedBox(width: AppSpace.s),
            Expanded(
              child: Wrap(
                spacing: AppSpace.s,
                children: [
                  for (final f in facts)
                    Text('${f.up ? '▲' : '▼'} ${f.text}', style: style.copyWith(color: f.up ? AppColors.accent : AppColors.danger)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
