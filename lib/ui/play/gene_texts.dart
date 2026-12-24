// Texts about genes, from data and the snapshot (07 §8; OI-31 effects).

import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../context_ext.dart';
import '../names.dart';

final class GeneTexts {
  GeneTexts(BuildContext context)
      : names = Names(context),
        content = context.services.content,
        origin = context.services.controller.origin;

  final Names names;
  final ContentCatalog content;
  final OriginId? origin;

  AppLocalizations get l10n => names.l10n;

  /// The trait level a gene gives: the origin's bias plus its place in its
  /// trait's chain (data, not a rule).
  int? levelGiven(GeneDef gene) {
    final trait = gene.trait;
    if (trait == null) return null;
    final chain = [for (final g in content.genes) if (g.trait == trait) g]..sort((a, b) => a.tier.compareTo(b.tier));
    final bias = origin != null && content.originById[origin]!.traitBias == trait ? 1 : 0;
    return bias + chain.indexOf(gene) + 1;
  }

  /// The effects block (OI-31): trait level, upkeep, each modifier signed,
  /// with the icon of what it changes.
  List<({GameIcon? icon, String text})> effects(GeneDef gene) {
    final f = names.formats;
    final trait = gene.trait;
    final upkeep = trait != null ? content.traitById[trait]!.upkeepPerLevel : (gene.upkeep ?? 0);
    String signed(double share) => '${share >= 0 ? '+' : '−'}${f.percent(share.abs())}';
    return [
      if (trait != null)
        (icon: iconForId(trait.value), text: l10n.geneEffectTrait(names.trait(trait), '${levelGiven(gene)}')),
      if (upkeep > 0) (icon: GameIcon.food, text: l10n.geneEffectUpkeep(f.percent(upkeep))),
      for (final m in gene.modifiers)
        (icon: null, text: l10n.geneEffectModifier(modifier(m.key), signed(m.factor - 1))),
    ];
  }

  String modifier(ModifierKey key) => switch (key) {
        ModifierKey.births => l10n.modBirths,
        ModifierKey.starvation => l10n.modStarvation,
        ModifierKey.stressDeaths => l10n.modStressDeaths,
        ModifierKey.migration => l10n.modMigration,
        ModifierKey.transitLoss => l10n.modTransitLoss,
        ModifierKey.cohesion => l10n.modCohesion,
        ModifierKey.knowledge => l10n.modKnowledge,
        ModifierKey.upkeep => l10n.modUpkeep,
        ModifierKey.predationLoss => l10n.modPredationLoss,
      };

  /// The first parent not yet owned (for «Needs …»).
  String missingParent(GeneDef gene, Snapshot s) {
    for (final p in gene.requires) {
      final v = s.genes.firstWhere((g) => g.id == p);
      if (v.display != GeneDisplay.owned) return names.gene(p);
    }
    return gene.requires.isEmpty ? '' : names.gene(gene.requires.first);
  }

  /// The reason a gene can't be developed: short for a node (≤ 26), long for
  /// the button (≤ 30).
  String? blocked(GeneDef gene, GeneView v, Snapshot s, {required bool short}) {
    final reason = v.blockedBy;
    if (reason == null) return null;
    return switch (reason) {
      RejectionReason.needsParent =>
        short ? l10n.blockedNeedsNode(missingParent(gene, s)) : l10n.blockedNeeds(missingParent(gene, s)),
      RejectionReason.stageLocked =>
        short ? l10n.blockedStageNode(names.formats.stage(gene.stage)) : l10n.blockedStage(names.formats.stage(gene.stage)),
      RejectionReason.traitMaxed => short ? l10n.blockedMaxedNode : l10n.blockedMaxed(names.trait(gene.trait!)),
      RejectionReason.noFreeSlot => short ? l10n.blockedSlotsNode : l10n.blockedSlots,
      RejectionReason.notEnoughEp => short
          ? l10n.blockedEpNode(names.formats.whole(((v.cost ?? 0) - s.ep).ceil()))
          : l10n.blockedEp(names.formats.whole(((v.cost ?? 0) - s.ep).ceil())),
      _ => null,
    };
  }

  /// A rejected command's reason for its banner, when the copy has one.
  String? rejection(RejectionReason reason, String? ref) => switch (reason) {
        RejectionReason.noFreeSlot => l10n.blockedSlots,
        RejectionReason.needsParent when ref != null => l10n.blockedNeeds(names.gene(GeneId(ref))),
        RejectionReason.requiredBy when ref != null => l10n.geneRequiredBy(names.gene(GeneId(ref))),
        _ => null,
      };

  String epochs(int ticks, Snapshot s) => names.formats.epochs(ticks / s.ticksPerEpoch);
}
