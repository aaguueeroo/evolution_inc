// The pane beside a gene tree (08 §6.6): the gene to decide on, with its
// action always in reach; the player's species while none is selected; or
// what the marks of the tree mean.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_card.dart';
import '../widgets/gene_layout.dart';
import '../widgets/reading_pane.dart';
import 'gene_bits.dart';
import 'gene_texts.dart';
import 'gene_tree.dart';
import 'species_panel.dart';

/// One gene: what it does, when it pays, and the one thing to do with it now.
final class GenePane extends StatelessWidget {
  const GenePane({super.key, required this.id, required this.snapshot});

  final GeneId id;
  final Snapshot snapshot;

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
        children: [Text(l10n.geneUnknownHelp, style: AppType.body)],
      );
    }
    // The event line is for world-wide warnings (the Long Winter, the Warm
    // Pulse), not a regional event elsewhere.
    final warned = snapshot.events
        .where((e) => e.phase == EventPhase.warned && e.target.region == null && e.target.route == null && !e.target.allRegions)
        .firstOrNull;
    final parents = [for (final r in gene.requires) names.gene(r)];
    // Very large text would leave no room to read above the action: only the
    // control stays pinned.
    final large = MediaQuery.textScalerOf(context).scale(1) > AppSize.maxTextScaleHud;
    final needed = v.display == GeneDisplay.revealed && v.society.requirement != null;
    final (control, notes) = _action(context, texts, gene, v, large: large);
    return ReadingPane(
      title: context.tr(gene.name),
      titleStyle: AppType.headline,
      takeFocus: true,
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
          decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
          child: EffectList(gene: gene),
        ),
        // What opens the next stage is said before what it hurts today.
        if (needed) SocietyLine(effect: v.society),
        if (v.preview case final p? when p.helped + p.unchanged + p.hurt > 0) ...[
          const SizedBox(height: AppSpace.xs),
          FitPreview(preview: p, regions: true),
        ],
        if (!needed && v.display == GeneDisplay.revealed) SocietyLine(effect: v.society),
        if (warned != null && v.devTicks != null)
          Builder(builder: (context) {
            final before = v.devTicks! <= warned.startEpoch * snapshot.ticksPerEpoch - snapshot.tick;
            final event = names.eventInSentence(warned.event);
            return Padding(
              padding: const EdgeInsets.only(top: AppSpace.xs),
              child: Text(
                before ? l10n.geneEventBefore(event) : l10n.geneEventAfter(event),
                style: AppType.body.copyWith(color: before ? AppColors.accent : AppColors.warning),
              ),
            );
          }),
        PaneHeading(l10n.geneGoodWhen),
        Text(context.tr(gene.goodWhen), style: AppType.body),
        PaneHeading(l10n.geneBadWhen),
        Text(context.tr(gene.badWhen), style: AppType.body),
        if (gene.combination && parents.length >= 2) ...[
          const SizedBox(height: AppSpace.s),
          Text(
            v.display == GeneDisplay.owned
                ? l10n.genePermanentOwned(parents[0], parents[1])
                : l10n.genePermanent(parents[0], parents[1]),
            style: AppType.body.copyWith(color: AppColors.warning),
          ),
        ],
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
                backgroundColor: AppColors.surfaceRaised,
              ),
            ),
          ),
          [
            Text(
              dropping ? l10n.geneDropsIn(texts.epochs(left, snapshot)) : ready.text,
              semanticsLabel: dropping ? null : ready.spoken,
              style: AppType.label.copyWith(color: AppColors.textPrimary),
            ),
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
      detail: SocietyLine(effect: v.society, dropped: true),
      keep: l10n.dialogDropCancel,
      confirm: l10n.dialogDropConfirm,
      confirmSound: null,
    );
    if (yes != true || !context.mounted) return;
    context.readServices.controller.submit(DropGene(gene.trait!));
  }
}

/// While no gene is selected: when the next one can come, and the species as
/// it is.
final class GenesSpeciesPane extends StatelessWidget {
  const GenesSpeciesPane({super.key, required this.snapshot});

  final Snapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final caption = AppType.caption.copyWith(color: AppColors.textSecondary);
    final next = _nextAffordable();
    return ReadingPane(
      title: l10n.speciesTitle,
      children: [
        if (GeneTexts.slotsUsed(snapshot) >= context.services.content.balance.devSlots)
          Text(l10n.genesSlotsBusy, style: caption)
        else if (next != null)
          Text(l10n.genesNextAffordable(GeneTexts(context).names.formats.epochs(next)), style: caption),
        Text(l10n.genesPriceNote, style: caption),
        const SizedBox(height: AppSpace.m),
        SpeciesDetails(snapshot: snapshot),
      ],
    );
  }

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
          (const SizedBox.square(dimension: GeneNodeFrame.badgeSize, child: SocietyMark()), l10n.legendSociety),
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
