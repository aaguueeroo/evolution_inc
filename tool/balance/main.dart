// PHASE 2 BALANCE MODEL (throwaway). Run from the repo root:
//
//   dart run tool/balance/main.dart batch [--seeds 200] [--rivals] [--offers]
//        [--events] [--all] [--policy p] [--origin o] [--build b]
//        [--set name=value ...]
//   dart run tool/balance/main.dart trace --origin water --policy competent
//   dart run tool/balance/main.dart builds [--seeds 200] [--all]
//   dart run tool/balance/main.dart scenarios
//
// --all turns on rivals, offers and deck events together. Numbers come from
// assets/data/*.json; --set overrides one balance constant for a sweep.
// Report: docs/design/04-balance-report.md.

import 'dart:io';
import 'dart:math' as math;

import 'content.dart';
import 'model.dart';
import 'policies.dart';
import 'scenarios.dart';

double pct(List<double> xs, double q) {
  if (xs.isEmpty) return double.nan;
  final s = [...xs]..sort();
  final i = (q * (s.length - 1)).clamp(0, s.length - 1);
  final lo = i.floor(), hi = i.ceil();
  return s[lo] + (s[hi] - s[lo]) * (i - lo);
}

double mean(Iterable<double> xs) =>
    xs.isEmpty ? double.nan : xs.reduce((a, b) => a + b) / xs.length;

String f1(double v) => v.isNaN ? '–' : v.toStringAsFixed(1);
String f0(double v) => v.isNaN ? '–' : v.toStringAsFixed(0);
String pc(int n, int d) => d == 0 ? '–' : '${(100 * n / d).round()}%';

final class Options {
  int seeds = 200;
  bool rivals = false, offers = false, events = false;
  String? policy, origin;
  String build = 'auto';
  String? start;
  final Map<String, num> overrides = {};
}

Options parse(List<String> args) {
  final o = Options();
  for (var i = 1; i < args.length; i++) {
    switch (args[i]) {
      case '--seeds':
        o.seeds = int.parse(args[++i]);
      case '--rivals':
        o.rivals = true;
      case '--offers':
        o.offers = true;
      case '--events':
        o.events = true;
      case '--all':
        o.rivals = o.offers = o.events = true;
      case '--policy':
        o.policy = args[++i];
      case '--origin':
        o.origin = args[++i];
      case '--build':
        o.build = args[++i];
      case '--start':
        o.start = args[++i];
      case '--set':
        final kv = args[++i].split('=');
        o.overrides[kv[0]] = num.parse(kv[1]);
      case '--upkeep':
        final kv = args[++i].split('=');
        Content.overrideTraitUpkeep[kv[0]] = double.parse(kv[1]);
    }
  }
  return o;
}

Policy makePolicy(String name, String build) => switch (name) {
  'random' => RandomPolicy(),
  'greedy' => GreedyPolicy(),
  'idle' => IdlePolicy(),
  _ => CompetentPolicy(build),
};

RunRecord runOne(Content c, String origin, String policy, int seed, Options o,
    {String? build}) {
  final m = Model(
    c,
    originId: origin,
    seed: seed,
    policy: makePolicy(policy, build ?? o.build),
    startRegion: o.start == null
        ? null
        : c.regions.indexWhere((r) => r.id == o.start),
    withRivals: o.rivals,
    withOffers: o.offers,
    withEvents: o.events,
  );
  final r = m.run();
  r.build = build ?? o.build;
  return r;
}

void main(List<String> args) {
  final mode = args.isEmpty ? 'batch' : args.first;
  final o = parse(args);
  final c = Content.load('assets/data', overrides: o.overrides);
  switch (mode) {
    case 'batch':
      batch(c, o);
    case 'builds':
      builds(c, o);
    case 'trace':
      trace(c, o);
    case 'scenarios':
      runScenarios(c);
    case 'diag':
      diag(c, o);
    case 'risk':
      risk(c, o);
    default:
      throw ArgumentError('mode $mode');
  }
}

void batch(Content c, Options o) {
  final sw = Stopwatch()..start();
  final policies = o.policy != null ? [o.policy!] : ['random', 'greedy', 'competent'];
  final origins = o.origin != null ? [o.origin!] : ['air', 'fire', 'earth', 'water'];
  stdout.writeln('# Batch: ${o.seeds} seeds x ${policies.length} policies x '
      '${origins.length} origins; rivals ${o.rivals}, offers ${o.offers}, '
      'deck events ${o.events}; build ${o.build}'
      '${o.overrides.isEmpty ? '' : '; overrides ${o.overrides}'}');
  final all = <RunRecord>[];
  stdout.writeln();
  stdout.writeln('| Policy | Origin | Complex | ep | Society | ep | Civ | ep | '
      'Extinct | Peak | Genes | Wait p50 | p10 | p90 | Gap p50 | Score p50 |');
  stdout.writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  for (final pol in policies) {
    final byPolicy = <RunRecord>[];
    for (final org in origins) {
      final rs = [
        for (var s = 1; s <= o.seeds; s++) runOne(c, org, pol, s, o),
      ];
      byPolicy.addAll(rs);
      row(c, pol, org, rs);
    }
    row(c, pol, 'all', byPolicy);
    all.addAll(byPolicy);
  }
  stdout.writeln();
  e3(c, all.where((r) => r.policy != 'random').toList(), 'greedy+competent');
  e3(c, all.where((r) => r.policy == 'competent').toList(), 'competent');
  stdout.writeln();
  stdout.writeln('Rival arrival fallbacks (RIV-2 has none since CR-02; must be 0): '
      '${all.fold(0, (a, r) => a + r.arrivalFallbacks)}.');
  stdout.writeln('Ran ${all.length} runs in ${sw.elapsedMilliseconds} ms.');
}

void row(Content c, String pol, String org, List<RunRecord> rs) {
  final tpe = c.ki('ticksPerEpoch');
  String stageCol(int s) {
    final hit = rs.where((r) => r.maxStage >= s).toList();
    final eps = [for (final r in hit) r.stageTick[s] / tpe];
    return '${pc(hit.length, rs.length)} | ${f1(pct(eps, 0.5))}';
  }

  final waits = [for (final r in rs) ...r.waitToAfford];
  final gaps = <double>[];
  for (final r in rs) {
    for (var i = 1; i < r.buyTicks.length; i++) {
      gaps.add((r.buyTicks[i] - r.buyTicks[i - 1]).toDouble());
    }
  }
  stdout.writeln('| $pol | $org | ${stageCol(1)} | ${stageCol(2)} | '
      '${stageCol(3)} | ${pc(rs.where((r) => r.extinct).length, rs.length)} | '
      '${f0(mean(rs.map((r) => r.peak)))} | '
      '${f1(mean(rs.map((r) => r.boughtIds.length.toDouble())))} | '
      '${f0(pct(waits, 0.5))} | ${f0(pct(waits, 0.1))} | ${f0(pct(waits, 0.9))} | '
      '${f0(pct(gaps, 0.5))} | ${f0(pct([for (final r in rs) r.score], 0.5))} |');
}

/// E3: decision rhythm by third of the era.
void e3(Content c, List<RunRecord> rs, String label) {
  final era = c.ki('ticksPerEpoch') * c.ki('epochsPerEra');
  final dec = [
    for (final r in rs)
      (r.buyTicks.length + r.drops + r.offersMade).toDouble(),
  ];
  stdout.writeln('Decisions per run ($label): buys + drops + offers answered: '
      'mean ${f1(mean(dec))} (buys ${f1(mean([for (final r in rs) r.buyTicks.length.toDouble()]))}, '
      'drops ${f1(mean([for (final r in rs) r.drops.toDouble()]))}, '
      'offers ${f1(mean([for (final r in rs) r.offersMade.toDouble()]))}); '
      'one every ${f0(era * c.k('tickSeconds') / mean(dec))} s on average.');
  stdout.writeln();
  stdout.writeln('E3 ($label): seconds at 1x from a purchase until a gene is '
      'affordable again (all GENE-4 conditions), and between purchases');
  stdout.writeln();
  stdout.writeln('| Part of era | Waits | p10 | p50 | p90 | share 30-90 s | '
      'share < 30 s | share > 90 s | Buy gaps p50 | Buys/run |');
  stdout.writeln('|---|---|---|---|---|---|---|---|---|---|');
  for (var third = 0; third < 3; third++) {
    final lo = era * third ~/ 3, hi = era * (third + 1) ~/ 3;
    final w = <double>[];
    final g = <double>[];
    var buys = 0;
    for (final r in rs) {
      for (var i = 0; i < r.waitToAfford.length; i++) {
        final t = r.waitTickOfBuy[i];
        if (t >= lo && t < hi) w.add(r.waitToAfford[i]);
      }
      for (var i = 0; i < r.buyTicks.length; i++) {
        if (r.buyTicks[i] >= lo && r.buyTicks[i] < hi) {
          buys++;
          if (i > 0) g.add((r.buyTicks[i] - r.buyTicks[i - 1]).toDouble());
        }
      }
    }
    final secs = c.k('tickSeconds');
    final ws = [for (final x in w) x * secs];
    final inBand = ws.where((x) => x >= 30 && x <= 90).length;
    stdout.writeln('| ${['early', 'mid', 'late'][third]} | ${ws.length} | '
        '${f0(pct(ws, 0.1))} | ${f0(pct(ws, 0.5))} | ${f0(pct(ws, 0.9))} | '
        '${pc(inBand, ws.length)} | ${pc(ws.where((x) => x < 30).length, ws.length)} | '
        '${pc(ws.where((x) => x > 90).length, ws.length)} | '
        '${f0(pct([for (final x in g) x * secs], 0.5))} | '
        '${f1(buys / math.max(1, rs.length))} |');
  }
  stdout.writeln();
}

/// E7: each competent build, every origin.
void builds(Content c, Options o) {
  stdout.writeln('# Builds (competent): ${o.seeds} seeds; rivals ${o.rivals}, '
      'offers ${o.offers}, deck events ${o.events}');
  stdout.writeln();
  stdout.writeln('| Build | Origin | Complex | ep | Society | ep | Civ | ep | '
      'Extinct | Peak | Genes | Wait p50 | p10 | p90 | Gap p50 | Score p50 |');
  stdout.writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  for (final b in ['tall', 'wide', 'strong']) {
    final every = <RunRecord>[];
    for (final org in ['air', 'fire', 'earth', 'water']) {
      final rs = [
        for (var s = 1; s <= o.seeds; s++)
          runOne(c, org, 'competent', s, o, build: b),
      ];
      every.addAll(rs);
      row(c, b, org, rs);
    }
    row(c, b, 'all', every);
  }
}

void trace(Content c, Options o) {
  final m = Model(
    c,
    originId: o.origin ?? 'water',
    seed: 1,
    policy: makePolicy(o.policy ?? 'competent', o.build),
    withRivals: o.rivals,
    withOffers: o.offers,
    withEvents: o.events,
  );
  final era = c.ki('ticksPerEpoch') * c.ki('epochsPerEra');
  var lastOwned = 0;
  while (!m.ended && m.tick < era) {
    m.step();
    if (m.player.owned.length != lastOwned) {
      lastOwned = m.player.owned.length;
    }
    if (m.tick % c.ki('ticksPerEpoch') == 0 || m.ended) {
      final e = m.tick ~/ c.ki('ticksPerEpoch');
      final regs = <String>[];
      for (var ri = 0; ri < m.regions.length; ri++) {
        final here = m.pops.where((p) => p.region == ri).toList();
        if (here.isEmpty) continue;
        final r = m.regions[ri];
        regs.add('${r.def.id.split('_').first}(T${m.tEff(r)} F${m.fEff(r)}):'
            '${here.map((p) => '${p.s.isPlayer ? 'P' : p.s.id[0]}${p.size.toStringAsFixed(0)}'
                '@${(p.sigma * 100).round()}').join('/')}');
      }
      stdout.writeln('e$e G${m.globalClimate} stage ${m.stage} EP ${m.ep.toStringAsFixed(0)} '
          'P ${m.pTotal.toStringAsFixed(0)} C ${m.cohesion.toStringAsFixed(2)}'
          '→${m.cohesionTarget.toStringAsFixed(2)} K ${m.knowledge.toStringAsFixed(0)} '
          'lv ${m.player.lv.entries.where((e) => e.value > 0).map((e) => '${e.key.substring(0, 4)}${e.value}').join(' ')}'
          '\n    ${regs.join('  ')}');
    }
  }
  stdout.writeln('bought: ${m.record.boughtIds.join(', ')}');
  stdout.writeln('drops: ${m.record.drops}, offers ${m.record.offersMade}/${m.record.offersAccepted}');
}

/// Per-origin averages over time (competent unless --policy).
void diag(Content c, Options o) {
  final pol = o.policy ?? 'competent';
  stdout.writeln('# Diagnostics: $pol, build ${o.build}, ${o.seeds} seeds, '
      'rivals ${o.rivals}, offers ${o.offers}, events ${o.events}');
  stdout.writeln('| Origin | EP e4 | e8 | e12 | e16 | e20 | P e4 | e8 | e12 | e16 | e20 | '
      'regions e12 | society ep | C>=Cmin share | K end (no civ) | civ |');
  stdout.writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  for (final org in ['air', 'fire', 'earth', 'water']) {
    final rs = [for (var s = 1; s <= o.seeds; s++) runOne(c, org, pol, s, o)];
    String at(List<double> Function(RunRecord) f, int e) =>
        f0(mean([for (final r in rs) if (f(r).length > e) f(r)[e]]));
    double cumEp(RunRecord r, int e) =>
        r.epIncome.take(e).fold(0.0, (a, b) => a + b);
    final soc = [for (final r in rs) if (r.stageTick[2] >= 0) r.stageTick[2] / 60];
    var cohOk = 0, cohAll = 0;
    for (final r in rs) {
      for (final x in r.cohesionByEpoch) {
        if (x >= 0) {
          cohAll++;
          if (x >= c.k('cMin')) cohOk++;
        }
      }
    }
    stdout.writeln('| $org | ${[4, 8, 12, 16, 20].map((e) => f0(mean([for (final r in rs) cumEp(r, e)]))).join(' | ')} | '
        '${[4, 8, 12, 16, 20].map((e) => at((r) => r.popByEpoch, e - 1)).join(' | ')} | '
        '${f1(mean([for (final r in rs) if (r.regionsByEpoch.length > 11) r.regionsByEpoch[11].toDouble()]))} | '
        '${f1(mean(soc))} | ${pc(cohOk, cohAll)} | '
        '${f0(mean([for (final r in rs) if (!r.civ) r.finalK]))} | ${pc(rs.where((r) => r.civ).length, rs.length)} |');
  }
}

/// How close runs come to extinction: lowest total population after e4.
void risk(Content c, Options o) {
  for (final pol in [o.policy ?? 'idle', 'random']) {
    final mins = <double>[];
    var ext = 0, n = 0;
    for (final org in ['air', 'fire', 'earth', 'water']) {
      for (var s = 1; s <= o.seeds; s++) {
        final r = runOne(c, org, pol, s, o);
        n++;
        if (r.extinct) ext++;
        final after = r.popByEpoch.skip(4).toList();
        mins.add(after.isEmpty ? 0 : after.reduce(math.min));
      }
    }
    stdout.writeln('$pol: extinct ${pc(ext, n)}; lowest total population after e4 '
        '(at epoch starts): p5 ${f0(pct(mins, 0.05))}, p25 ${f0(pct(mins, 0.25))}, '
        'p50 ${f0(pct(mins, 0.5))}; civ n/a here');
  }
}
