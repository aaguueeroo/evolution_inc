// T4–T8: derived values, gather claims, competition, growth and migration
// (spec DER, COMP, GROW, MIG; simultaneity rule §7.2).

import 'dart:math' show max, min;

import '../ids.dart';
import '../math.dart';
import '../rules/derive.dart';
import '../rules/ecology.dart';
import '../rules/rivals.dart';
import '../content/defs.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'system.dart';

/// T4: derived values per population; freezes start-of-tick sizes (DER-1..7,
/// DER-9).
final class DeriveSystem implements TickSystem {
  @override
  String get step => 'T4';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    for (final sp in ctx.state.species) {
      final genome = ctx.genomeOf(sp);
      for (final p in sp.populations) {
        if (p.size <= 0) continue;
        final d = ctx.dials(ctx.state.region(p.region.id));
        final unit = unitValues(genome, sp.origin, d, b);
        final t = PopTick(sp, p, p.size, genome, unit, d)..need = p.size * unit.upkeep;
        t.privateFood = t.need * unit.privateShare;
        ctx.pops[p] = t;
      }
    }
  }
}

/// T5: predation, then gather claims (PRED-1..3, DER-8).
final class PredationAndClaimsSystem implements TickSystem {
  @override
  String get step => 'T5';

  @override
  void run(TickContext ctx) {
    // PRED-1..3: each predator population hunts every other species in its
    // region, from start-of-tick sizes.
    for (final q in ctx.pops.values) {
      if (!(q.species.rival?.predator ?? false)) continue;
      final prey = [
        for (final t in ctx.pops.values)
          if (t.population.region.id == q.population.region.id && t.species.id != q.species.id) t,
      ];
      if (prey.isEmpty) continue;
      final hunt = predation(
        q.sizeAtFreeze,
        q.need,
        [for (final t in prey) t.sizeAtFreeze],
        [for (final t in prey) t.genome],
        ctx.b,
      );
      for (var i = 0; i < prey.length; i++) {
        prey[i].kills += hunt.kills[i];
      }
      q.preyFood = hunt.preyFood;
    }
    for (final t in ctx.pops.values) {
      t.claim = max(0.0, t.need - t.privateFood - t.preyFood) / t.unit.reach;
    }
  }
}

/// T6: competition (COMP-1..5).
final class CompetitionSystem implements TickSystem {
  @override
  String get step => 'T6';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    for (final r in ctx.state.regions) {
      final rt = ctx.regionTick(r.id);
      final local = [
        for (final sp in ctx.state.species)
          if (sp.populationIn(r.id) case final p? when ctx.pops.containsKey(p)) ctx.pops[p]!,
      ];
      rt.available = b.gatherShare * r.stock;
      if (local.isEmpty) {
        rt
          ..level = double.infinity
          ..spare = rt.available
          ..crowding = 0;
        continue;
      }
      final split = waterFill(rt.available, [
        for (final t in local) Claimant(claim: t.claim, weight: t.weight, speciesIndex: t.species.index),
      ]);
      final taken = sumAscending(split.gathered);
      for (var i = 0; i < local.length; i++) {
        final t = local[i]..gathered = split.gathered[i];
        t.takenByOthers = taken - t.gathered;
        t.fed = t.need == 0 ? 1 : clampDouble((t.unit.reach * t.gathered + t.privateFood + t.preyFood) / t.need, 0, 1);
      }
      r.stock -= taken;
      rt
        ..gathered += taken
        ..level = split.level
        ..spare = split.spare;
      final claims = sumAscending(local.map((t) => t.claim));
      rt.crowding = rt.available <= 0 ? b.crowdingCap : min(b.crowdingCap, claims / rt.available);
    }
  }
}

/// T7: growth and decline (GROW-1..3, PRED-4).
final class GrowthSystem implements TickSystem {
  @override
  String get step => 'T7';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    for (final t in ctx.pops.values) {
      final g = t.genome;
      final u = t.unit;
      final p = t.sizeAtFreeze;
      final births = p * b.kBirth * t.fed * u.fit * g.mod(ModifierKey.births);
      final crowding = ctx.regionTick(t.population.region.id).crowding;
      final losses = perTickLosses(ctx.state, t.population.region.id);
      final others = <(CauseKind, double, String?)>[
        (CauseKind.natural, p * b.kNatural, null),
        (CauseKind.heat, p * b.kStress * u.sHeat * g.mod(ModifierKey.stressDeaths), null),
        (CauseKind.cold, p * b.kStress * u.sCold * g.mod(ModifierKey.stressDeaths), null),
        (CauseKind.hunger, p * b.kStarve * (1 - t.fed) * (1 - b.kCoop * g.level(Traits.cooperation)) * g.mod(ModifierKey.starvation), null),
        for (final l in losses) (CauseKind.event, p * l.share(crowding), l.event.value),
      ];
      // PRED-4: kills apply in full; the other channels share what is left.
      final room = max(0.0, p - t.kills);
      final othersTotal = sumAscending(others.map((o) => o.$2));
      final scale = othersTotal > room && othersTotal > 0 ? room / othersTotal : 1.0;
      final deaths = [for (final o in others) (o.$1, o.$2 * scale, o.$3)];
      final deathTotal = sumAscending([t.kills, for (final d in deaths) d.$2]);
      final next = max(0.0, p + births - deathTotal);
      t.rate = p > 0 ? (births - deathTotal) / p : 0;
      ctx.record(t.population, CauseKind.births, births);
      for (final d in deaths) {
        ctx.record(t.population, d.$1, -d.$2, d.$3);
      }
      ctx.record(t.population, CauseKind.predation, -t.kills, _predatorOf(ctx, t));
      // Rounding can leave a sliver below zero; the clamp's difference is
      // booked as natural death so the books still add up.
      final booked = p + births - deathTotal;
      if (next != booked) ctx.record(t.population, CauseKind.natural, next - booked);
      t.population.size = next;
    }
  }

  static String? _predatorOf(TickContext ctx, PopTick t) {
    for (final sp in ctx.state.species) {
      if (sp.rival?.predator ?? false) return sp.id.value;
    }
    return null;
  }
}

/// T8: migration and clean-up (MIG-1..7).
final class MigrationSystem implements TickSystem {
  @override
  String get step => 'T8';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    final s = ctx.state;
    final flows = <_Flow>[];
    for (final t in ctx.pops.values.toList()) {
      final p = t.population;
      if (p.size <= 0) continue;
      final push = 1 - t.fed * t.unit.fit;
      if (push <= 0) continue;
      final sp = t.species;
      final ability = sp.origin?.ability;
      final sporeRate = ability is SporesAbility ? ability.sporeRate : 0.0;
      final mobility = t.genome.level(Traits.mobility);
      final options = <(MigrationPath, double gap, double rate)>[];
      for (final path in destinations(s, p.region.id, spores: sporeRate > 0)) {
        final rate = _rateAt(ctx, sp, t.genome, path.region);
        final gap = (rate - t.rate) / b.kBirth - b.migMargin;
        if (gap > 0) options.add((path, gap, rate));
      }
      if (options.isEmpty) continue;
      final base = b.kMig * push * (1 + b.kMob * mobility) * t.genome.mod(ModifierKey.migration);
      final raw = [for (final o in options) p.size * base * o.$2 * (o.$1.spore ? sporeRate : 1)];
      final total = sumAscending(raw);
      final scale = total > b.migMaxShare * p.size ? b.migMaxShare * p.size / total : 1.0;
      for (var i = 0; i < options.length; i++) {
        final (path, _, rate) = options[i];
        var sent = raw[i] * scale;
        final dest = s.region(path.region);
        if (sp.populationIn(path.region) == null) {
          final rt = ctx.regionTick(path.region);
          if (rt.level == double.infinity) {
            final v = unitValues(t.genome, sp.origin, ctx.dials(dest), b);
            sent = min(sent, v.reach * rt.spare / v.upkeep);
          }
          // MIG-4: found only where migrants would grow, and not as dust.
          if (sent < b.pFound || rate <= 0) continue;
        }
        final costEff = max(0, path.cost + ctx.dials(dest).terrain - mobility);
        final arrive = sent / (1 + b.kTransit * costEff * t.genome.mod(ModifierKey.transitLoss));
        flows.add(_Flow(t, dest, sent, arrive));
      }
    }
    // MIG-6: apply every flow together.
    for (final f in flows) {
      final src = f.from.population;
      src.size -= f.sent;
      ctx.record(src, CauseKind.migrationOut, -f.arrive, f.to.id.value);
      ctx.record(src, CauseKind.transit, f.arrive - f.sent);
      final sp = f.from.species;
      final existing = sp.populationIn(f.to.id);
      final dest = existing ?? sp.addPopulation(f.to.def, 0);
      ctx.change(dest, CauseKind.migrationIn, f.arrive, src.region.id.value);
      if (existing == null) founded(dest);
      ctx.received[dest] = (ctx.received[dest] ?? 0) + f.arrive;
    }
    for (final sp in s.species) {
      for (final p in sp.populations.toList()) {
        if (p.size < b.pMin && (ctx.received[p] ?? 0) == 0) {
          ctx.change(p, CauseKind.dwindled, -p.size);
          sp.populations.remove(p);
          ctx.removed.add(p);
          if (p.settled) ctx.emit(RegionLost(p.region.id, sp.id, _drainCauses(p)));
        }
      }
      // RIV-5: a rival with no population left is extinct for good.
      if (!sp.isPlayer && sp.populations.isEmpty) {
        final slot = s.rivals[sp.index - 1];
        if (slot.status == RivalStatus.present) {
          slot.status = RivalStatus.extinct;
          sp.progress.clear();
          ctx.emit(SpeciesExtinct(sp.id));
        }
      }
      // MIG-7: settled the first time a population reaches P_COLONY.
      for (final p in sp.populations) {
        if (p.settled || p.size < b.pColony) continue;
        p.settled = true;
        final first = sp.isPlayer && s.player.regionsEverSettled.add(p.region.id);
        ctx.emit(RegionSettled(p.region.id, sp.id, firstTimeForPlayer: first));
        if (first && b.epColony > 0) {
          ctx.emit(s.player.addPickup(PickupKind.newRegion, p.region.id, b.epColony, tick: ctx.tick, ttlTicks: b.pickupTtlTicks));
        }
      }
    }
  }

  /// MIG-2: the growth one unit of [sp] gets in [region]: the residents'
  /// realized rate, or a newcomer's estimate.
  static double _rateAt(TickContext ctx, SpeciesState sp, Genome genome, RegionId region) {
    final resident = sp.populationIn(region);
    if (resident != null) return ctx.pops[resident]?.rate ?? 0;
    final b = ctx.b;
    final s = ctx.state;
    final rs = s.region(region);
    final rt = ctx.regionTick(region);
    final d = ctx.dials(rs);
    return newcomerRate(
      genome,
      unitValues(genome, sp.origin, d, b),
      Destination(
        dials: d,
        level: rt.level,
        spare: rt.spare,
        crowding: rt.crowding,
        losses: perTickLosses(s, region),
        predation: (e1) => _predationOnNewcomer(ctx, sp, region, e1),
      ),
      b,
    );
  }

  /// MIG-2's `pred1`: PRED-2 for one newcomer unit with exposure [e1].
  static double _predationOnNewcomer(TickContext ctx, SpeciesState newcomer, RegionId region, double e1) {
    final b = ctx.b;
    var total = 0.0;
    for (final q in ctx.state.species) {
      if (!(q.rival?.predator ?? false) || q.id == newcomer.id) continue;
      final qp = q.populationIn(region);
      final qt = qp == null ? null : ctx.pops[qp];
      if (qt == null) continue;
      final others = [
        for (final sp in ctx.state.species)
          if (sp.id != q.id)
            if (sp.populationIn(region) case final p? when ctx.pops.containsKey(p))
              exposure(ctx.pops[p]!.sizeAtFreeze, ctx.pops[p]!.genome, b),
      ];
      total += min(b.predMaxShare, b.kPred * qt.sizeAtFreeze * e1 / (sumAscending(others) + b.predHalf));
    }
    return total;
  }

  static List<Cause> _drainCauses(Population p) {
    final keys = p.pending.keys.toList()..sort();
    final causes = [for (final k in keys) causeFromKey(k, p.pending[k]!)];
    p.pending.clear();
    return causes;
  }
}

final class _Flow {
  const _Flow(this.from, this.to, this.sent, this.arrive);

  final PopTick from;
  final RegionState to;
  final double sent;
  final double arrive;
}

/// CAUSE-2: a population's creation is its first report's baseline (creation
/// is reported by RegionSettled, RivalArrived or LifePlaced), so the amount it
/// was created with is in the tick's books but not pending for a report.
void founded(Population p) {
  p
    ..reportedSize = p.size
    ..pending.clear();
}
