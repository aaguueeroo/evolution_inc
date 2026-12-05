// THROWAWAY SPIKE (phase 1): the ecological core of the systems spec, small
// enough to read in one sitting. It implements rules FOOD-1, FOOD-3, DER-1..6,
// DER-8, COMP-1..4, GROW-1..3 and MIG-1..6 of docs/design/01-systems-spec.md with
// placeholder numbers. Production code is written from the spec in phase 5,
// not copied from here.

import 'placeholders.dart';

/// How terrain reach enters the food split (the spike compares both).
enum ReachModel {
  /// Spec rule: a population must gather need / reach from the stock
  /// (rough terrain makes food cost more to gather).
  gatherCost,

  /// Rejected alternative: a population can take at most reach × stock.
  stockShare,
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

  /// Stable id: the canonical order for every tie and every sum.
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

/// Per population values derived at the start of a tick (spec DER-1..6, DER-8).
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

  // Last tick's values, kept for the trace.
  double sigma = 1;
  Derived? derived;
  Breakdown breakdown = Breakdown();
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
}

final class World {
  World({
    required this.regions,
    required this.routes,
    required this.k,
    this.reachModel = ReachModel.gatherCost,
  }) {
    for (final r in regions) {
      r.stock = r.capacity(k);
    }
  }

  final List<Region> regions;
  final List<Route> routes;
  final Placeholders k;
  final ReachModel reachModel;
  final List<Population> populations = [];

  /// Global climate G, −2..+2 (in production it is derived from active
  /// climate events; the spike sets it directly to script scenario b).
  int globalClimate = 0;
  int tick = 0;

  void place(Species s, int region, double size) =>
      populations.add(Population(s, region, size));

  Iterable<Population> inRegion(int r) =>
      populations.where((p) => p.region == r);

  double totalOf(Species s) => populations
      .where((p) => p.species.id == s.id)
      .fold(0.0, (sum, p) => sum + p.size);

  int settledRegionsOf(Species s) => populations
      .where((p) => p.species.id == s.id && p.size >= k.pColony)
      .length;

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
  /// same proportions (water-filling). The answer is unique, so the order
  /// populations are stored in cannot change it.
  static List<double> split(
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
      return out;
    }
    // Canonical order: by claim per weight, then by index (= species id).
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) {
        final ra = weights[a] == 0 ? double.infinity : caps[a] / weights[a];
        final rb = weights[b] == 0 ? double.infinity : caps[b] / weights[b];
        final c = ra.compareTo(rb);
        return c != 0 ? c : a.compareTo(b);
      });
    var remaining = available;
    var weightLeft = order.fold(0.0, (a, i) => a + weights[i]);
    for (var j = 0; j < n; j++) {
      final i = order[j];
      if (weightLeft <= 0) break;
      final fair = remaining * weights[i] / weightLeft;
      if (caps[i] <= fair) {
        out[i] = caps[i];
        remaining -= caps[i];
        weightLeft -= weights[i];
      } else {
        for (var m = j; m < n; m++) {
          final idx = order[m];
          out[idx] = remaining * weights[idx] / weightLeft;
        }
        break;
      }
    }
    return out;
  }

  /// One tick of the ecological core. Returns the books for checking.
  Ledger step() {
    final ledger = Ledger();
    // Canonical order: region, then species id. Storage order never matters.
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
      final got = split(k.gatherShare * r.stock, caps, weights);
      for (var i = 0; i < local.length; i++) {
        final p = local[i];
        final d = p.derived!;
        final usable = reachModel == ReachModel.gatherCost
            ? got[i] * d.reach
            : got[i];
        p.sigma = d.need == 0 ? 1 : (usable / d.need).clamp(0.0, 1.0);
        r.stock -= got[i];
        ledger.gathered += got[i];
      }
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
      p.size = size + b.births - (b.natural + b.heat + b.cold + b.starvation);
      ledger.births += b.births;
      ledger.deaths += b.natural + b.heat + b.cold + b.starvation;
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

  /// MIG-2: how good region [r] looks to species [s] right now.
  double attractiveness(Species s, int r, Map<int, double> demandByRegion) {
    final region = regions[r];
    final d = derive(s, region, 1);
    final demand = demandByRegion[r] ?? 0;
    final gatherable = k.gatherShare * region.stock;
    final free = gatherable + demand == 0
        ? 0.0
        : gatherable / (gatherable + demand);
    return d.fit * d.reach * free;
  }

  void _migrate(Ledger ledger) {
    final demandByRegion = <int, double>{};
    for (final p in populations) {
      final d = p.derived!;
      demandByRegion[p.region] =
          (demandByRegion[p.region] ?? 0) + d.need / d.reach;
    }
    final flows = <({Population from, int to, double sent, double arrive})>[];
    for (final p in populations) {
      // MIG-1: hunger and thermal stress both push (1 − fed × fit).
      final push = 1 - p.sigma * p.derived!.fit;
      if (push <= 0 || p.size <= 0) continue;
      final here = attractiveness(p.species, p.region, demandByRegion);
      final options = <({int to, double gain, double survive})>[];
      for (final route in routes) {
        if (!route.open) continue;
        final to = route.other(p.region);
        if (to == null) continue;
        final there = attractiveness(p.species, to, demandByRegion);
        if (there <= here + k.migMargin) continue;
        final costEff = (route.cost + regions[to].h - p.species.mobility).clamp(
          0,
          99,
        );
        options.add((
          to: to,
          gain: there - here - k.migMargin,
          survive: 1 / (1 + k.kTransit * costEff),
        ));
      }
      if (options.isEmpty) continue;
      // MIG-3: flow grows with hunger, mobility and how much better the
      // neighbor looks, so it fades as regions even out.
      final base = k.kMig * push * (1 + k.kMob * p.species.mobility);
      final totalGain = options.fold(0.0, (s, o) => s + o.gain);
      final rate = base * totalGain;
      final scale = rate > k.migMaxShare ? k.migMaxShare / rate : 1.0;
      for (final o in options) {
        final sent = p.size * base * o.gain * scale;
        final present = populations.any(
          (q) => q.region == o.to && q.species.id == p.species.id,
        );
        // MIG-4: too few migrants to found a colony stay home.
        if (!present && sent < k.pFound) continue;
        flows.add((from: p, to: o.to, sent: sent, arrive: sent * o.survive));
      }
    }
    for (final f in flows) {
      f.from.size -= f.sent;
      f.from.breakdown.migrationOut += f.sent;
      ledger.transitLoss += f.sent - f.arrive;
      var target = populations
          .where((q) => q.region == f.to && q.species.id == f.from.species.id)
          .firstOrNull;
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
}
