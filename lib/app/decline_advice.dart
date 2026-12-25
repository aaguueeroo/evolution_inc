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

/// Found, and waiting for nothing or only for EP or a free slot.
bool withinReach(GeneView g) =>
    g.display == GeneDisplay.revealed &&
    switch (g.blockedBy) {
      null || RejectionReason.noFreeSlot || RejectionReason.notEnoughEp => true,
      _ => false,
    };

/// Whether [g], within reach and developed now, would be ready before the era
/// ends.
bool readyInEra(GeneView g, Snapshot s) => s.tick + g.devTicks! < s.epochsPerEra * s.ticksPerEpoch;

/// It helps some population, and no fewer than it hurts.
bool helpsMost(GenePreview p) => p.helped > 0 && p.helped >= p.hurt;

/// Genes that answer [cause]: one already on its way, then those to develop
/// now, or as soon as there is a free slot or enough EP, the most useful
/// first. None of these hurts more of the populations than it helps, nor
/// comes after the era.
List<GeneView> genesAgainst(Cause? cause, Snapshot s, ContentCatalog content, {int most = 2}) {
  final trait = cause == null ? null : traitAgainst(cause);
  if (trait == null) return const [];
  final ofTrait = s.genes.where((g) => content.geneById[g.id]!.trait == trait);
  final useful = [
    for (final g in ofTrait)
      if (withinReach(g) && readyInEra(g, s) && helpsMost(g.preview!)) g,
  ]..sort((a, b) => b.preview!.helped.compareTo(a.preview!.helped));
  return [...ofTrait.where((g) => g.display == GeneDisplay.developing), ...useful].take(most).toList();
}

/// A gene that only costs food: resistance beyond what any land the species
/// lives in asks for now, will once the events under way end, or will in those
/// that are coming. Null when none is surely spare.
GeneId? spareGene(Snapshot s, ContentCatalog content) {
  /// How much warmer an event of [phase] makes [region] while it lasts.
  Iterable<int> warmth(EventPhase phase, RegionId region) sync* {
    for (final e in s.events.where((e) => e.phase == phase)) {
      final here = e.target.isWorld || e.target.region == region || (e.target.regions?.contains(region) ?? false);
      for (final x in content.eventById[e.event]!.effects) {
        if (x is GlobalClimateEffect) yield x.delta;
        if (x is DialDeltaEffect && x.dial == Dial.temperature && here && !(x.permanent && phase == EventPhase.active)) yield x.delta;
      }
    }
  }

  var hottest = 0, coldest = 0;
  for (final r in s.regions) {
    if (!r.populations.any((p) => p.species == SpeciesId.player)) continue;
    final now = r.dials.temperature, after = now - warmth(EventPhase.active, r.id).fold<int>(0, (a, b) => a + b);
    for (final t in [now, after]) {
      for (final delta in [0, ...warmth(EventPhase.warned, r.id)]) {
        hottest = math.max(hottest, t + delta);
        coldest = math.max(coldest, -t - delta);
      }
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
