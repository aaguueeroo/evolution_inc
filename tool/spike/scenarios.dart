// THROWAWAY SPIKE (phase 1): three scripted scenarios plus checks.
// Placeholder numbers only (see placeholders.dart).

import 'dart:io';

import 'ecology.dart';
import 'placeholders.dart';

const _k = Placeholders();

String _f(double v, [int w = 6]) => v.toStringAsFixed(1).padLeft(w);
String _pct(double v) => '${(v * 100).toStringAsFixed(0)}%'.padLeft(4);

void _line([String s = '']) => stdout.writeln(s);

/// One trace row per population: size, food received, fit, reach and the
/// causes of this tick's change.
void _row(World w, Population p) {
  final b = p.breakdown;
  final d = p.derived;
  if (d == null) {
    _line(
      '    ${p.species.name.padRight(8)} @${w.regions[p.region].name.padRight(7)}'
      ' P=${_f(p.size)}  (arrived this tick)',
    );
    return;
  }
  final causes = <String>[
    if (b.births > 0.05) '+${b.births.toStringAsFixed(1)} births',
    if (b.starvation > 0.05) '-${b.starvation.toStringAsFixed(1)} hunger',
    if (b.cold > 0.05) '-${b.cold.toStringAsFixed(1)} cold',
    if (b.heat > 0.05) '-${b.heat.toStringAsFixed(1)} heat',
    if (b.natural > 0.05) '-${b.natural.toStringAsFixed(1)} natural',
    if (b.migrationOut > 0.05) '-${b.migrationOut.toStringAsFixed(1)} left',
    if (b.migrationIn > 0.05) '+${b.migrationIn.toStringAsFixed(1)} arrived',
    if (b.transitLoss > 0.05)
      '(${b.transitLoss.toStringAsFixed(1)} lost en route)',
  ];
  _line(
    '    ${p.species.name.padRight(8)} @${w.regions[p.region].name.padRight(7)}'
    ' P=${_f(p.size)}  fed ${_pct(p.sigma)}  fit ${_pct(d.fit)}'
    '  reach ${_pct(d.reach)}  | ${causes.join(', ')}',
  );
}

void _regionRow(World w, int ri) {
  final r = w.regions[ri];
  _line(
    '  ${r.name.padRight(7)} T${w.tEff(r) >= 0 ? '+' : ''}${w.tEff(r)} '
    'H${r.h} F${r.f}  stock ${_f(r.stock)} / ${_f(r.capacity(w.k), 0)}',
  );
}

void _snapshot(World w, {bool regions = true}) {
  _line('t=${w.tick}');
  for (var ri = 0; ri < w.regions.length; ri++) {
    if (regions) _regionRow(w, ri);
    for (final p in w.inRegion(ri)) {
      _row(w, p);
    }
  }
}

/// (a) Growth → competition → crash.
///
/// Two species start small in a rich basin. Grazer is plain; Hardy has
/// Strength 1 and Efficiency 1 (more upkeep, bigger share, lower need).
/// The stock is a buffer: both boom on it, overshoot what regrowth can
/// carry, drain it, and crash. Afterwards the stronger, leaner species
/// keeps more of a smaller pie.
World scenarioA({
  ReachModel model = ReachModel.gatherCost,
  bool swapIds = false,
}) {
  final w = World(
    regions: [
      Region('Basin', t: 0, h: 0, f: 5),
      Region('Ridge', t: 0, h: 1, f: 2),
    ],
    routes: [Route(0, 1, cost: 1)],
    k: _k,
    reachModel: model,
  );
  final grazer = Species(swapIds ? 2 : 1, 'Grazer');
  final hardy = Species(swapIds ? 1 : 2, 'Hardy', strength: 1, efficiency: 1);
  w.place(grazer, 0, 5);
  w.place(hardy, 0, 5);
  return w;
}

void runA() {
  _line('=== Scenario (a): growth -> competition -> crash ===');
  final w = scenarioA();
  final grazer = w.populations[0].species;
  final hardy = w.populations[1].species;
  const marks = {1, 40, 70, 90, 100, 110, 120, 140, 160, 200, 300, 800};
  var migratedLate = 0.0;
  var peak = 0.0;
  var peakTick = 0;
  var trough = double.infinity;
  var troughTick = 0;
  for (var t = 0; t <= 800; t++) {
    final books = w.step();
    if (w.tick > 400) migratedLate += books.migrated;
    if (marks.contains(w.tick)) _snapshot(w);
    final total = w.totalOf(grazer) + w.totalOf(hardy);
    if (total > peak) {
      peak = total;
      peakTick = w.tick;
    }
    if (w.tick > peakTick && peakTick > 0 && total < trough) {
      trough = total;
      troughTick = w.tick;
    }
  }
  _line(
    '  peak ${_f(peak)} at t=$peakTick; trough after peak ${_f(trough)}'
    ' at t=$troughTick; at t=800 Grazer ${_f(w.totalOf(grazer))},'
    ' Hardy ${_f(w.totalOf(hardy))}; migrants sent after t=400:'
    ' ${migratedLate.toStringAsFixed(6)}',
  );
  _line();
}

/// (b) A climate shift reverses an advantage.
///
/// A warm shelf (T +1) and a cold tundra (T −1), one route apart. Sunward
/// carries Heat resistance 2, Frostward Cold resistance [frostCold];
/// otherwise equal. Each starts at home. At t=400 an ice age sets the global
/// climate to −2: the shelf turns cold (T_eff −1) and the tundra freezes
/// (−3). Sunward's genes become dead upkeep and it now suffers cold;
/// Frostward walks into the shelf and takes it over.
World scenarioB({PushRule push = PushRule.hungerOrStress, int frostCold = 2}) {
  final w = World(
    regions: [
      Region('Shelf', t: 1, h: 0, f: 4),
      Region('Tundra', t: -1, h: 0, f: 3),
    ],
    routes: [Route(0, 1, cost: 1)],
    k: _k,
    pushRule: push,
  );
  w.place(Species(1, 'Sunward', heat: 2), 0, 20);
  w.place(Species(2, 'Frostward', cold: frostCold), 1, 20);
  return w;
}

void _iceAgeAt400(World w) {
  if (w.tick == 400) w.globalClimate = -2;
}

void runB() {
  _line('=== Scenario (b): a climate shift reverses an advantage ===');
  final w = scenarioB();
  final sun = w.populations[0].species;
  final frost = w.populations[1].species;
  const marks = {1, 150, 399, 400, 401, 450, 550, 700, 1000};
  for (var t = 0; t <= 1000; t++) {
    w.step();
    _iceAgeAt400(w);
    if (w.tick == 400) {
      _line(
        '  >>> t=400 ice age: global climate -2 '
        '(Shelf T_eff +1 -> -1, Tundra -1 -> -3)',
      );
    }
    if (marks.contains(w.tick)) {
      _snapshot(w);
      final shelf = w.inRegion(0).toList();
      final shelfTotal = shelf.fold(0.0, (s, p) => s + p.size);
      final sunShelf = w.find(sun, 0)?.size ?? 0;
      _line(
        '    Shelf held by Sunward ${_pct(shelfTotal == 0 ? 0 : sunShelf / shelfTotal)}'
        ' | totals: Sunward ${_f(w.totalOf(sun))}  Frostward ${_f(w.totalOf(frost))}',
      );
    }
  }
  _line();
}

/// OI-06 evidence: the approved core's push (hunger only) against the
/// recommended one (hunger or thermal stress), in three cases.
void runPush() {
  _line('=== Check: what pushes migration (OI-06) ===');
  for (final frostCold in [2, 1]) {
    _line(
      '--- scenario (b), Frostward Cold resistance $frostCold'
      ' (stress ${3 - frostCold} in the frozen tundra) ---',
    );
    for (final push in PushRule.values) {
      final w = scenarioB(push: push, frostCold: frostCold);
      final sun = w.populations[0].species;
      final frost = w.populations[1].species;
      var settled = -1;
      final at = <int, String>{};
      for (var t = 0; t < 1000; t++) {
        w.step();
        _iceAgeAt400(w);
        final onShelf = w.find(frost, 0)?.size ?? 0;
        if (settled < 0 && onShelf >= _k.pColony) settled = w.tick;
        if (w.tick == 450 || w.tick == 550) {
          at[w.tick] =
              'Sunward ${_f(w.totalOf(sun))}, Frostward on Shelf ${_f(onShelf)}';
        }
      }
      _line(
        '  ${push.name.padRight(14)} t=450: ${at[450]} | t=550: ${at[550]}'
        ' | Frostward settles the Shelf at t=$settled',
      );
    }
  }
  _line(
    '--- fed but shrinking: a cold-stressed species with plenty of food ---',
  );
  for (final push in PushRule.values) {
    final w = World(
      regions: [
        Region('Frost', t: -2, h: 0, f: 5),
        Region('Meadow', t: 0, h: 0, f: 3),
      ],
      routes: [Route(0, 1, cost: 1)],
      k: _k,
      pushRule: push,
    );
    final thin = Species(1, 'Thin');
    w.place(thin, 0, 40);
    final at = <int, String>{};
    for (var t = 0; t < 600; t++) {
      w.step();
      if (w.tick == 1 || w.tick == 150 || w.tick == 600) {
        final frost = w.find(thin, 0);
        at[w.tick] =
            'Frost ${_f(frost?.size ?? 0)} (fed ${_pct(frost?.sigma ?? 0)})'
            ', Meadow ${_f(w.find(thin, 1)?.size ?? 0)}';
      }
    }
    _line(
      '  ${push.name.padRight(14)} t=1: ${at[1]} | t=150: ${at[150]}'
      ' | t=600: ${at[600]}',
    );
  }
  _line();
}

/// Flows at rest: one species in an open region next to a rough one. Once
/// both settle, nothing should keep moving (no permanent arrows, no
/// transit deaths), and each region should hold what it holds alone.
void runRest() {
  _line(
    '=== Check: migration fades at rest (open region next to a rough one) ===',
  );
  double alone(int h) {
    final w = World(
      regions: [Region('Rough', t: 0, h: h, f: 3)],
      routes: [],
      k: _k,
    );
    final s = Species(1, 'Plain');
    w.place(s, 0, 10);
    for (var t = 0; t < 3000; t++) {
      w.step();
    }
    return w.totalOf(s);
  }

  for (final h in [1, 2, 3]) {
    final w = World(
      regions: [
        Region('Open', t: 0, h: 0, f: 3),
        Region('Rough', t: 0, h: h, f: 3),
      ],
      routes: [Route(0, 1, cost: 1)],
      k: _k,
    );
    final s = Species(1, 'Plain');
    w.place(s, 0, 10);
    w.place(s, 1, 10);
    var lastMove = 0;
    var movedLate = 0.0;
    var lostLate = 0.0;
    for (var t = 0; t < 3000; t++) {
      final books = w.step();
      if (books.migrated > 0) lastMove = w.tick;
      if (w.tick > 2000) {
        movedLate += books.migrated;
        lostLate += books.transitLoss;
      }
    }
    final rough = w.find(s, 1)?.size ?? 0;
    final base = alone(h);
    _line(
      '  Terrain $h: last migrant at t=$lastMove; sent after t=2000'
      ' ${movedLate.toStringAsFixed(9)}, lost en route'
      ' ${lostLate.toStringAsFixed(9)}; Rough ${_f(rough)} vs alone'
      ' ${_f(base)}',
    );
  }
  _line();
}

/// (c) Mobility pays off, or not, depending on terrain.
///
/// Two species start in the first of four regions in a line. Strider has
/// Mobility 2 (more upkeep); Squat has Mobility 0. The same pair is run on
/// an open map (Terrain 0, cheap routes) and a rugged map (Terrain 2,
/// costly routes).
World scenarioC({
  required bool rugged,
  ReachModel model = ReachModel.gatherCost,
}) {
  final h = rugged ? 2 : 0;
  final cost = rugged ? 2 : 1;
  final w = World(
    regions: [for (var i = 0; i < 4; i++) Region('R$i', t: 0, h: h, f: 3)],
    routes: [for (var i = 0; i < 3; i++) Route(i, i + 1, cost: cost)],
    k: _k,
    reachModel: model,
  );
  w.place(Species(1, 'Strider', mobility: 2), 0, 10);
  w.place(Species(2, 'Squat'), 0, 10);
  return w;
}

({double strider, double squat, int striderFar, int squatFar}) _runC(
  World w,
  int ticks, {
  bool print = false,
}) {
  final strider = w.populations[0].species;
  final squat = w.populations[1].species;
  var striderFar = -1;
  var squatFar = -1;
  for (var t = 0; t <= ticks; t++) {
    w.step();
    if (print && {1, 100, 200, 400, 800, 1200}.contains(w.tick)) {
      _snapshot(w, regions: false);
    }
    for (final p in w.populations) {
      if (p.region == 3 && p.size >= w.k.pColony) {
        if (p.species.id == strider.id && striderFar < 0) striderFar = w.tick;
        if (p.species.id == squat.id && squatFar < 0) squatFar = w.tick;
      }
    }
  }
  return (
    strider: w.totalOf(strider),
    squat: w.totalOf(squat),
    striderFar: striderFar,
    squatFar: squatFar,
  );
}

void runC() {
  _line('=== Scenario (c): mobility pays off, or not, by terrain ===');
  for (final rugged in [false, true]) {
    _line(
      '--- ${rugged ? 'RUGGED map: Terrain 2, route cost 2' : 'OPEN map: Terrain 0, route cost 1'} ---',
    );
    final r = _runC(scenarioC(rugged: rugged), 1200, print: true);
    _line(
      '  t=1200 totals: Strider ${_f(r.strider)}  Squat ${_f(r.squat)};'
      ' first settled R3: Strider t=${r.striderFar}, Squat t=${r.squatFar}',
    );
  }
  _line();
}

/// MIG_GAIN (spec MIG-3, V-15): how far one tick of migration moves two
/// regions' growth gap, as a share of the gap. Below 1 flows approach rest
/// without overshooting; from 1 they overshoot and reverse; from about 2
/// they never settle (bounded only by MIG_MAX_SHARE).
double migGain(Placeholders k, {int maxMobility = 0}) {
  final sigmaStar = (k.kNatural + k.kStarve) / (k.kBirth + k.kStarve);
  return 2 *
      k.kMig *
      (1 + k.kMob * maxMobility) *
      (1 - sigmaStar) *
      (k.kNatural + k.kStarve) /
      k.kBirth;
}

/// Stability: two open regions, one species at rest; then a shock empties
/// one region and migration refills it. Counts how often the net flow
/// reverses and what still moves (and dies en route) long after.
void runOscillation() {
  _line('=== Check: migration stability after a shock (MIG_GAIN, V-15) ===');
  const configs = [
    (kMig: 0.3, maxShare: 0.2, margin: 0.05, label: 'placeholders'),
    (kMig: 1.0, maxShare: 0.2, margin: 0.05, label: 'K_MIG 1'),
    (kMig: 1.5, maxShare: 0.2, margin: 0.05, label: 'K_MIG 1.5'),
    (kMig: 2.0, maxShare: 0.2, margin: 0.05, label: 'K_MIG 2'),
    (kMig: 3.0, maxShare: 1.0, margin: 0.0, label: 'K_MIG 3, max 1, margin 0'),
    (kMig: 5.0, maxShare: 0.2, margin: 0.05, label: 'K_MIG 5'),
  ];
  for (final c in configs) {
    final k = Placeholders(
      kMig: c.kMig,
      migMaxShare: c.maxShare,
      migMargin: c.margin,
    );
    final w = World(
      regions: [
        Region('West', t: 0, h: 0, f: 3),
        Region('East', t: 0, h: 0, f: 3),
      ],
      routes: [Route(0, 1, cost: 1)],
      k: k,
    );
    final s = Species(1, 'Plain');
    w.place(s, 0, 10);
    w.place(s, 1, 10);
    for (var t = 0; t < 1500; t++) {
      w.step();
    }
    w.find(s, 1)!.size = 1.5;
    var reversals = 0;
    var lastSign = 0;
    var lastMove = 0;
    var movedLate = 0.0;
    var lostLate = 0.0;
    for (var t = 0; t < 1500; t++) {
      final books = w.step();
      final west = w.find(s, 0)?.breakdown;
      final east = w.find(s, 1)?.breakdown;
      final net = (west?.migrationOut ?? 0) - (east?.migrationOut ?? 0);
      final sign = net > 1e-9 ? 1 : (net < -1e-9 ? -1 : 0);
      if (sign != 0) {
        if (lastSign != 0 && sign != lastSign) reversals++;
        lastSign = sign;
        lastMove = t + 1;
      }
      if (t >= 1000) {
        movedLate += books.migrated;
        lostLate += books.transitLoss;
      }
    }
    _line(
      '  ${c.label.padRight(26)} MIG_GAIN ${migGain(k).toStringAsFixed(2)}:'
      ' $reversals reversals; last migrant ${lastMove}t after the shock;'
      ' sent in ticks 1000-1500 ${movedLate.toStringAsFixed(1)},'
      ' lost en route ${lostLate.toStringAsFixed(1)}',
    );
  }
  _line(
    '  (placeholders with Mobility 3: MIG_GAIN'
    ' ${migGain(_k, maxMobility: 3).toStringAsFixed(2)})',
  );
  _line();
}

/// Reach model comparison on scenario (c): does terrain hurt in the right
/// direction? Also runs one immobile species alone, where the rejected model
/// rewards rough terrain.
void runReachComparison() {
  _line('=== Check: reach as gather cost (spec) vs reach as stock share ===');
  for (final model in ReachModel.values) {
    final open = _runC(scenarioC(rugged: false, model: model), 1200);
    final rugged = _runC(scenarioC(rugged: true, model: model), 1200);
    final aloneOpen = _alone(rugged: false, model: model);
    final aloneRugged = _alone(rugged: true, model: model);
    _line(
      '  ${model.name.padRight(10)} pair open: Strider ${_f(open.strider)}'
      ' Squat ${_f(open.squat)} | pair rugged: Strider ${_f(rugged.strider)}'
      ' Squat ${_f(rugged.squat)} | Squat alone open ${_f(aloneOpen)}'
      ' rugged ${_f(aloneRugged)}',
    );
  }
  _line();
}

double _alone({required bool rugged, required ReachModel model}) {
  final w = scenarioC(rugged: rugged, model: model);
  final squat = w.populations[1].species;
  w.populations.removeAt(0);
  for (var t = 0; t < 1200; t++) {
    w.step();
  }
  return w.totalOf(squat);
}

/// Determinism and order: same inputs give the same bits; giving a species
/// another index (the canonical order) changes nothing for it.
void runChecks() {
  _line('=== Check: determinism and order independence ===');
  final a1 = scenarioA();
  final a2 = scenarioA();
  final relabeled = scenarioA(swapIds: true);
  var sameEveryTick = true;
  var worst = 0.0;
  for (var t = 0; t < 800; t++) {
    a1.step();
    a2.step();
    relabeled.step();
    if (a1.fingerprintByName() != relabeled.fingerprintByName()) {
      sameEveryTick = false;
    }
    final d = a1.maxRelativeDifference(relabeled);
    if (d > worst) worst = d;
  }
  _line(
    '  same inputs twice, identical state: '
    '${a1.fingerprint() == a2.fingerprint()}',
  );
  _line(
    '  scenario (a) with the two species\' indices swapped, each species'
    ' identical bit for bit every tick: $sameEveryTick'
    ' (largest relative difference ${worst.toStringAsExponential(1)})',
  );
  final twins = <String>[];
  for (final swap in [false, true]) {
    final w = World(
      regions: [
        Region('Basin', t: 0, h: 0, f: 5),
        Region('Ridge', t: 0, h: 1, f: 2),
      ],
      routes: [Route(0, 1, cost: 1)],
      k: _k,
    );
    w.place(Species(swap ? 2 : 1, 'TwinA'), 0, 5);
    w.place(Species(swap ? 1 : 2, 'TwinB'), 0, 7);
    for (var t = 0; t < 800; t++) {
      w.step();
    }
    twins.add(w.fingerprintByName());
  }
  _line(
    '  two identical species, indices swapped, mirrored bit for bit: '
    '${twins[0] == twins[1]}',
  );
  _line('  food and population books balanced every tick (else it throws)');
  final timed = scenarioC(rugged: true);
  final watch = Stopwatch()..start();
  for (var t = 0; t < 10000; t++) {
    timed.step();
  }
  watch.stop();
  _line(
    '  speed: ${(watch.elapsedMicroseconds / 10000).toStringAsFixed(1)}'
    ' us per tick (4 regions, 2 species, JIT)',
  );
  _line();
}
