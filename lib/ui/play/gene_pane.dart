// The pane beside a gene tree (08 §6.6): the gene to decide on, with its
// action always in reach; the player's species while none is selected; or
// what the marks of the tree mean.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/decline_advice.dart';
import '../../app/gene_advice.dart';
import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/advice_mark.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_card.dart';
import '../widgets/first_line_icon.dart';
import '../widgets/gene_layout.dart';
import '../widgets/reading_pane.dart';
import 'gene_bits.dart';
import 'gene_mark.dart';
import 'gene_texts.dart';
import 'help_row.dart';
import 'species_panel.dart';

/// One gene: what it does, when it pays, and the one thing to do with it now.
final class GenePane extends StatelessWidget {
  const GenePane({super.key, required this.id, required this.snapshot, required this.pick, required this.onClose});

  final GeneId id;
  final Snapshot snapshot;

  /// If it is one of the good picks.
  final GenePick? pick;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final texts = GeneTexts(context);
    final names = texts.names;
    final gene = texts.content.geneById[id]!;
    final v = snapshot.genes.firstWhere((g) => g.id == id);
    if (v.display == GeneDisplay.unknown) {
      return ReadingPane(
        title: l10n.geneUnknown,
        titleStyle: AppType.headline,
        takeFocus: true,
        onClose: onClose,
        children: [Text(texts.unknownHelp(gene, snapshot), style: AppType.body)],
      );
    }
    final parents = [for (final r in gene.requires) names.gene(r)];
    // Very large text would leave no room to read above the action: only the
    // control stays pinned.
    final large = MediaQuery.textScalerOf(context).scale(1) > AppSize.maxTextScaleHud;
    final found = v.display == GeneDisplay.revealed;
    final needed = found && v.society.requirement != null;
    final inTime = readyForEvent(v, snapshot);
    final (control, notes) = _action(context, texts, gene, v, large: large);
    return ReadingPane(
      title: context.tr(gene.name),
      titleStyle: AppType.headline,
      takeFocus: true,
      onClose: onClose,
      status: pick == null ? null : _GoodNews(mark: const AdviceMark(size: 13), text: texts.pick(pick!)),
      pinned: control == null && (large || notes.isEmpty)
          ? null
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?control,
                if (!large)
                  for (final n in notes) Padding(padding: const EdgeInsets.only(top: AppSpace.xs), child: n),
              ],
            ),
      children: [
        if (large && notes.isNotEmpty) ...[...notes, const SizedBox(height: AppSpace.s)],
        // Why it is worth it goes first, and what can't be undone: under the
        // fold, neither would count for the choice.
        if (v.preview case final p? when p.opens.isNotEmpty)
          _GoodNews(
            mark: const GameIconView(GameIcon.world, color: AppColors.accent, size: 14),
            text: l10n.geneOpensIn(texts.regions(p.opens)),
          ),
        if (needed) SocietyLine(effect: v.society),
        if (gene.combination && parents.length >= 2)
          Text(
            v.display == GeneDisplay.owned
                ? l10n.genePermanentOwned(parents[0], parents[1])
                : l10n.genePermanent(parents[0], parents[1]),
            style: AppType.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
          ),
        const SizedBox(height: AppSpace.s),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
          decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
          child: EffectList(gene: gene, society: v.society),
        ),
        if (v.preview case final p? when p.helped + p.unchanged + p.hurt > 0) ...[
          const SizedBox(height: AppSpace.xs),
          FitPreview(preview: p, regions: true),
        ],
        if (found && !needed) SocietyLine(effect: v.society),
        if (inTime case (:final event, :final before))
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.xs),
            child: Text(
              before ? l10n.geneEventBefore(names.eventInSentence(event)) : l10n.geneEventAfter(names.eventInSentence(event)),
              style: AppType.body.copyWith(color: before ? AppColors.accent : AppColors.warning),
            ),
          ),
        PaneHeading(l10n.geneGoodWhen),
        Text(context.tr(gene.goodWhen), style: AppType.body),
        PaneHeading(l10n.geneBadWhen),
        Text(context.tr(gene.badWhen), style: AppType.body),
        const SizedBox(height: AppSpace.s),
        Text(
          context.tr(gene.flavor),
          style: AppType.caption.copyWith(color: AppColors.textSecondary, fontStyle: FontStyle.italic),
        ),
      ],
    );
  }

  /// What can be done with the gene now, and what there is to say about it.
  (Widget?, List<Widget>) _action(BuildContext context, GeneTexts texts, GeneDef gene, GeneView v, {required bool large}) {
    final l10n = context.l10n;
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    switch (v.display) {
      case GeneDisplay.revealed:
        final reason = texts.blocked(gene, v, snapshot);
        final ready = reason != null || v.devTicks == null ? null : texts.readyInTime(v.devTicks!, snapshot);
        return (
          PrimaryButton(
            label: reason ?? l10n.geneDevelop(texts.names.formats.whole(v.cost ?? 0)),
            detail: large ? null : ready,
            sound: null,
            onPressed: reason == null ? () => context.readServices.controller.submit(BuyGene(id)) : null,
          ),
          [
            if (large && ready != null) Text(ready.text, semanticsLabel: ready.spoken, style: caption),
            if (v.blockedBy == RejectionReason.notEnoughEp) Text(l10n.genesPriceNote, style: caption),
          ],
        );
      case GeneDisplay.developing || GeneDisplay.dropping:
        final dropping = v.display == GeneDisplay.dropping;
        final left = v.ticksLeft ?? 0;
        final ready = texts.readyInTime(left, snapshot);
        return (
          ExcludeSemantics(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.bar),
              child: LinearProgressIndicator(
                value: dropping ? 1 - v.progress : v.progress,
                minHeight: 6,
                color: dropping ? AppColors.warning : AppColors.accent,
                backgroundColor: AppColors.barTrack,
              ),
            ),
          ),
          [
            Text(
              dropping ? l10n.geneDropsIn(texts.epochs(left, snapshot)) : ready.text,
              semanticsLabel: dropping ? null : ready.spoken,
              style: AppType.label.copyWith(color: AppColors.textPrimary),
            ),
            if (!dropping && !snapshot.species.first.developing.any((d) => d.target == id.value && d.source == ProgressSource.bought))
              Text(l10n.geneTakesNoSlot, style: caption),
            Text(l10n.genesTimeStopped, style: caption),
          ],
        );
      case GeneDisplay.owned when v.canDrop:
        return (SecondaryButton(label: l10n.geneDrop, onPressed: () => _drop(context, texts, gene, v)), const []);
      case GeneDisplay.owned when v.requiredBy != null:
        return (
          null,
          [
            Text(
              l10n.geneRequiredBy(texts.names.gene(v.requiredBy!)),
              style: AppType.body.copyWith(color: AppColors.textSecondary),
            ),
          ],
        );
      default:
        return (null, const []);
    }
  }

  Future<void> _drop(BuildContext context, GeneTexts texts, GeneDef gene, GeneView v) async {
    final l10n = context.l10n;
    final yes = await showConfirmCard(
      context,
      title: l10n.dialogDropTitle(context.tr(gene.name)),
      body: l10n.dialogDropBody(texts.epochs(v.dropTicks ?? 0, snapshot)),
      detail: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (dropCost(gene, snapshot, texts.content) case final cost?)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s),
              child: Text(texts.dropCost(cost), style: AppType.bodyStrong.copyWith(color: AppColors.warning)),
            ),
          SocietyLine(effect: v.society, dropped: true),
        ],
      ),
      keep: l10n.dialogDropCancel,
      confirm: l10n.dialogDropConfirm,
      confirmSound: null,
    );
    if (yes != true || !context.mounted) return;
    context.readServices.controller.submit(DropGene(gene.trait!));
  }
}

/// A line that says why a gene is worth it, after its mark.
final class _GoodNews extends StatelessWidget {
  const _GoodNews({required this.mark, required this.text});

  final Widget mark;
  final String text;

  static final _style = AppType.caption.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OnFirstLine(style: _style, child: mark),
          const SizedBox(width: AppSpace.s),
          Expanded(child: Text(text, style: _style)),
        ],
      );
}

/// While no gene is selected: the good picks, by when they pay, or why there
/// is none; then the species as it is.
final class GenesSpeciesPane extends StatelessWidget {
  const GenesSpeciesPane({super.key, required this.snapshot, required this.picks, required this.noPick, required this.onGene});

  final Snapshot snapshot;
  final List<GenePick> picks;

  /// Why there are no [picks], if there is anything to say of it.
  final NoPick? noPick;
  final ValueChanged<GeneId> onGene;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final texts = GeneTexts(context);
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    final slotsBusy = GeneTexts.slotsUsed(snapshot) >= context.services.content.balance.devSlots;
    final next = _nextAffordable();
    String heading(GenePick p) => p.kind == PickKind.now ? l10n.genesPicks : texts.pick(p);
    final (String, List<Widget>)? advice = picks.isNotEmpty
        ? (
            heading(picks.first),
            [
              for (final (i, p) in picks.indexed) ...[
                if (i > 0 && p.kind != picks[i - 1].kind) PaneHeading(heading(p)),
                Padding(
                  padding: const EdgeInsets.only(bottom: _betweenPicks),
                  child: _PickRow(gene: p.gene, snapshot: snapshot, onTap: () => onGene(p.gene.id)),
                ),
              ],
              if (next != null) Text(l10n.genesNextAffordable(texts.names.formats.epochs(next)), style: caption),
              Text(l10n.genesPicksNote, style: caption),
            ],
          )
        : switch (_noPickTexts(l10n)) {
            (final title, final body) => (title, [Text(body, style: AppType.label.copyWith(color: AppColors.textSecondary))]),
            null => null,
          };
    final species = [
      if (slotsBusy) ...[Text(l10n.genesSlotsBusy, style: caption), const SizedBox(height: AppSpace.m)],
      SpeciesDetails(snapshot: snapshot),
    ];
    if (advice == null) return ReadingPane(title: l10n.speciesTitle, titleStyle: AppType.headline, children: species);
    return ReadingPane(
      title: advice.$1,
      titleStyle: AppType.headline,
      sign: picks.isEmpty ? null : const AdviceMark(size: 16),
      children: [
        ...advice.$2,
        const SizedBox(height: AppSpace.m),
        Semantics(header: true, child: Text(l10n.speciesTitle, style: AppType.headline)),
        const SizedBox(height: AppSpace.s),
        ...species,
      ],
    );
  }

  (String, String)? _noPickTexts(AppLocalizations l10n) => switch (noPick) {
        NoPick.eraEnds => (l10n.genesNone, l10n.genesNoneEraEnds),
        NoPick.collapse => (l10n.genesNone, l10n.genesNoneCollapse),
        NoPick.civilization => (l10n.genesNoneCivilization, l10n.genesNoneCivilizationBody),
        NoPick.cells => (l10n.genesNone, l10n.genesNoneCells),
        NoPick.costs => (l10n.genesNone, l10n.genesNoneCosts),
        null => null,
      };

  static const _betweenPicks = 6.0;

  /// In how many epochs the cheapest gene within the rules is paid for; null
  /// when there is one now, or no income.
  double? _nextAffordable() {
    final s = snapshot;
    if (s.epIncome.perTick <= 0 || s.genes.any((g) => g.affordable)) return null;
    final costs = [
      for (final g in s.genes)
        if (g.blockedBy == RejectionReason.notEnoughEp) ?g.cost,
    ];
    if (costs.isEmpty) return null;
    return (costs.reduce(math.min) - s.ep) / s.epIncome.perTick / s.ticksPerEpoch;
  }
}

/// A good pick: what it would do now and its price. It opens the gene.
final class _PickRow extends StatelessWidget {
  const _PickRow({required this.gene, required this.snapshot, required this.onTap});

  final GeneView gene;
  final Snapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = GeneTexts(context);
    final name = texts.names.gene(gene.id);
    final l10n = context.l10n, cost = texts.names.formats.whole(gene.cost!);
    final mark = geneMark(gene, snapshot)!;
    return HelpRow(
      icon: switch (texts.content.geneById[gene.id]!.trait) {
        final trait? => iconForId(trait.value)!,
        null => GameIcon.genes,
      },
      text: name,
      note: Wrap(
        spacing: AppSpace.s,
        children: [
          GeneMarkView(mark, texts: texts),
          Text(l10n.geneCost(cost), style: GeneTexts.priceStyle(AppType.nodeStatus, payable: gene.affordable)),
        ],
      ),
      label: '$name, ${texts.markSpoken(mark)}, ${gene.affordable ? l10n.a11yGeneAffordable(cost) : l10n.geneCost(cost)}',
      onTap: onTap,
    );
  }
}

/// What the marks of the tree mean.
final class GenesLegendPane extends StatelessWidget {
  const GenesLegendPane({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ReadingPane(
      title: l10n.genesLegend,
      titleStyle: AppType.headline,
      takeFocus: true,
      onClose: onClose,
      children: [
        for (final (mark, text) in [
          (const GeneFrameMark.unknown(), l10n.legendUnknown),
          (
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const GameIconView(GameIcon.heatResistance, color: AppColors.textPrimary, size: 14),
                Text(' 1', style: AppType.nodeStatus.copyWith(color: AppColors.textPrimary)),
              ],
            ),
            l10n.legendTrait,
          ),
          (const GameIconView(GameIcon.lock, color: AppColors.textSecondary, size: 16), l10n.legendLock),
          (
            const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                value: 0.6,
                strokeWidth: 2,
                strokeAlign: BorderSide.strokeAlignInside,
                color: AppColors.accent,
                backgroundColor: AppColors.outline,
              ),
            ),
            l10n.legendRing,
          ),
          (const GameIconView(GameIcon.check, color: AppColors.accent, size: 16), l10n.legendCheck),
          (const GeneFrameMark.combination(), l10n.legendDouble),
          (const AdviceMark.disc(), l10n.legendPick),
          (const GameIconView(GameIcon.society, color: AppColors.accent, size: 16), l10n.legendSociety),
          (const GameIconView(GameIcon.world, color: AppColors.accent, size: 16), l10n.legendOpens),
          (const GameIconView(GameIcon.warmPulse, color: AppColors.accent, size: 16), l10n.legendSoon),
          (const Text('▲', style: TextStyle(color: AppColors.accent, fontSize: 13, height: 1)), l10n.legendHelps),
          (const Text('▼', style: TextStyle(color: AppColors.danger, fontSize: 13, height: 1)), l10n.legendHurts),
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.m),
            child: Row(
              children: [
                ExcludeSemantics(child: SizedBox.square(dimension: 24, child: Center(child: mark))),
                const SizedBox(width: AppSpace.m),
                Expanded(child: Text(text, style: AppType.label)),
              ],
            ),
          ),
      ],
    );
  }
}
