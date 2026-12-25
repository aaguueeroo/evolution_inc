// Gather claims, COMP-2 water filling, crowding, per-tick event losses and
// MIG-2's growth for one newcomer: pure functions shared by the tick systems
// and gene previews.

import 'dart:math' show max, min;

import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../state/run_state.dart';
import 'derive.dart';
import 'environment.dart';

/// DER-8: what a population asks of the stock for the food it needs beyond its
/// [private] food and its [prey].
double gatherClaim(double need, {required double private, required double prey, required double reach}) =>
    max(0.0, need - private - prey) / reach;

/// One claimant of COMP-2.
final class Claimant {
  const Claimant({required this.claim, required this.weight, required this.speciesIndex});

  final double claim;
  final double weight;
  final int speciesIndex;
}

/// COMP-2's result: what each claimant gets, the water level λ and the
/// unclaimed food.
final class Split {
  const Split(this.gathered, this.level, this.spare);

  final List<double> gathered;
  final double level;
  final double spare;
}

/// COMP-2: split [available] by weight, each capped by its claim. The result
/// is unique, so the order claimants are given in never changes it.
Split waterFill(double available, List<Claimant> cs) {
  final n = cs.length;
  final out = List<double>.filled(n, 0);
  final totalClaim = sumAscending(cs.map((c) => c.claim));
  if (totalClaim <= available) {
    for (var i = 0; i < n; i++) {
      out[i] = cs[i].claim;
    }
    return Split(out, double.infinity, available - totalClaim);
  }
  // Total order: claim per weight, claim, weight, then species index (§7.2).
  double ratio(Claimant c) => c.weight > 0 ? c.claim / c.weight : double.infinity;
  final order = List<int>.generate(n, (i) => i)
    ..sort((a, b) {
      final x = cs[a], y = cs[b];
      var r = ratio(x).compareTo(ratio(y));
      if (r == 0) r = x.claim.compareTo(y.claim);
      if (r == 0) r = x.weight.compareTo(y.weight);
      return r != 0 ? r : x.speciesIndex.compareTo(y.speciesIndex);
    });
  var remaining = available;
  var weightLeft = sumAscending(cs.map((c) => c.weight));
  var level = double.infinity;
  for (var j = 0; j < n; j++) {
    final i = order[j];
    if (weightLeft <= 0) break;
    final fair = remaining * cs[i].weight / weightLeft;
    if (cs[i].claim <= fair) {
      out[i] = cs[i].claim;
      remaining -= cs[i].claim;
      weightLeft -= cs[i].weight;
    } else {
      level = remaining / weightLeft;
      for (var m = j; m < n; m++) {
        out[order[m]] = level * cs[order[m]].weight;
      }
      break;
    }
  }
  return Split(out, level, 0);
}

/// A per-tick population loss active on a region (EVT-1, GROW-2).
final class PerTickLoss {
  const PerTickLoss(this.event, this.fraction, {required this.crowdingScaled});

  final EventId event;
  final double fraction;
  final bool crowdingScaled;

  double share(double crowding) => crowdingScaled ? fraction * crowding : fraction;
}

/// The per-tick losses on [region] now, or with [events] in force instead of
/// the active ones ([eventsDuring]).
List<PerTickLoss> perTickLosses(RunState s, RegionId region, {Iterable<EventInstance>? events}) => [
      for (final e in events ?? activeEvents(s))
        if (e.target.hits(region))
          for (final x in e.def.effects)
            if (x is PopulationLossEffect && x.perTick) PerTickLoss(e.def.id, x.fraction, crowdingScaled: x.crowdingScaled),
    ];

/// COMP-5: how many times over the [claims] of a region ask for its
/// [available] food.
double crowdingRatio(double claims, double available, Balance b) =>
    available <= 0 ? b.crowdingCap : min(b.crowdingCap, claims / available);

/// PRED-1: a population's exposure to the predator.
double exposure(double size, Genome g, Balance b) =>
    size * g.mod(ModifierKey.predationLoss) / (1 + b.kDef * g.level(Traits.strength));

/// MIG-2's `pred1`: PRED-2 for one newcomer unit with exposure [e1], beside
/// prey whose exposures add up to [others], hunted by [predators].
double newcomerKills(double predators, double e1, double others, Balance b) =>
    min(b.predMaxShare, b.kPred * predators * e1 / (others + b.predHalf));

/// What MIG-2 needs to know about the destination region.
final class Destination {
  const Destination({
    required this.dials,
    required this.level,
    required this.spare,
    required this.crowding,
    required this.losses,
    required this.predation,
  });

  final EffectiveDials dials;
  final double level;
  final double spare;
  final double crowding;
  final List<PerTickLoss> losses;

  /// PRED-2 for one unit of the newcomer, given its exposure per unit.
  final double Function(double exposurePerUnit) predation;
}

/// MIG-2: the net growth per tick one unit of a species would get in a region
/// where it has no population.
double newcomerRate(Genome g, UnitValues v, Destination d, Balance b) {
  final double fed;
  if (d.level == double.infinity) {
    fed = min(1.0, (v.reach * d.spare + v.upkeep * v.privateShare) / v.upkeep);
  } else {
    fed = min(1.0, (v.reach * d.level * v.weightPerUnit + v.upkeep * v.privateShare) / v.upkeep);
  }
  final pred1 = d.predation(g.mod(ModifierKey.predationLoss) / (1 + b.kDef * g.level(Traits.strength)));
  final event1 = sumAscending(d.losses.map((l) => l.share(d.crowding)));
  return b.kBirth * fed * v.fit * g.mod(ModifierKey.births) -
      b.kNatural -
      b.kStress * v.stress * g.mod(ModifierKey.stressDeaths) -
      b.kStarve * (1 - fed) * (1 - b.kCoop * g.level(Traits.cooperation)) * g.mod(ModifierKey.starvation) -
      pred1 -
      event1;
}

/// A migration destination by its best path (MIG-3).
final class MigrationPath {
  const MigrationPath(this.region, this.cost, {required this.spore});

  final RegionId region;

  /// Route cost, or the two routes' summed cost for a two-step spore path.
  final int cost;
  final bool spore;
}

/// MIG-3's destinations from [from]: neighbors over open routes; with spores,
/// also over closed routes and two routes away. Each region once, by its best
/// path; ties by content order of the first route.
List<MigrationPath> destinations(RunState s, RegionId from, {required bool spores}) {
  final best = <RegionId, MigrationPath>{};
  for (final r in s.routes) {
    final o = r.def.other(from);
    if (o != null && routeOpen(s, r)) best.putIfAbsent(o, () => MigrationPath(o, r.def.cost, spore: false));
  }
  if (spores) {
    for (final r in s.routes) {
      final o = r.def.other(from);
      if (o != null) best.putIfAbsent(o, () => MigrationPath(o, r.def.cost, spore: true));
    }
    final twoStep = <RegionId, int>{};
    for (final r1 in s.routes) {
      final mid = r1.def.other(from);
      if (mid == null) continue;
      for (final r2 in s.routes) {
        if (identical(r1, r2)) continue;
        final o = r2.def.other(mid);
        if (o == null || o == from || best.containsKey(o)) continue;
        final cost = r1.def.cost + r2.def.cost;
        if (!twoStep.containsKey(o) || cost < twoStep[o]!) twoStep[o] = cost;
      }
    }
    for (final e in twoStep.entries) {
      best[e.key] = MigrationPath(e.key, e.value, spore: true);
    }
  }
  final regionIndex = {for (final r in s.regions) r.id: r.def.index};
  return best.values.toList()..sort((a, b) => regionIndex[a.region]!.compareTo(regionIndex[b.region]!));
}
