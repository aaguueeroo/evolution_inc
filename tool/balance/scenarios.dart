// PHASE 2 BALANCE MODEL (throwaway): targeted ecology checks with the
// phase 2 constants. Run: dart run tool/balance/main.dart scenarios

import 'dart:io';
import 'dart:math' as math;

import 'content.dart';
import 'model.dart';

void _l([String s = '']) => stdout.writeln(s);

final class _Idle implements Policy {
  @override
  String get name => 'idle';
  @override
  void decide(Model m) {}
  @override
  bool answerOffer(Model m, String gene, J drawback) => false;
}

/// Closed-form equilibrium of one species alone in a region (spec FOOD
/// note, GROW note): stock at x*, consumption = regrowth, fed ratio at
/// sigma*. Returns population, sigma*, and the competition index
/// fit * reach * (1 + K_STR * str) / (u * sigma*) (Tilman's R* in
/// this model: the higher index excludes the lower where both live).
({double pop, double sigma, double index}) equilibrium(
  Content c, {
  required int food,
  required int stress,
  required double reach,
  required double upkeepSum,
  int eff = 0,
  int str = 0,
  int coop = 0,
  double priv = 0,
  double mBirth = 1,
  double mStarve = 1,
  double mStress = 1,
  double extraDeaths = 0,
}) {
  final f = c.k('regrowFloor'), q = c.k('gatherShare');
  final cc = q / (1 - q) * c.k('kCap') / c.k('kRegrow');
  final a = 4 * (1 - f) - cc;
  final x = (a + math.sqrt(a * a + 16 * f * (1 - f))) / (8 * (1 - f));
  final consumption = c.k('kRegrow') * food * (f + (1 - f) * 4 * x * (1 - x));
  final fit = (1 - c.k('kT') * stress).clamp(c.k('fitMin'), 1.0);
  final starve = c.k('kStarve') * (1 - c.k('kCoop') * coop) * mStarve;
  final sigma = (c.k('kNatural') +
          c.k('kStress') * stress * mStress +
          extraDeaths +
          starve) /
      (c.k('kBirth') * fit * mBirth + starve);
  final u = c.k('u0') * (1 + upkeepSum) / (1 + c.k('kEff') * eff);
  final need = sigma >= 1 || sigma <= priv
      ? 0.0
      : reach * consumption / (sigma - priv);
  final index = sigma >= 1
      ? 0.0
      : fit * reach * (1 + c.k('kStr') * str) / (u * (sigma - priv));
  return (pop: need / u, sigma: sigma, index: index);
}

void runScenarios(Content c) {
  final up = c.upkeepPerLevel;
  _l('# Ecology checks with the phase 2 constants');
  _l();
  // 1. Equilibria by region for a plain species.
  _l('## 1. Carrying capacity of each region, one plain species alone');
  _l();
  _l('| Region | T | H | F | P (no genes, no stress) | P with the right thermal level | P plain (stress as is) |');
  _l('|---|---|---|---|---|---|---|');
  var world = 0.0;
  for (final r in c.regions) {
    final s = r.t.abs();
    final reach = (1 - c.k('kH') * r.h).clamp(c.k('reachMin'), 1.0);
    final ideal = equilibrium(c, food: r.f, stress: 0, reach: reach, upkeepSum: 0);
    final fitted = equilibrium(c,
        food: r.f, stress: 0, reach: reach, upkeepSum: s * up['heat_resistance']!);
    final plain = equilibrium(c, food: r.f, stress: s, reach: reach, upkeepSum: 0);
    world += fitted.pop;
    _l('| ${r.id} | ${r.t} | ${r.h} | ${r.f} | ${ideal.pop.toStringAsFixed(0)} | '
        '${fitted.pop.toStringAsFixed(0)} | ${plain.pop.toStringAsFixed(0)} |');
  }
  _l();
  _l('World, each region at its right thermal level, Mobility 0: '
      '${world.toStringAsFixed(0)}.');
  _l();

  // 2. Stress.
  _l('## 2. Thermal stress (Food 4, open, no genes)');
  _l();
  _l('| Stress | Fit | sigma* | P | Net growth at full food, per tick |');
  _l('|---|---|---|---|---|');
  for (var s = 0; s <= 3; s++) {
    final e = equilibrium(c, food: 4, stress: s, reach: 1, upkeepSum: 0);
    final fit = (1 - c.k('kT') * s).clamp(c.k('fitMin'), 1.0);
    final g = c.k('kBirth') * fit - c.k('kNatural') - c.k('kStress') * s;
    _l('| $s | ${fit.toStringAsFixed(2)} | ${e.sigma.toStringAsFixed(3)} | '
        '${e.pop.toStringAsFixed(0)} | ${g.toStringAsFixed(4)} |');
  }
  _l();

  // 3. Each gene level: effect on population alone and on competitive index.
  _l('## 3. One more level, from a typical mid-game species (Food 4 region)');
  _l();
  _l('Baseline: upkeep sum U = 0.8 (about 8 levels), no stress, open ground. '
      '"Alone" = population change when no other species is in the region; '
      '"Contested" = change of the competition index (who excludes whom).');
  _l();
  _l('| Level | Context | Alone | Contested |');
  _l('|---|---|---|---|');
  final b = equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8);
  String d(double x, double y) => '${((y / x - 1) * 100).toStringAsFixed(0)}%';
  void lvl(String name, String ctx,
      ({double pop, double sigma, double index}) base,
      ({double pop, double sigma, double index}) next) {
    _l('| $name | $ctx | ${d(base.pop, next.pop)} | ${d(base.index, next.index)} |');
  }

  for (final t in ['heat_resistance', 'cold_resistance']) {
    lvl(t, 'no stress', b,
        equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up[t]!));
    final s1 = equilibrium(c, food: 4, stress: 1, reach: 1, upkeepSum: 0.8);
    lvl(t, 'stress 1 -> 0', s1,
        equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up[t]!));
  }
  final m0 = equilibrium(c, food: 4, stress: 0, reach: 1 - c.k('kH') * 2, upkeepSum: 0.8);
  lvl('mobility', 'Terrain 2 (reach 0.5 -> 0.75)', m0,
      equilibrium(c, food: 4, stress: 0, reach: 1 - c.k('kH'), upkeepSum: 0.8 + up['mobility']!));
  lvl('mobility', 'open ground', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up['mobility']!));
  lvl('efficiency 0 -> 1 (Slow Burn, births x0.9)', 'any', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up['efficiency']!, eff: 1, mBirth: 0.9));
  lvl('strength 0 -> 1', 'any', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up['strength']!, str: 1));
  lvl('intelligence', 'open ground', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up['intelligence']!));
  lvl('intelligence', 'Terrain 2 (reach +0.04)', m0,
      equilibrium(c, food: 4, stress: 0, reach: 1 - c.k('kH') * 2 + c.k('kInt'), upkeepSum: 0.8 + up['intelligence']!));
  lvl('cooperation 0 -> 1', 'at capacity', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up['cooperation']!, coop: 1));
  lvl('communication', 'before Society', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8 + up['communication']!));
  lvl('Tempered Hide (stress deaths x0.5)', 'stress 1', equilibrium(c, food: 4, stress: 1, reach: 1, upkeepSum: 0.8),
      equilibrium(c, food: 4, stress: 1, reach: 1, upkeepSum: 0.86, mStress: 0.5));
  lvl('Common Larder (hunger deaths x0.75)', 'at capacity', b,
      equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.9, mStarve: 0.75));
  _l();

  // 4. Competition indices: player builds vs rivals, by context.
  _l('## 4. Who holds a region: competition index (higher excludes lower)');
  _l();
  double u(Map<String, int> lv) {
    var s = 0.0;
    lv.forEach((k, v) => s += up[k]! * v);
    return s;
  }

  ({double pop, double sigma, double index}) sp(Map<String, int> lv, int t,
      int h, {double priv = 0, double mStarve = 1}) {
    final heat = lv['heat_resistance'] ?? 0, cold = lv['cold_resistance'] ?? 0;
    final s = (math.max(0, t - heat) + math.max(0, -t - cold)).toInt();
    final reach = (1 -
            c.k('kH') * math.max(0, h - (lv['mobility'] ?? 0)) +
            c.k('kInt') * (lv['intelligence'] ?? 0))
        .clamp(c.k('reachMin'), 1.0);
    return equilibrium(c,
        food: 4,
        stress: s,
        reach: reach,
        upkeepSum: u(lv),
        eff: lv['efficiency'] ?? 0,
        str: lv['strength'] ?? 0,
        coop: lv['cooperation'] ?? 0,
        priv: priv,
        mStarve: mStarve);
  }

  final rivals = {
    for (final r in c.rivals) r.id: r.baseLevels,
  };
  final society = {'intelligence': 3, 'cooperation': 1, 'communication': 1};
  final builds = <String, Map<String, int>>{
    'society, nothing else': {...society},
    'society + Efficiency 2 (tall)': {...society, 'efficiency': 2},
    'society + Strength 2 (strong)': {...society, 'strength': 2},
    'society + Mobility 2 (wide)': {...society, 'mobility': 2},
    'society + Eff 1 + Str 1': {...society, 'efficiency': 1, 'strength': 1},
  };
  final contexts = [
    ('Brimming Basin, normal (T0 H0)', 0, 0),
    ('Brimming Basin, Long Winter (T-1 H0)', -1, 0),
    ('Brimming Basin, Warm Pulse (T+1 H0)', 1, 0),
    ('Chill Drift (T-1 H0)', -1, 0),
    ('Cinder Terraces (T+1 H1)', 1, 1),
    ('Folded Ridges (T0 H2)', 0, 2),
  ];
  _l('| Species | ${contexts.map((x) => x.$1).join(' | ')} |');
  _l('|---|${contexts.map((_) => '---').join('|')}|');
  for (final e in rivals.entries) {
    _l('| ${e.key} (base) | ${contexts.map((x) => sp(e.value, x.$2, x.$3).index.toStringAsFixed(1)).join(' | ')} |');
  }
  for (final e in builds.entries) {
    _l('| ${e.key} | ${contexts.map((x) => sp(e.value, x.$2, x.$3).index.toStringAsFixed(1)).join(' | ')} |');
  }
  _l();
  _l('The predator also gets prey food (section 6), which acts like private '
      'food where it hunts.');
  _l();

  // 5. Migration stability (MIG_GAIN) with the real world.
  _l('## 5. Migration at rest and after a shock (Water origin, idle player, static world)');
  _l();
  final calm = Content.load('assets/data', overrides: {'shiftEveryEpochs': 100000});
  final m = Model(calm, originId: 'water', seed: 7, policy: _Idle());
  m.instances.clear(); // no climate or route schedule: a static world
  var moved = 0.0, lostAfter = 0.0;
  for (var t = 0; t < 900; t++) {
    m.step();
  }
  final before = {for (final p in m.pops) p.region: p.size};
  for (var t = 0; t < 120; t++) {
    final sizes = {for (final p in m.pops) p.region: p.size};
    m.step();
    for (final p in m.pops) {
      moved += (p.size - (sizes[p.region] ?? 0)).abs();
    }
  }
  _l('Drift at rest over 120 ticks after tick 900 (sum of |change| of every '
      'population): ${moved.toStringAsFixed(2)} on a world total of '
      '${m.pTotal.toStringAsFixed(0)}. Regions held: ${before.length}.');
  // Shock the basin.
  final basin = m.regions.indexWhere((r) => r.def.id == 'brimming_basin');
  final pb = m.find(m.player, basin)!;
  pb.size *= 0.2;
  var reversals = 0;
  double? lastSign;
  final trace = <String>[];
  for (var t = 0; t < 300; t++) {
    final s0 = m.find(m.player, basin)?.size ?? 0;
    m.step();
    final s1 = m.find(m.player, basin)?.size ?? 0;
    final net = s1 - s0;
    if (lastSign != null && net.sign != lastSign && net.abs() > 0.05) {
      reversals++;
    }
    if (net.abs() > 0.05) lastSign = net.sign;
    if (t % 30 == 0) trace.add('t+$t ${s1.toStringAsFixed(0)}');
    lostAfter += 0;
  }
  _l('Basin cut to 20%: ${trace.join(', ')}; sign reversals of its net change: '
      '$reversals.');
  _l();

  // 6. Predation.
  _l('## 6. Predation: prey losses and predator food (per tick)');
  _l();
  final pred = c.rivals.firstWhere((r) => r.predator);
  final uPred = c.k('u0') * (1 + u(pred.baseLevels));
  _l('| Prey size | Predator size | Prey Strength | Kills/tick | % of prey | Prey food as % of predator need | Prey sigma* shift |');
  _l('|---|---|---|---|---|---|---|');
  for (final (prey, q, str) in [
    (100.0, 30.0, 0),
    (100.0, 60.0, 0),
    (100.0, 60.0, 1),
    (100.0, 60.0, 2),
    (40.0, 60.0, 0),
    (200.0, 60.0, 0),
  ]) {
    final e = prey / (1 + c.k('kDef') * str);
    final kills = math.min(prey * c.k('predMaxShare'),
        c.k('kPred') * q * e / (e + c.k('predHalf')));
    final food = math.min(q * uPred, c.k('kPreyFood') * kills);
    final base = equilibrium(c, food: 4, stress: 0, reach: 1, upkeepSum: 0.8);
    final hit = equilibrium(c,
        food: 4, stress: 0, reach: 1, upkeepSum: 0.8, extraDeaths: kills / prey);
    _l('| ${prey.toStringAsFixed(0)} | ${q.toStringAsFixed(0)} | $str | '
        '${kills.toStringAsFixed(2)} | ${(100 * kills / prey).toStringAsFixed(2)}% | '
        '${(100 * food / (q * uPred)).toStringAsFixed(0)}% | '
        '${base.sigma.toStringAsFixed(3)} -> ${hit.sigma.toStringAsFixed(3)} |');
  }
  _l();
}
