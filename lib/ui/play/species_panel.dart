// Species panel (05 §5.8, 08 §6.7): what hurts the species while it collapses
// and what can help, origin and ability, traits, upkeep, income and what is
// developing.

import 'package:flutter/material.dart';

import '../../app/decline_advice.dart';
import '../../app/decline_watch.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../sounds.dart';
import '../widgets/labelled_button.dart';
import '../widgets/side_panel.dart';
import '../widgets/tap_ink.dart';
import 'gene_texts.dart';

final class SpeciesPanel extends StatelessWidget {
  const SpeciesPanel({super.key, required this.snapshot, this.decline, required this.onGene, required this.onClose});

  final Snapshot snapshot;

  /// While the species collapses.
  final Decline? decline;

  /// A gene that can help was tapped.
  final ValueChanged<GeneId> onGene;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => SidePanel.titled(
        title: context.l10n.speciesTitle,
        onClose: onClose,
        child: SingleChildScrollView(
          padding: SidePanel.contentPadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (decline case final decline?) ...[
                DeclineHelp(decline: decline, snapshot: snapshot, onGene: onGene),
                const Divider(height: AppSpace.xl),
              ],
              SpeciesDetails(snapshot: snapshot),
            ],
          ),
        ),
      );
}

/// Why the species shrinks, and what can be done now: up to two genes, else
/// one to drop, else to hold on.
final class DeclineHelp extends StatelessWidget {
  const DeclineHelp({super.key, required this.decline, required this.snapshot, required this.onGene});

  final Decline decline;
  final Snapshot snapshot;
  final ValueChanged<GeneId> onGene;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final content = context.services.content;
    final names = Names(context);
    final cause = decline.cause, lost = names.formats.population(decline.lost);
    final genes = genesAgainst(cause, snapshot, content);
    final spare = genes.isEmpty && cause?.kind == CauseKind.hunger ? spareGene(snapshot, content) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelHeading(l10n.declineHurts, first: true),
        // How many fewer there are, not all who died: births made up for some.
        Text(
          cause == null ? l10n.declineNoCause(lost) : l10n.declineCause(lost, names.causeBehind(cause)),
          style: AppType.body,
        ),
        PanelHeading(l10n.declineHelps),
        for (final g in genes) _GeneRow(gene: g, snapshot: snapshot, onTap: () => onGene(g.id)),
        if (spare != null)
          _HelpRow(icon: GameIcon.food, text: l10n.declineDrop, onTap: () => onGene(spare))
        else if (genes.isEmpty)
          Text(l10n.declineHold, style: AppType.body),
      ],
    );
  }
}

/// A gene that answers the loss: what it costs, what is missing for it (EP or
/// a free slot), or when it will be ready.
final class _GeneRow extends StatelessWidget {
  const _GeneRow({required this.gene, required this.snapshot, required this.onTap});

  final GeneView gene;
  final Snapshot snapshot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final texts = GeneTexts(context);
    final whole = texts.names.formats.whole;
    final cost = gene.cost ?? 0, short = (cost - snapshot.ep).ceil();
    final full = gene.blockedBy == RejectionReason.noFreeSlot;
    return _HelpRow(
      icon: iconForId(texts.content.geneById[gene.id]!.trait!.value)!,
      text: texts.names.gene(gene.id),
      note: switch (gene.ticksLeft) {
        final left? => l10n.geneReadyIn(texts.epochs(left, snapshot)),
        null when full => l10n.blockedSlotsNode,
        null => short > 0 ? l10n.declineShort(whole(short)) : l10n.geneCost(whole(cost)),
      },
      noteColor: gene.ticksLeft == null && (full || short > 0) ? AppColors.textSecondary : AppColors.accent,
      onTap: onTap,
    );
  }
}

final class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.icon, required this.text, this.note, this.noteColor, required this.onTap});

  final GameIcon icon;
  final String text;
  final String? note;
  final Color? noteColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s),
        child: LabelledButton(
          label: note == null ? text : '$text, $note',
          sound: SoundCue.open,
          onTap: onTap,
          builder: (onTap) => Material(
            color: AppColors.surfaceRaised,
            borderRadius: BorderRadius.circular(AppRadius.card),
            child: TapInk(
              borderRadius: BorderRadius.circular(AppRadius.card),
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.xs),
                  child: Row(
                    children: [
                      GameIconView(icon, color: AppColors.accent, size: 20),
                      const SizedBox(width: AppSpace.m),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(text, style: note == null ? AppType.body : AppType.bodyStrong),
                            if (note != null) Text(note!, style: AppType.caption.copyWith(color: noteColor)),
                          ],
                        ),
                      ),
                      const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// The player's species: this panel, and the Genes screen while no gene is
/// selected.
final class SpeciesDetails extends StatelessWidget {
  const SpeciesDetails({super.key, required this.snapshot});

  final Snapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final texts = GeneTexts(context);
    final names = texts.names;
    final f = names.formats;
    final origin = s.content.originById[s.controller.origin]!;
    final me = snapshot.species.first;
    final mine = [
      for (final r in snapshot.regions)
        for (final p in r.populations)
          if (p.species == SpeciesId.player) p,
    ];
    final upkeep = mine.isEmpty ? null : mine.first.upkeepPerCapita / s.content.balance.u0;
    final tickSeconds = s.content.balance.tickSeconds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GameIconView(iconForId(origin.id.value)!, color: AppColors.accent, size: 40),
            const SizedBox(width: AppSpace.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr(origin.name), style: AppType.headline),
                  Text(context.tr(origin.ability.name), style: AppType.bodyStrong),
                  Text(context.tr(origin.ability.description), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
        PanelHeading(l10n.speciesTraits),
        for (final t in s.content.traits)
          Builder(builder: (context) {
            final level = me.levels[t.id] ?? 0;
            final developing = me.developing.any((d) => !d.drop && s.content.geneById[GeneId(d.target)]?.trait == t.id);
            return Semantics(
              label: l10n.a11yTraitRow(names.trait(t.id), '$level', '${t.maxLevel}'),
              excludeSemantics: true,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpace.s),
                child: Row(
                  children: [
                    GameIconView(iconForId(t.id.value)!, color: AppColors.textSecondary, size: 20),
                    const SizedBox(width: AppSpace.s),
                    Expanded(child: Text(names.trait(t.id), style: AppType.body)),
                    for (var i = 0; i < t.maxLevel; i++)
                      Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsets.only(left: AppSpace.xs),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i < level ? AppColors.accent : AppColors.none,
                          border: Border.all(color: i == level && developing ? AppColors.warning : AppColors.outline),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
        if (upkeep != null) ...[
          PanelHeading(l10n.speciesUpkeep),
          Text(l10n.speciesUpkeepLine(f.percent(upkeep)), style: AppType.body),
        ],
        PanelHeading(l10n.speciesIncome),
        Text(
          l10n.speciesIncomeLine(
            f.oneDecimal(snapshot.epIncome.perTick / tickSeconds),
            f.oneDecimal(snapshot.epIncome.fromPopulation / tickSeconds),
            f.oneDecimal(snapshot.epIncome.fromHarsh / tickSeconds),
          ),
          style: AppType.body,
        ),
        if (me.developing.isNotEmpty) ...[
          PanelHeading(l10n.speciesDeveloping),
          for (final d in me.developing)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s),
              child: Row(
                children: [
                  Expanded(child: Text(names.gene(GeneId(d.target)), style: AppType.body)),
                  Text(
                    d.drop ? l10n.geneDropsIn(texts.epochs(d.ticksLeft, snapshot)) : l10n.geneReadyIn(texts.epochs(d.ticksLeft, snapshot)),
                    style: AppType.caption.copyWith(color: d.drop ? AppColors.warning : AppColors.textSecondary),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
