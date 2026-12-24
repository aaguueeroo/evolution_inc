// What a player can do now against what the species loses most people to,
// judged with the same numbers the Genes screen shows.

import 'dart:math' as math;

import '../sim/sim.dart';

/// The trait that answers [cause]; null when no gene does.
TraitId? traitAgainst(Cause cause) => switch (cause.kind) {
  CauseKind.heat => Traits.heatResistance,
  CauseKind.cold => Traits.coldResistance,
  CauseKind.hunger => Traits.efficiency,
  CauseKind.predation => Traits.strength,
  _ => null,
};

/// Genes that answer [cause]: one already on its way, then those to develop
/// now, or as soon as there is a free slot or enough EP, the most useful
/// first. None of these hurts more of the populations than it helps.
List<GeneView> genesAgainst(Cause? cause, Snapshot s, ContentCatalog content, {int most = 2}) {
  final trait = cause == null ? null : traitAgainst(cause);
  if (trait == null) return const [];
  bool soon(GeneView g) => switch (g.blockedBy) {
    null || RejectionReason.noFreeSlot || RejectionReason.notEnoughEp => true,
    _ => false,
  };
  final ofTrait = s.genes.where((g) => content.geneById[g.id]!.trait == trait);
  final useful = [
    for (final g in ofTrait)
      if (g.display == GeneDisplay.revealed && soon(g))
        if (g.preview case final p? when p.helped > 0 && p.helped >= p.hurt) g,
  ]..sort((a, b) => b.preview!.helped.compareTo(a.preview!.helped));
  return [...ofTrait.where((g) => g.display == GeneDisplay.developing), ...useful].take(most).toList();
}

/// A gene that only costs food now: resistance beyond what any land the
/// species lives in asks for, or will in the climate that is coming. Null
/// when none is surely spare.
GeneId? spareGene(Snapshot s, ContentCatalog content) {
  final coming = [
    0,
    for (final e in s.events)
      if (e.phase == EventPhase.warned)
        for (final x in content.eventById[e.event]!.effects)
          if (x is GlobalClimateEffect) x.delta,
  ];
  var hottest = 0, coldest = 0;
  for (final r in s.regions) {
    if (!r.populations.any((p) => p.species == SpeciesId.player)) continue;
    for (final delta in coming) {
      hottest = math.max(hottest, r.dials.temperature + delta);
      coldest = math.max(coldest, -r.dials.temperature - delta);
    }
  }
  final levels = s.species.first.levels;
  for (final g in s.genes) {
    if (!g.canDrop) continue;
    final trait = content.geneById[g.id]!.trait;
    final needed = switch (trait) {
      Traits.heatResistance => hottest,
      Traits.coldResistance => coldest,
      _ => null,
    };
    if (needed != null && (levels[trait] ?? 0) > needed) return g.id;
  }
  return null;
}
