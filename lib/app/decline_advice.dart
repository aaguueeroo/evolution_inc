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

/// What [event], which changes the climate of the whole world, brings: heat or
/// cold; null when it doesn't.
Cause? climateCause(EventDef event) {
  for (final e in event.effects) {
    if (e case GlobalClimateEffect(:final delta)) return Cause(delta < 0 ? CauseKind.cold : CauseKind.heat, 0);
  }
  return null;
}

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
  var hottest = 0, coldest = 0;
  for (final r in _homes(s)) {
    final ending = [for (final e in s.events) if (e.phase == EventPhase.active) _warmth(e, r.id, content)];
    final now = r.dials.temperature, after = now - ending.fold<int>(0, (a, b) => a + b);
    for (final t in [now, after]) {
      for (final delta in [0, for (final e in s.events) if (e.phase == EventPhase.warned) _warmth(e, r.id, content)]) {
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

/// The regions where the player's species lives.
Iterable<RegionView> _homes(Snapshot s) => s.regions.where((r) => r.populations.any((p) => p.species == SpeciesId.player));

/// How much warmer [e] makes [region] while it lasts; what an event under way
/// changed for good doesn't end with it.
int _warmth(EventView e, RegionId region, ContentCatalog content) {
  final here = e.target.isWorld || e.target.region == region || (e.target.regions?.contains(region) ?? false);
  var warmth = 0;
  for (final x in content.eventById[e.event]!.effects) {
    if (x is GlobalClimateEffect) warmth += x.delta;
    if (x is DialDeltaEffect && x.dial == Dial.temperature && here && !(x.permanent && e.phase == EventPhase.active)) warmth += x.delta;
  }
  return warmth;
}

/// What the species would lose without a gene: how many of its populations the
/// heat or the cold would then hurt; now, or during the [event] that is coming.
typedef DropCost = ({CauseKind kind, int populations, EventId? event});

/// What dropping [gene] would cost the player's populations now, else in the
/// nearest event that is coming; null when it would hurt none of them.
DropCost? dropCost(GeneDef gene, Snapshot s, ContentCatalog content) {
  final kind = switch (gene.trait) {
    Traits.heatResistance => CauseKind.heat,
    Traits.coldResistance => CauseKind.cold,
    _ => null,
  };
  if (kind == null) return null;
  final left = (s.species.first.levels[gene.trait] ?? 0) - 1;
  int hurt([EventView? during]) => _homes(s).where((r) {
    final t = r.dials.temperature + (during == null ? 0 : _warmth(during, r.id, content));
    return (kind == CauseKind.heat ? t : -t) > left;
  }).length;
  final coming = s.events.where((e) => e.phase == EventPhase.warned).toList()..sort((a, b) => a.startEpoch - b.startEpoch);
  return [
    (kind: kind, populations: hurt(), event: null),
    for (final e in coming)
      (kind: kind, populations: hurt(e), event: e.event),
  ].where((c) => c.populations > 0).firstOrNull;
}
