// Texts about genes, from data and the snapshot (07 §8; OI-31 effects).

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/decline_advice.dart';
import '../../app/gene_advice.dart';
import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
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
  /// trait's chain (data, not a rule), up to the trait's highest.
  int? levelGiven(GeneDef gene) {
    final trait = gene.trait;
    if (trait == null) return null;
    final chain = [for (final g in content.genes) if (g.trait == trait) g]..sort((a, b) => a.tier.compareTo(b.tier));
    final bias = origin != null && content.originById[origin]!.traitBias == trait ? 1 : 0;
    return math.min(bias + chain.indexOf(gene) + 1, content.traitById[trait]!.maxLevel);
  }

  /// The effects block (OI-31): trait level, each modifier signed, and last
  /// what keeping it costs; each with the icon of what it changes. [good] says
  /// whether a modifier's sign is good news, when it is news at all. The
  /// modifier of knowledge is left out when [society], what the whole gene
  /// does for the society, says how much faster or slower it goes: two numbers
  /// for one thing would contradict each other.
  List<({GameIcon icon, String text, bool? good, bool upkeep})> effects(GeneDef gene, {SocietyEffect society = SocietyEffect.none}) {
    final f = names.formats;
    final trait = gene.trait;
    final upkeep = trait != null ? content.traitById[trait]!.upkeepPerLevel : (gene.upkeep ?? 0);
    String signed(double share) => '${share >= 0 ? '+' : '−'}${f.percent(share.abs())}';
    return [
      if (trait != null)
        (icon: iconForId(trait.value)!, text: l10n.geneEffectTrait(names.trait(trait), '${levelGiven(gene)}'), good: null, upkeep: false),
      for (final m in gene.modifiers)
        if (m.key != ModifierKey.knowledge || !_countsKnowledge(society))
        (
          icon: _modifierIcon(m.key),
          text: l10n.geneEffectModifier(modifier(m.key), signed(m.factor - 1)),
          good: _goodWhenMore(m.key) == null ? null : _goodWhenMore(m.key) == m.factor > 1,
          upkeep: false,
        ),
      if (upkeep > 0) (icon: GameIcon.food, text: l10n.geneEffectUpkeep(f.percent(upkeep)), good: false, upkeep: true),
    ];
  }

  /// What a gene would do now, in a few words; [short], in fewer, for a card
  /// without the room; [named], what it helps in full, and the region it opens
  /// when it is only one.
  String mark(GeneMark m, {bool short = false, bool named = false}) => switch (m.kind) {
        GeneMarkKind.stage => short ? l10n.geneMarkStageShort : l10n.geneMarkStage,
        GeneMarkKind.helps => named ? l10n.genePickHelps(m.count) : l10n.genePreviewHelps('${m.count}'),
        GeneMarkKind.opens when named && m.count == 1 => l10n.geneMarkOpensOne(names.region(m.regions.single)),
        GeneMarkKind.opens => short ? l10n.geneMarkOpensShort(m.count) : l10n.geneMarkOpens(m.count),
        GeneMarkKind.soon => named ? l10n.genePickWillHelp(m.count) : l10n.geneMarkSoon('${m.count}'),
        GeneMarkKind.hurts => l10n.genePreviewHurts('${m.count}'),
        GeneMarkKind.same => l10n.geneMarkSame,
      };

  /// The same as a screen reader says it, with what it hurts or helps besides.
  String markSpoken(GeneMark m) => [
        switch (m.kind) {
          GeneMarkKind.stage => l10n.a11yGeneMarkStage,
          GeneMarkKind.helps => l10n.a11yGeneMarkHelps(m.count),
          GeneMarkKind.opens => l10n.a11yGeneMarkOpens(regions(m.regions)),
          GeneMarkKind.soon => l10n.a11yGeneMarkSoon(names.eventInSentence(m.event!), m.count),
          GeneMarkKind.hurts => l10n.a11yGeneMarkHurts(m.count),
          GeneMarkKind.same => l10n.a11yGeneMarkSame,
        },
        if (m.alsoHurts > 0) l10n.a11yGeneMarkHurts(m.alsoHurts),
        if (m.alsoHelps > 0) l10n.a11yGeneMarkHelps(m.alsoHelps),
      ].join(', ');

  /// When a good pick pays, over the picks and under its gene's name.
  String pick(GenePick p) => switch (p.kind) {
        PickKind.now => l10n.genePick,
        PickKind.event => l10n.genePickEvent(_eventOf(p)),
        PickKind.saving => l10n.genePickSave,
      };

  /// The same as a screen reader says it after the name of the gene.
  String pickSpoken(GenePick p) => switch (p.kind) {
        PickKind.now => l10n.a11yGenePick,
        PickKind.event => l10n.a11yGenePickEvent(_eventOf(p)),
        PickKind.saving => l10n.a11yGenePickSave,
      };

  String _eventOf(GenePick p) => names.eventInSentence(p.gene.preview!.during!.event);

  /// A gene's price stands out while it can be paid for.
  static TextStyle priceStyle(TextStyle style, {required bool payable}) => payable
      ? style.copyWith(color: AppColors.accent, fontWeight: FontWeight.w600)
      : style.copyWith(color: AppColors.textSecondary);

  /// «Moss Basin, Pale Crown and Glare Flats».
  String regions(List<RegionId> ids) => names.formats.list([for (final r in ids) names.region(r)]);

  /// What a gene does for the society (CR-09), the most important first and
  /// two at most; [up] is good news. With [dropped], what losing it does.
  List<({String text, bool up})> societyFacts(SocietyEffect e, {bool dropped = false}) {
    return [
      if (e.requirement == StageCheckKind.trait) (text: l10n.societyNeedsIt, up: !dropped),
      if (e.startsKnowledge)
        (text: l10n.societyStartsKnowledge, up: true)
      else if (e.lacksCohesion)
        (text: l10n.societyLacksCohesion, up: false)
      else if (e.knowledge <= -1)
        (text: l10n.societyStopsKnowledge, up: false)
      else if (_countsKnowledge(e))
        e.knowledge > 0
            ? (text: l10n.societyKnowledgeFaster(names.formats.percent(e.knowledge)), up: true)
            : (text: l10n.societyKnowledgeSlower(names.formats.percent(-e.knowledge)), up: false),
      if (e.cohesion != 0)
        e.cohesion > 0 ? (text: l10n.societyRaisesCohesion, up: true) : (text: l10n.societyLowersCohesion, up: false),
    ].take(2).toList();
  }

  /// Whether [societyFacts] says how much faster or slower knowledge goes.
  static bool _countsKnowledge(SocietyEffect e) =>
      !e.startsKnowledge && !e.lacksCohesion && e.knowledge > -1 && (e.knowledge.abs() * 100).round() > 0;

  /// What dropping a gene would do to the player's populations.
  String dropCost(DropCost cost) {
    final cause = names.causeBehind(Cause(cost.kind, 0));
    return cost.event == null
        ? l10n.dialogDropHurts(cost.populations, cause)
        : l10n.dialogDropHurtsDuring(cost.populations, cause, names.eventInSentence(cost.event!));
  }

  /// Migration is good or bad depending on where it goes.
  static bool? _goodWhenMore(ModifierKey key) => switch (key) {
        ModifierKey.births || ModifierKey.cohesion || ModifierKey.knowledge => true,
        ModifierKey.starvation ||
        ModifierKey.stressDeaths ||
        ModifierKey.transitLoss ||
        ModifierKey.predationLoss ||
        ModifierKey.upkeep =>
          false,
        ModifierKey.migration => null,
      };

  static GameIcon _modifierIcon(ModifierKey key) => switch (key) {
        ModifierKey.births => GameIcon.achComplexLife,
        ModifierKey.starvation => GameIcon.starving,
        ModifierKey.upkeep => GameIcon.food,
        ModifierKey.stressDeaths => GameIcon.temperature,
        ModifierKey.migration || ModifierKey.transitLoss => GameIcon.mobility,
        ModifierKey.cohesion || ModifierKey.knowledge => GameIcon.society,
        ModifierKey.predationLoss => GameIcon.strength,
      };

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

  /// The parents of [gene] the player has found: one that is still a «?», or
  /// nowhere yet, isn't given away.
  List<GeneId> foundParents(GeneDef gene, Snapshot s) => [
        for (final p in gene.requires)
          if (s.genes.firstWhere((g) => g.id == p).display case != GeneDisplay.hidden && != GeneDisplay.unknown) p,
      ];

  /// How a gene not found yet shows itself: the genes left to develop, when
  /// all of them are found.
  String unknownHelp(GeneDef gene, Snapshot s) {
    final left = [
      for (final p in gene.requires)
        if (s.genes.firstWhere((g) => g.id == p).display != GeneDisplay.owned) p,
    ];
    if (left.isEmpty || !left.every(foundParents(gene, s).contains)) return l10n.geneUnknownHelp;
    return l10n.geneUnknownNeeds(names.formats.list([for (final p in left) names.gene(p)]));
  }

  /// The first parent not yet owned (for «Needs …»).
  String missingParent(GeneDef gene, Snapshot s) {
    for (final p in gene.requires) {
      final v = s.genes.firstWhere((g) => g.id == p);
      if (v.display != GeneDisplay.owned) return names.gene(p);
    }
    return gene.requires.isEmpty ? '' : names.gene(gene.requires.first);
  }

  /// The reason a gene can't be developed (≤ 30); null when it can.
  String? blocked(GeneDef gene, GeneView v, Snapshot s) => switch (v.blockedBy) {
        RejectionReason.needsParent => l10n.blockedNeeds(missingParent(gene, s)),
        RejectionReason.stageLocked => l10n.blockedStage(names.formats.stage(gene.stage)),
        RejectionReason.traitMaxed => l10n.blockedMaxed(names.trait(gene.trait!)),
        RejectionReason.noFreeSlot => l10n.blockedSlots,
        RejectionReason.notEnoughEp => switch (((v.cost ?? 0) - s.ep).ceil()) {
            final short => l10n.blockedEp(short, names.formats.whole(short)),
          },
        _ => null,
      };

  /// A rejected command's reason for its banner, when the copy has one.
  String? rejection(RejectionReason reason, String? ref) => switch (reason) {
        RejectionReason.noFreeSlot => l10n.blockedSlots,
        RejectionReason.needsParent when ref != null => l10n.blockedNeeds(names.gene(GeneId(ref))),
        RejectionReason.requiredBy when ref != null => l10n.geneRequiredBy(names.gene(GeneId(ref))),
        _ => null,
      };

  /// How many development slots the player's own genes take.
  static int slotsUsed(Snapshot s) =>
      s.species.first.developing.where((d) => !d.drop && d.source == ProgressSource.bought).length;

  /// «Ready in 0.3 epochs (18 s at 1×)», and how a screen reader says it.
  ({String text, String spoken}) readyInTime(int ticks, Snapshot s) {
    final seconds = (ticks * content.balance.tickSeconds).round();
    return (
      text: l10n.geneReadyInTime(epochs(ticks, s), '$seconds'),
      spoken: l10n.a11yGeneReadyInTime(epochs(ticks, s), seconds),
    );
  }

  String epochs(int ticks, Snapshot s) => names.formats.epochs(ticks / s.ticksPerEpoch);
}

/// The trait that answers a warned event best; null when none stands out.
TraitId? traitFor(EventDef event) {
  for (final e in event.effects) {
    switch (e) {
      case GlobalClimateEffect(:final delta):
        return delta < 0 ? Traits.coldResistance : Traits.heatResistance;
      case RouteEffect():
        return Traits.mobility;
      default:
    }
  }
  return null;
}

/// The gene to look at first for [trait], or in [tree]: one that can be
/// developed now, else the next one found.
GeneId? firstUsefulGene(ContentCatalog content, Snapshot s, {TraitId? trait, TreeId? tree}) {
  final found = [
    for (final v in s.genes)
      if (v.display == GeneDisplay.revealed)
        if (content.geneById[v.id] case final g? when trait != null ? g.trait == trait : g.tree == tree) v,
  ];
  final now = found.where((v) => v.affordable && (trait != null || (v.preview?.helped ?? 0) > 0)).firstOrNull;
  return (now ?? (trait == null ? null : found.firstOrNull))?.id;
}
