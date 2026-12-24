// What a gene does, for the Genes screen and the free mutation card (06 §8):
// EffectList, FitPreview and SocietyLine.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/labelled_button.dart';
import '../widgets/tap_ink.dart';
import 'gene_texts.dart';

/// The effects of a gene, each with its icon; what it costs to keep comes
/// last, quieter.
final class EffectList extends StatelessWidget {
  const EffectList({super.key, required this.gene, this.style = AppType.body});

  final GeneDef gene;
  final TextStyle style;

  static const _icon = 16.0;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final e in GeneTexts(context).effects(gene))
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                children: [
                  GameIconView(e.icon, color: e.upkeep ? AppColors.textSecondary : AppColors.textPrimary, size: _icon),
                  const SizedBox(width: AppSpace.s),
                  Expanded(
                    child: Text(e.text, style: style.copyWith(color: e.upkeep ? AppColors.textSecondary : AppColors.textPrimary)),
                  ),
                ],
              ),
            ),
        ],
      );
}

/// What a gene would do now to the player's populations: how many it helps,
/// leaves the same and hurts. With [regions], a tap opens their names.
final class FitPreview extends StatefulWidget {
  const FitPreview({super.key, required this.preview, this.regions = false});

  final GenePreview preview;
  final bool regions;

  @override
  State<FitPreview> createState() => _FitPreviewState();
}

final class _FitPreviewState extends State<FitPreview> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final p = widget.preview;
    final names = GeneTexts(context).names;
    final total = p.helped + p.unchanged + p.hurt;
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    final count = AppType.caption.copyWith(fontWeight: FontWeight.w600);
    String list(List<RegionId> ids) => names.formats.list([for (final r in ids) names.region(r)]);
    final opens = widget.regions && p.helpedRegions.length + p.hurtRegions.length > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabelledButton(
          label: l10n.a11yGenePreview(total, '${p.helped}', '${p.unchanged}', '${p.hurt}'),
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
                      Expanded(child: Text(l10n.genePreviewTitle(total), style: caption)),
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
                      Text('▲ ${l10n.genePreviewHelps('${p.helped}')}', style: count.copyWith(color: AppColors.accent)),
                      Text('● ${l10n.genePreviewSame('${p.unchanged}')}', style: count.copyWith(color: AppColors.textSecondary)),
                      Text('▼ ${l10n.genePreviewHurts('${p.hurt}')}', style: count.copyWith(color: AppColors.danger)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (opens && _open) ...[
          if (p.helpedRegions.isNotEmpty) Text(l10n.geneHelpsIn(list(p.helpedRegions)), style: caption),
          if (p.hurtRegions.isNotEmpty) Text(l10n.geneHurtsIn(list(p.hurtRegions)), style: caption),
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
