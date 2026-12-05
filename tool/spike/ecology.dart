// THROWAWAY SPIKE (phase 1): the ecological core of the systems spec, small
// enough to read in one sitting. It implements rules FOOD-1, FOOD-3, DER-1..6,
// DER-8, COMP-1..4, GROW-1..3 and MIG-1..6 of docs/design/01-systems-spec.md
// with placeholder numbers. Production code is written from the spec in
// phase 5, not copied from here.

import 'placeholders.dart';

/// How terrain reach enters the food split (the spike compares both).
enum ReachModel {
  /// Spec rule: a population must gather need / reach from the stock
  /// (rough terrain makes food cost more to gather).
  gatherCost,

  /// Rejected alternative: a population can take at most reach × stock.
  stockShare,
}

/// What makes a population leave (OI-06 compares both).
enum PushRule {
  /// Spec recommendation: hungry or thermally stressed (1 − fed × fit).
  hungerOrStress,

  /// Approved core wording: hungry only (1 − fed).
  hunger,
}

final class Region {
  Region(this.name, {required this.t, required this.h, required this.f});

  final String name;

  /// Base dials: Temperature −2..+2, Terrain 0..3, Food 1..5.
  final int t;
  final int h;
  final int f;

  /// Food stock, set to capacity when the world is built.
  double stock = 0;

  /// This tick's water level of the food split (COMP-2): food per unit of
  /// weight a newcomer would get. Infinite when every claim was met.
  double level = double.infinity;

  /// This tick's gatherable food nobody claimed (0 when claims exceeded it).
  double spare = 0;

  double capacity(Placeholders k) => k.kCap * f;
}

final class Route {
  Route(this.a, this.b, {required this.cost, this.open = true});

  final int a;
  final int b;
  final int cost;
  bool open;

  int? other(int region) => region == a ? b : (region == b ? a : null);
}

final class Species {
  Species(
    this.id,
    this.name, {
    this.heat = 0,
    this.cold = 0,
    this.mobility = 0,
    this.efficiency = 0,
    this.strength = 0,
    this.intelligence = 0,
  });

  /// Stable index: the canonical order for every tie and every sum.
  final int id;
  final String name;
  final int heat;
  final int cold;
  final int mobility;
  final int efficiency;
  final int strength;
  final int intelligence;

  int get totalLevels =>
      heat + cold + mobility + efficiency + strength + intelligence;

  /// The same genes under another index (for the relabel check).
  Species relabel(int newId) => Species(
    newId,
    name,
    heat: heat,
    cold: cold,
    mobility: mobility,
    efficiency: efficiency,
    strength: strength,
    intelligence: intelligence,
  );
}

/// Why a population changed in one tick (the spike's cause tags).
final class Breakdown {
  double births = 0;
  double natural = 0;
  double heat = 0;
  double cold = 0;
  double starvation = 0;
  double migrationOut = 0;
  double migrationIn = 0;
  double transitLoss = 0;
  double dwindled = 0;

  double get net =>
      births -
      natural -
      heat -
      cold -
      starvation -
      migrationOut +
      migrationIn -
      dwindled;
}

/// Per unit values derived at the start of a tick (spec DER-1..6, DER-8).
final class Derived {
  Derived({
    required this.stressHeat,
    required this.stressCold,
    required this.fit,
    required this.reach,
    required this.upkeep,
    required this.need,
    required this.weight,
  });

  final double stressHeat;
  final double stressCold;
  final double fit;
  final double reach;
  final double upkeep;
  final double need;
  final double weight;

  double get stress => stressHeat + stressCold;
}

final class Population {
  Population(this.species, this.region, this.size);

  final Species species;
  final int region;
  double size;

  // This tick's values, kept for migration and the trace.
  double sigma = 1;
  Derived? derived;
  Breakdown breakdown = Breakdown();

  /// Realized net growth per unit this tick (births − deaths) / start size.
  double rate = 0;
}

/// One step's food and population books, checked every tick.
final class Ledger {
  double regrowth = 0;
  double gathered = 0;
  double stockBefore = 0;
  double stockAfter = 0;
  double popBefore = 0;
  double popAfter = 0;
  double births = 0;
  double deaths = 0;
  double transitLoss = 0;
  double migrated = 0;
}

final class World {
  World({
    required this.regions,
    required this.routes,
    required this.k,
    this.reachModel = ReachModel.gatherCost,
    this.pushRule = PushRule.hungerOrStress,
  }) {
    for (final r in regions) {
      r.stock = r.capacity(k);
    }
  }

  final List<Region> regions;
  final List<Route> routes;
  final Placeholders k;
  final ReachModel reachModel;
  final PushRule pushRule;
  final List<Population> populations = [];

  /// Global climate G, −2..+2 (in production it is derived from active
  /// climate events; the spike sets it directly to script scenario b).
  int globalClimate = 0;
  int tick = 0;

  void place(Species s, int region, double size) =>
      populations.add(Population(s, region, size));

  Iterable<Population> inRegion(int r) =>
      populations.where((p) => p.region == r);

  Population? find(Species s, int r) => populations
      .where((p) => p.region == r && p.species.id == s.id)
      .firstOrNull;

  double totalOf(Species s) => populations
      .where((p) => p.species.id == s.id)
      .fold(0.0, (sum, p) => sum + p.size);

  int tEff(Region r) =>
      (r.t + globalClimate).clamp(-k.tEffLimit, k.tEffLimit).toInt();

  Derived derive(Species s, Region r, double size) {
    final t = tEff(r);
    final stressHeat = (t - s.heat).clamp(0, 99).toDouble();
    final stressCold = (-t - s.cold).clamp(0, 99).toDouble();
    final fit = (1 - k.kT * (stressHeat + stressCold)).clamp(k.fitMin, 1.0);
    final reach =
        (1 - k.kH * (r.h - s.mobility).clamp(0, 99) + k.kInt * s.intelligence)
            .clamp(k.reachMin, 1.0);
    final upkeep =
        k.u0 * (1 + k.kUp * s.totalLevels) / (1 + k.kEff * s.efficiency);
    final need = size * upkeep;
    final weight = size * fit * (1 + k.kStr * s.strength);
    return Derived(
      stressHeat: stressHeat,
      stressCold: stressCold,
      fit: fit,
      reach: reach,
      upkeep: upkeep,
      need: need,
      weight: weight,
    );
  }

  /// FOOD-3: logistic regrowth with a floor, so an empty region recovers.
  double regrowth(Region r) {
    final cap = r.capacity(k);
    final x = cap == 0 ? 0.0 : r.stock / cap;
    final g = k.regrowFloor + (1 - k.regrowFloor) * 4 * x * (1 - x);
    return k.kRegrow * r.f * g;
  }

  /// COMP-2: weighted split capped by each claim, leftovers re-shared in the
  /// same proportions (water-filling). Returns the allocations and the water
  /// level (infinite when every claim was met). The sort is a total order
  /// that reaches the index only for identical entries, so the answer never
  /// depends on which species has the lower index.
  static ({List<double> got, double level}) split(
    double available,
    List<double> caps,
    List<double> weights,
  ) {
    final n = caps.length;
    final out = List<double>.filled(n, 0);
    final totalCap = caps.fold(0.0, (a, b) => a + b);
    if (totalCap <= available) {
      for (var i = 0; i < n; i++) {
        out[i] = caps[i];
      }
      return (got: out, level: double.infinity);
    }
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) {
        final ra = weights[a] == 0 ? double.infinity : caps[a] / weights[a];
        final rb = weights[b] == 0 ? double.infinity : caps[b] / weights[b];
        // Total order that never looks at the index unless the two entries
        // are identical anyway: ratio, then claim, then weight.
        var c = ra.compareTo(rb);
        if (c == 0) c = caps[a].compareTo(caps[b]);
        if (c == 0) c = weights[a].compareTo(weights[b]);
        return c != 0 ? c : a.compareTo(b);
      });
    var remaining = available;
    var weightLeft = order.fold(0.0, (a, i) => a + weights[i]);
    var level = double.infinity;
    for (var j = 0; j < n; j++) {
      final i = order[j];
      if (weightLeft <= 0) break;
      final fair = remaining * weights[i] / weightLeft;
      if (caps[i] <= fair) {
        out[i] = caps[i];
        remaining -= caps[i];
        weightLeft -= weights[i];
      } else {
        level = remaining / weightLeft;
        for (var m = j; m < n; m++) {
          final idx = order[m];
          out[idx] = remaining * weights[idx] / weightLeft;
        }
        break;
      }
    }
    return (got: out, level: level);
  }

  /// One tick of the ecological core. Returns the books for checking.
  Ledger step() {
    final ledger = Ledger();
    // Canonical order: region, then species index (a total order).
    populations.sort((a, b) {
      final c = a.region.compareTo(b.region);
      return c != 0 ? c : a.species.id.compareTo(b.species.id);
    });
    ledger.popBefore = populations.fold(0.0, (s, p) => s + p.size);
    ledger.stockBefore = regions.fold(0.0, (s, r) => s + r.stock);

    // DER: everything below reads these start-of-tick values.
    for (final p in populations) {
      p.derived = derive(p.species, regions[p.region], p.size);
      p.breakdown = Breakdown();
    }

    // FOOD-3, then COMP: regrow, split, consume.
    for (var ri = 0; ri < regions.length; ri++) {
      final r = regions[ri];
      final grown = regrowth(r);
      final cap = r.capacity(k);
      final before = r.stock;
      r.stock = (r.stock + grown).clamp(0.0, cap);
      ledger.regrowth += r.stock - before;
      r.level = double.infinity;
      r.spare = k.gatherShare * r.stock;

      final local = inRegion(ri).toList();
      if (local.isEmpty) continue;
      final caps = <double>[];
      final weights = <double>[];
      for (final p in local) {
        final d = p.derived!;
        switch (reachModel) {
          case ReachModel.gatherCost:
            caps.add(d.need / d.reach);
          case ReachModel.stockShare:
            final reachable = d.reach * k.gatherShare * r.stock;
            caps.add(d.need < reachable ? d.need : reachable);
        }
        weights.add(d.weight);
      }
      // COMP-1: only a share of the standing stock can be gathered per tick.
      final available = k.gatherShare * r.stock;
      final result = split(available, caps, weights);
      r.level = result.level;
      var taken = 0.0;
      for (var i = 0; i < local.length; i++) {
        final p = local[i];
        final d = p.derived!;
        final got = result.got[i];
        final usable = reachModel == ReachModel.gatherCost
            ? got * d.reach
            : got;
        p.sigma = d.need == 0 ? 1 : (usable / d.need).clamp(0.0, 1.0);
        taken += got;
      }
      // COMP-4: one subtraction of the total, not one per population.
      r.stock -= taken;
      ledger.gathered += taken;
      final left = available - taken;
      r.spare = r.level == double.infinity && left > 0 ? left : 0;
      if (r.stock < 0) r.stock = 0;
    }

    // GROW: births and deaths from start-of-tick size, one update each.
    for (final p in populations) {
      final d = p.derived!;
      final b = p.breakdown;
      final size = p.size;
      b.births = size * k.kBirth * p.sigma * d.fit;
      b.natural = size * k.kNatural;
      b.heat = size * k.kStress * d.stressHeat;
      b.cold = size * k.kStress * d.stressCold;
      b.starvation = size * k.kStarve * (1 - p.sigma);
      final deaths = b.natural + b.heat + b.cold + b.starvation;
      if (deaths > size) {
        final scale = size / deaths;
        b.natural *= scale;
        b.heat *= scale;
        b.cold *= scale;
        b.starvation *= scale;
      }
      final dead = b.natural + b.heat + b.cold + b.starvation;
      p.size = size + b.births - dead;
      p.rate = size == 0 ? 0 : (b.births - dead) / size;
      ledger.births += b.births;
      ledger.deaths += dead;
    }

    // MIG: plan every flow from the post-growth state, then apply all.
    _migrate(ledger);

    // MIG-6: remove populations below P_MIN, unless migrants arrived this
    // tick (a colony being founded by a steady trickle).
    populations.removeWhere((p) {
      if (p.size < k.pMin && p.breakdown.migrationIn == 0) {
        p.breakdown.dwindled += p.size;
        ledger.deaths += p.size;
        return true;
      }
      return false;
    });

    ledger.popAfter = populations.fold(0.0, (s, p) => s + p.size);
    ledger.stockAfter = regions.fold(0.0, (s, r) => s + r.stock);
    tick++;
    _checkBooks(ledger);
    return ledger;
  }

  /// MIG-2: the net growth per unit a member of [s] gets, or would get, in
  /// region [r] this tick. Residents: what they actually got. Newcomers: the
  /// same rules for one unit, fed from the region's water level, or from the
  /// food nobody claimed when every claim was met.
  double rateFor(Species s, int r) {
    final resident = find(s, r);
    if (resident != null && resident.derived != null) return resident.rate;
    final region = regions[r];
    final d = derive(s, region, 1);
    final perUnit = region.level == double.infinity
        ? region.spare * d.reach / d.upkeep
        : region.level * d.weight * d.reach / d.upkeep;
    final fed = perUnit >= 1 ? 1.0 : perUnit;
    return k.kBirth * fed * d.fit -
        k.kNatural -
        k.kStress * d.stress -
        k.kStarve * (1 - fed);
  }

  void _migrate(Ledger ledger) {
    final flows = <({Population from, int to, double sent, double arrive})>[];
    for (final p in populations) {
      final d = p.derived!;
      // MIG-1: what pushes a population to leave.
      final push = switch (pushRule) {
        PushRule.hungerOrStress => 1 - p.sigma * d.fit,
        PushRule.hunger => 1 - p.sigma,
      };
      if (push <= 0 || p.size <= 0) continue;
      final here = p.rate;
      final options = <({int to, double gain, double survive})>[];
      for (final route in routes) {
        if (!route.open) continue;
        final to = route.other(p.region);
        if (to == null) continue;
        // MIG-3: the gap is in growth, as a share of the maximum birth rate.
        final gain = (rateFor(p.species, to) - here) / k.kBirth - k.migMargin;
        if (gain <= 0) continue;
        final costEff = (route.cost + regions[to].h - p.species.mobility).clamp(
          0,
          99,
        );
        options.add((
          to: to,
          gain: gain,
          survive: 1 / (1 + k.kTransit * costEff),
        ));
      }
      if (options.isEmpty) continue;
      // Flow grows with push, mobility and the growth gap, so it fades as
      // regions even out.
      final base = k.kMig * push * (1 + k.kMob * p.species.mobility);
      final totalGain = options.fold(0.0, (s, o) => s + o.gain);
      final rate = base * totalGain;
      final scale = rate > k.migMaxShare ? k.migMaxShare / rate : 1.0;
      for (final o in options) {
        var sent = p.size * base * o.gain * scale;
        if (find(p.species, o.to) == null) {
          final dest = regions[o.to];
          // MIG-3: never send more founders than the unclaimed food there
          // can feed (when every claim there was met).
          if (dest.level == double.infinity) {
            final dd = derive(p.species, dest, 1);
            final room = dest.spare * dd.reach / dd.upkeep;
            if (sent > room) sent = room;
          }
          // MIG-4: too few migrants, or a place where they would still
          // decline, founds nothing: they stay home.
          if (sent < k.pFound || rateFor(p.species, o.to) <= 0) continue;
        }
        flows.add((from: p, to: o.to, sent: sent, arrive: sent * o.survive));
      }
    }
    for (final f in flows) {
      f.from.size -= f.sent;
      f.from.breakdown.migrationOut += f.sent;
      ledger.transitLoss += f.sent - f.arrive;
      ledger.migrated += f.sent;
      var target = find(f.from.species, f.to);
      if (target == null) {
        target = Population(f.from.species, f.to, 0);
        populations.add(target);
      }
      target.size += f.arrive;
      target.breakdown.migrationIn += f.arrive;
      f.from.breakdown.transitLoss += f.sent - f.arrive;
    }
  }

  void _checkBooks(Ledger l) {
    const eps = 1e-6;
    final food = l.stockBefore + l.regrowth - l.gathered - l.stockAfter;
    final pop = l.popBefore + l.births - l.deaths - l.transitLoss - l.popAfter;
    if (food.abs() > eps || pop.abs() > eps) {
      throw StateError(
        'Books do not balance at tick $tick: '
        'food $food, population $pop',
      );
    }
  }

  /// A fingerprint of the whole state, for the determinism check.
  String fingerprint() {
    final parts = <String>[
      for (final r in regions) r.stock.toString(),
      for (final p in populations) '${p.region}:${p.species.id}:${p.size}',
    ];
    return parts.join('|');
  }

  /// Largest relative difference in any population or stock against
  /// [other], matching populations by species name (relabel check).
  double maxRelativeDifference(World other) {
    var worst = 0.0;
    void compare(double a, double b) {
      final scale = a.abs() > b.abs() ? a.abs() : b.abs();
      if (scale == 0) return;
      final d = (a - b).abs() / scale;
      if (d > worst) worst = d;
    }

    for (var i = 0; i < regions.length; i++) {
      compare(regions[i].stock, other.regions[i].stock);
    }
    for (final p in populations) {
      final q = other.populations
          .where(
            (q) => q.region == p.region && q.species.name == p.species.name,
          )
          .firstOrNull;
      compare(p.size, q?.size ?? 0);
    }
    return worst;
  }

  /// The state keyed by species name instead of index (for the relabel
  /// check: the same species under another index must get the same bits).
  String fingerprintByName() {
    final parts = <String>[
      for (final r in regions) r.stock.toString(),
      for (final p in populations) '${p.region}:${p.species.name}:${p.size}',
    ]..sort();
    return parts.join('|');
  }
}
