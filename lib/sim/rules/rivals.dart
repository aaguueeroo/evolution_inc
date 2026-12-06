// RIV-2, RIV-3, OFFER-4 and PRED-1..3 as pure functions over run state.

import 'dart:math' show min;

import '../content/content_catalog.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../rng.dart';
import '../state/run_state.dart';
import 'derive.dart';
import 'ecology.dart';
import 'environment.dart';

/// RIV-2: regions whose normal dials (world.json) pass the rival's entry
/// filter (CR-02).
List<RegionState> entryRegions(RivalDef rival, RunState s) => [
      for (final r in s.regions)
        if (r.def.matches(rival.entry)) r,
    ];

/// RIV-2: where the rival arrives: the entry region with the highest
/// per-unit fit × reach under the current dials; ties drawn from [rng].
RegionState arrivalRegion(SpeciesState sp, RunState s, ContentCatalog c, Xoshiro128ss rng) {
  final b = c.balance;
  final genome = Genome.of(sp, c, s.tick ~/ b.ticksPerEpoch);
  final best = <RegionState>[];
  var top = double.negativeInfinity;
  for (final r in entryRegions(sp.rival!, s)) {
    final u = unitValues(genome, null, effectiveDials(s, r, b), b);
    final score = u.fit * u.reach;
    if (score > top) {
      top = score;
      best
        ..clear()
        ..add(r);
    } else if (score == top) {
      best.add(r);
    }
  }
  return best.length == 1 ? best.first : best[rng.uniformInt(best.length)];
}

/// RIV-3: `V(levels) = Σ_r P_r · φ_r · α_r · (1 + K_STR · L(strength)) / u_r`,
/// the species' competitive strength per need with genome [g].
double strengthPerNeed(SpeciesState sp, Genome g, RunState s, Balance b) => sumAscending([
      for (final p in sp.populations)
        () {
          final u = unitValues(g, null, effectiveDials(s, s.region(p.region.id), b), b);
          return p.size * u.fit * u.reach * (1 + b.kStr * g.level(Traits.strength)) / u.upkeep;
        }(),
    ]);

/// RIV-3: the trait the rival AI develops now, or null. One noise draw per
/// trait below its max, in `ai.traits` order; ties keep the first.
TraitId? rivalChoice(SpeciesState sp, RunState s, ContentCatalog c, Xoshiro128ss rng) {
  final b = c.balance;
  final rival = sp.rival!;
  final epoch = s.tick ~/ b.ticksPerEpoch;
  final g0 = Genome.of(sp, c, epoch);
  final v0 = strengthPerNeed(sp, g0, s, b);
  if (v0 <= 0) return null;
  TraitId? best;
  var top = double.negativeInfinity;
  for (final t in rival.aiTraits) {
    if (g0.level(t) >= c.traitById[t]!.maxLevel) continue;
    final v1 = strengthPerNeed(sp, Genome.of(sp, c, epoch, extraLevel: t), s, b);
    final score = (v1 - v0) / v0 + rival.noise * rng.nextDouble();
    if (score > top) {
      top = score;
      best = t;
    }
  }
  return top > 0 ? best : null;
}

/// OFFER-4: the rival's AI traits that stay below their max, counting levels
/// already developing.
List<TraitId> freeMutationTraits(SpeciesState sp, Genome g, ContentCatalog c) => [
      for (final t in sp.rival!.aiTraits)
        if (g.level(t) + sp.progress.where((p) => p.trait == t).length < c.traitById[t]!.maxLevel) t,
    ];

/// PRED-1..3 for one predator population of size [predator] and need
/// [need] against prey of sizes [prey] with genomes [genomes]: each prey's
/// kills and the predator's prey food.
({List<double> kills, double preyFood}) predation(
  double predator,
  double need,
  List<double> prey,
  List<Genome> genomes,
  Balance b,
) {
  final exposures = [for (var i = 0; i < prey.length; i++) exposure(prey[i], genomes[i], b)];
  final total = sumAscending(exposures);
  final kills = [
    for (var i = 0; i < prey.length; i++) min(prey[i] * b.predMaxShare, b.kPred * predator * exposures[i] / (total + b.predHalf)),
  ];
  return (kills: kills, preyFood: min(need, b.kPreyFood * sumAscending(kills)));
}
