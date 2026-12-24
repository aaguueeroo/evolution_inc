// The per-epoch pacing report (docs/design/04d-pacing-audit.md): what one run
// feels like epoch by epoch, for the batch simulator's policies. Imports only
// sim.dart, like the rest of tool/batch.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:evolution_inc/sim/sim.dart';

import 'policies.dart';
import 'report.dart' show median, pct, quantile;
import 'runner.dart';

/// Applies `file.path.to.key=value` overrides (value is JSON) to the content
/// files, so a tuning candidate needs no edited copy. A list item is named by
/// its index or, for items with one, by its id: `events.events.drought.maxCount=4`.
/// The value `-` removes a key.
Map<String, String> withOverrides(Map<String, String> files, List<String> overrides) {
  final decoded = <String, Object?>{};
  for (final o in overrides) {
    final eq = o.indexOf('=');
    final path = o.substring(0, eq).split('.');
    final name = '${path.first}.json';
    final root = decoded[name] ??= jsonDecode(files[name] ?? (throw ArgumentError('no content file $name')));
    Object? at = root;
    int indexIn(List<Object?> l, String k) =>
        int.tryParse(k) ?? l.indexWhere((x) => x is Map && (x['id'] == k || x['event'] == k));
    for (final k in path.sublist(1, path.length - 1)) {
      at = at is List ? at[indexIn(at, k)] : (at! as Map)[k];
    }
    final last = path.last;
    final text = o.substring(eq + 1);
    if (at is List) {
      at[indexIn(at, last)] = jsonDecode(text);
    } else if (text == '-') {
      (at! as Map).remove(last);
    } else {
      final m = at! as Map;
      if (!m.containsKey(last)) throw ArgumentError('$o: no key $last');
      m[last] = jsonDecode(text);
    }
  }
  return {...files, for (final e in decoded.entries) e.key: jsonEncode(e.value)};
}

/// One epoch of one run, from the player's side.
final class EpochStats {
  double passive = 0;
  double bonus = 0;
  double epEnd = 0;
  double population = 0;
  int regions = 0;
  int owned = 0;

  /// Genes affordable, and affordable with a reason ([usefulGenes]), at the end.
  int affordable = 0;
  int useful = 0;

  /// Ticks of the epoch with at least one of each.
  int affordableTicks = 0;
  int usefulTicks = 0;
  int buys = 0;
  int drops = 0;
  int ticks = 0;
  double births = 0;
  final deaths = <String, double>{};
  final events = <String>[];
}

final class OfferStats {
  const OfferStats(this.epoch, this.gene, this.drawback, this.helped, this.hurt, this.card, this.tempting);

  final int epoch;
  final String gene;
  final String drawback;
  final int helped;
  final int hurt;

  /// [cardTempts], and [offerTempts] (drawback counted).
  final bool card;
  final bool tempting;
}

final class PacingRun {
  PacingRun(this.job);

  final Job job;
  final epochs = <EpochStats>[];
  final offers = <OfferStats>[];
  final stageEpoch = <String, int>{};

  /// Regions with a settled population when Civilization came.
  int? civRegions;
  bool civilization = false;

  /// Extinct without having reached Civilization (the Extinct tier).
  bool extinct = false;
  int endEpoch = 0;
  double knowledge = 0;
  double endEp = 0;

  /// EP paid for each purchase from epoch 14 on.
  final latePrices = <double>[];

  /// Longest stretch, in epochs, without a purchase or a drop, and when it began.
  int longestQuiet = 0;
  String build = '';
}

/// Affordable genes a player has a reason to buy now: the gene sheet's
/// preview helps more populations than it hurts, or it raises a trait the
/// next stage asks for, or it is good for the society.
int usefulGenes(Snapshot s, ContentCatalog c) {
  final missing = {
    for (final k in s.stageProgress.checks)
      if (k.kind == StageCheckKind.trait && !k.met) k.trait,
  };
  var n = 0;
  for (final g in s.genes) {
    if (!g.affordable) continue;
    final p = g.preview;
    final def = c.geneById[g.id]!;
    final helps = p != null && p.helped > p.hurt;
    final step = missing.contains(def.trait);
    if (helps || step || servesSociety(g.society)) n++;
  }
  return n;
}

/// Whether an offer card looks worth taking: its preview helps at least as
/// many populations as it hurts (and at least one), or the next stage needs
/// the gene.
bool cardTempts(Snapshot s, ContentCatalog c, OfferView o) {
  final p = o.preview;
  return p != null && (_nextStageNeeds(s, c, o) || (p.helped > 0 && p.helped >= p.hurt));
}

bool _nextStageNeeds(Snapshot s, ContentCatalog c, OfferView o) =>
    s.stageProgress.checks.any((k) => k.kind == StageCheckKind.trait && !k.met && k.trait == c.geneById[o.gene]!.trait);

/// Epochs over which a lasting gene is weighed against a passing drawback.
const _horizon = 8;

/// The same question with the drawback counted: PREVIEW-1's growth rate with
/// the gene and its drawback, where a timed drawback or a one-time toll is
/// spread over [_horizon] epochs.
bool offerTempts(Snapshot s, ContentCatalog c, OfferView o) {
  if (_nextStageNeeds(s, c, o)) return true;
  final b = c.balance;
  final gene = c.geneById[o.gene]!;
  final drawback = b.offerDrawbacks.firstWhere((d) => d.id == o.drawback);
  final owned = [
    for (final g in s.genes)
      if (g.display == GeneDisplay.owned || g.display == GeneDisplay.dropping) c.geneById[g.id]!,
  ];
  final base = s.species.first.levels;
  double rate(PopulationView p, DialsView d, {GeneDef? extra, double surcharge = 0, ModifierKey? key, double factor = 1}) {
    final genes = [...owned, ?extra];
    int level(TraitId t) => math.min((base[t] ?? 0) + (extra?.trait == t ? 1 : 0), c.traitById[t]!.maxLevel);
    double mod(ModifierKey k) => genes.expand((g) => g.modifiers).where((m) => m.key == k).fold((k == key ? factor : 1.0) * (b.playerModifiers[k] ?? 1), (a, m) => a * m.factor);
    var upkeep = 1.0;
    for (final t in c.traits) {
      upkeep += t.upkeepPerLevel * level(t.id);
    }
    for (final g in genes) {
      if (g.trait == null) upkeep += g.upkeep ?? 0;
    }
    if (extra != null) upkeep += surcharge * (extra.trait == null ? extra.upkeep ?? 0 : c.traitById[extra.trait]!.upkeepPerLevel);
    final u = b.u0 * upkeep * mod(ModifierKey.upkeep) / (1 + b.kEff * level(Traits.efficiency));
    final stress = math.max(0, d.temperature - level(Traits.heatResistance)) + math.max(0, -d.temperature - level(Traits.coldResistance));
    final fit = math.max(b.fitMin, 1 - b.kT * stress);
    final reach = (1 - b.kH * math.max(0, d.terrain - level(Traits.mobility)) + b.kInt * level(Traits.intelligence)).clamp(b.reachMin, 1.0);
    final need = p.size * u;
    final private = p.need <= 0 ? 0.0 : p.privateFood / p.need;
    final fed = need <= 0 ? 1.0 : ((reach * p.gathered + need * private + p.preyFood) / need).clamp(0.0, 1.0);
    return b.kBirth * fed * fit * mod(ModifierKey.births) -
        b.kStress * stress * mod(ModifierKey.stressDeaths) -
        b.kStarve * (1 - fed) * (1 - b.kCoop * level(Traits.cooperation)) * mod(ModifierKey.starvation);
  }

  var helped = 0, hurt = 0;
  for (final r in s.regions) {
    for (final p in r.populations.where((p) => p.species == SpeciesId.player)) {
      final now = rate(p, r.dials);
      final kept = rate(p, r.dials, extra: gene, surcharge: drawback is UpkeepSurchargeDrawback ? drawback.factor : 0);
      final then = switch (drawback) {
        UpkeepSurchargeDrawback() => kept,
        TimedModifierDrawback(:final key, :final factor, :final epochs) =>
          kept + (rate(p, r.dials, extra: gene, key: key, factor: factor) - kept) * epochs / _horizon,
        PopulationLossDrawback(:final fraction) => kept - fraction / (_horizon * b.ticksPerEpoch),
      };
      if (then > now + 1e-9) helped++;
      if (then < now - 1e-9) hurt++;
    }
  }
  return helped > 0 && helped >= hurt;
}

PacingRun playPacing(ContentCatalog content, Job j) {
  final c = content.effective(j.difficulty);
  final b = c.balance;
  final out = PacingRun(j);
  final sim = Simulation.newRun(content, NewRunParams(origin: OriginId(j.origin), difficulty: j.difficulty, seed: j.seed));
  final starts = sim.snapshot.startRegions;
  var start = starts.first;
  for (final r in starts.skip(1)) {
    if (r.fit * r.reach > start.fit * start.reach) start = r;
  }
  var e = EpochStats();
  out.epochs.add(e);
  void count(Iterable<SimEvent> es, int tick, Snapshot snap) {
    for (final x in es) {
      switch (x) {
        case GeneDevelopmentStarted(cause: ProgressSource.bought, :final cost):
          e.buys++;
          if (out.epochs.length > 14) out.latePrices.add(cost);
        case GeneDropStarted():
          e.drops++;
        case EpBonus(:final amount):
          e.bonus += amount;
        case PickupCollected(:final value):
          e.bonus += value;
        case EventStarted(:final event):
          e.events.add(event.value);
        case RivalArrived(:final rival):
          e.events.add(rival.value);
        case StageReached(:final stage):
          out.stageEpoch[stage.id] = tick ~/ b.ticksPerEpoch;
          if (stage == Stage.civilization) {
            out.civRegions = snap.regions.where((r) => r.populations.any((p) => p.species == SpeciesId.player && p.settled)).length;
          }
        case OfferMade():
          if (snap.offer case final o?) {
            out.offers.add(OfferStats(tick ~/ b.ticksPerEpoch, o.gene.value, o.drawback.value, o.preview?.helped ?? 0,
                o.preview?.hurt ?? 0, cardTempts(snap, c, o), offerTempts(snap, c, o)));
          }
        default:
          break;
      }
    }
  }

  count(sim.submit(PlaceLife(start.region)).events, 0, sim.snapshot);
  final policy = policyFor(j, c);
  final rng = PolicyRandom(policySeed(j));
  final collector = PickupCollector(probability: j.collect ?? PickupCollector.byPolicy[j.policy]!, late: j.collectLate);
  final collectRng = PolicyRandom(policySeed(j, 'pickups'));
  var events = <SimEvent>[];
  var quiet = 0;
  void close(Snapshot s) {
    e
      ..epEnd = s.ep
      ..population = s.playerTotal
      ..regions = s.regions.where((r) => r.populations.any((p) => p.species == SpeciesId.player)).length
      ..owned = s.genes.where((g) => g.display == GeneDisplay.owned || g.display == GeneDisplay.dropping).length
      ..affordable = s.genes.where((g) => g.affordable).length
      ..useful = usefulGenes(s, c);
    quiet = e.buys + e.drops == 0 ? quiet + 1 : 0;
    out.longestQuiet = math.max(out.longestQuiet, quiet);
  }

  while (sim.snapshot.status == RunStatus.running) {
    for (final command in collector.decide(sim.snapshot, collectRng)) {
      count(sim.submit(command).events, sim.snapshot.tick, sim.snapshot);
    }
    final snap = sim.snapshot;
    final tick = snap.tick;
    if (tick > 0 && tick % b.ticksPerEpoch == 0) {
      close(snap);
      e = EpochStats();
      out.epochs.add(e);
    }
    if (snap.genes.any((g) => g.affordable)) {
      e.affordableTicks++;
      if (usefulGenes(snap, c) > 0) e.usefulTicks++;
    }
    for (final command in policy.decide(snap, events, rng)) {
      count(sim.submit(command).events, tick, sim.snapshot);
    }
    final r = sim.step();
    events = r.events;
    e.ticks++;
    e.passive += sim.snapshot.epIncome.perTick;
    for (final region in sim.snapshot.regions) {
      for (final p in region.populations) {
        if (p.species != SpeciesId.player) continue;
        for (final x in p.lastTick) {
          if (x.kind == CauseKind.births) {
            e.births += x.amount;
          } else if (x.amount < 0) {
            e.deaths[x.kind.id] = (e.deaths[x.kind.id] ?? 0) - x.amount;
          }
        }
      }
    }
    count(events, tick, sim.snapshot);
  }
  final s = sim.snapshot;
  close(s);
  final outcome = s.outcome!;
  out
    ..civilization = outcome.tier == Tier.civilization
    ..extinct = outcome.tier == Tier.extinct
    ..endEpoch = s.tick ~/ b.ticksPerEpoch
    ..knowledge = s.society?.knowledge ?? 0
    ..endEp = s.ep
    ..build = buildOf([for (final g in s.genes) if (g.display == GeneDisplay.owned || g.display == GeneDisplay.dropping) g.id.value]);
  return out;
}

Future<List<PacingRun>> pacingAll(Map<String, String> files, List<Job> jobs, {int? isolates}) async {
  final workers = math.max(1, math.min(isolates ?? Platform.numberOfProcessors, jobs.length));
  final done = await Future.wait([
    for (var w = 0; w < workers; w++)
      Isolate.run(() {
        final c = ContentCatalog.fromFiles(files);
        return [for (var i = w; i < jobs.length; i += workers) (i, playPacing(c, jobs[i]))];
      }),
  ]);
  final byIndex = {for (final list in done) for (final (i, r) in list) i: r};
  return [for (var i = 0; i < jobs.length; i++) byIndex[i]!];
}

double _mean(Iterable<num> xs) => xs.isEmpty ? double.nan : xs.fold<num>(0, (a, x) => a + x) / xs.length;
String _n(double x, [int d = 0]) => x.isNaN ? '–' : x.toStringAsFixed(d);

/// The whole report: one row per policy, then each policy epoch by epoch.
String pacingReport(List<PacingRun> runs, {required ContentCatalog content, required String command, bool timeline = true}) {
  final out = StringBuffer()
    ..writeln('# Pacing report')
    ..writeln()
    ..writeln('`$command` · content ${content.contentVersion} (${content.contentHash}) · ${runs.length} runs')
    ..writeln()
    ..writeln('| Policy | Runs | Civ | Extinct | Extinct by e5 | Extinct epoch min / med | EP left (med) | Price paid e15+ (med) | Buys | Buys e15+ | Drops e15+ | Useful choice e15+ (ticks) | Quiet epochs (med / p90) | Offers | Tempting: card / with drawback |')
    ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|');
  final policies = [for (final p in pacingPolicyNames) if (runs.any((r) => r.job.policy == p)) p];
  final origins = {for (final r in runs) r.job.origin};
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    final dead = rs.where((r) => r.extinct).toList();
    final offers = [for (final r in rs) ...r.offers];
    final late = [for (final r in rs) ...r.epochs.skip(14)];
    out.writeln('| $p | ${rs.length} | ${pct(rs.where((r) => r.civilization).length, rs.length)} | ${pct(dead.length, rs.length)} | '
        '${pct(dead.where((r) => r.endEpoch < 5).length, rs.length)} | '
        '${dead.isEmpty ? '–' : '${dead.map((r) => r.endEpoch).reduce(math.min) + 1} / ${_n(median([for (final r in dead) r.endEpoch + 1]))}'} | '
        '${_n(median([for (final r in rs) r.endEp]))} | ${_n(median([for (final r in rs) ...r.latePrices]))} | '
        '${_n(_mean([for (final r in rs) r.epochs.fold(0, (a, e) => a + e.buys)]), 1)} | '
        '${_n(_mean([for (final r in rs) r.epochs.skip(14).fold(0, (a, e) => a + e.buys)]), 1)} | '
        '${_n(_mean([for (final r in rs) r.epochs.skip(14).fold(0, (a, e) => a + e.drops)]), 1)} | '
        '${pct(late.fold(0, (a, e) => a + e.usefulTicks), late.fold(0, (a, e) => a + e.ticks))} | '
        '${_n(median([for (final r in rs) r.longestQuiet]))} / ${_n(quantile([for (final r in rs) r.longestQuiet], 0.9))} | '
        '${_n(offers.length / rs.length, 1)} | ${pct(offers.where((o) => o.card).length, offers.length)} / ${pct(offers.where((o) => o.tempting).length, offers.length)} |');
  }
  out
    ..writeln()
    ..writeln('| Policy | ${origins.map((o) => '$o civ / extinct').join(' | ')} | Society epoch | Knowledge at the end, no Civilization (med) | Civ epoch med / p90 | Civ with 1 / 2 / 3+ regions | Winning builds |')
    ..writeln('|---|${origins.map((_) => '---|').join()}---|---|---|---|---|');
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    final civ = [for (final r in rs) if (r.stageEpoch['civilization'] case final e?) e + 1];
    final at = [for (final r in rs) ?r.civRegions];
    final builds = <String, int>{};
    for (final r in rs.where((r) => r.civilization)) {
      builds[r.build] = (builds[r.build] ?? 0) + 1;
    }
    out.writeln('| $p | ${[
      for (final o in origins)
        () {
          final x = rs.where((r) => r.job.origin == o).toList();
          return '${pct(x.where((r) => r.civilization).length, x.length)} / ${pct(x.where((r) => r.extinct).length, x.length)}';
        }(),
    ].join(' | ')} | ${_n(median([for (final r in rs) if (r.stageEpoch['society'] case final e?) e + 1]))} | ${_n(median([for (final r in rs) if (!r.civilization && r.stageEpoch.containsKey('society')) r.knowledge]))} | '
        '${_n(median(civ))} / ${_n(quantile(civ, 0.9))} | ${[for (final n in [1, 2, 3]) pct(at.where((x) => n == 3 ? x >= 3 : n == 2 ? x == 2 : x <= 1).length, at.length)].join(' / ')} | ${builds.entries.map((e) => '${e.key} ${e.value}').join(', ')} |');
  }
  if (!timeline) return out.toString();
  for (final p in policies) {
    final rs = runs.where((r) => r.job.policy == p).toList();
    out
      ..writeln()
      ..writeln('## $p, epoch by epoch (means over living runs; EP unspent and population are medians)')
      ..writeln()
      ..writeln('| Epoch | Alive | EP in: passive / bonus | EP unspent | Affordable / with a reason | Buys | Drops | Population | Regions | Deaths: hunger / heat / cold / event / predation / transit / mutation | Offers (tempting) | Events per 100 runs | Stage arrivals |')
      ..writeln('|---|---|---|---|---|---|---|---|---|---|---|---|---|');
    for (var e = 0; e < content.balance.epochsPerEra; e++) {
      final es = [for (final r in rs) if (r.epochs.length > e && r.epochs[e].ticks > 0) r.epochs[e]];
      if (es.isEmpty) break;
      double death(String k) => _mean([for (final x in es) x.deaths[k] ?? 0]);
      final ev = <String, int>{};
      for (final x in es.expand((x) => x.events)) {
        ev[x] = (ev[x] ?? 0) + 1;
      }
      final offers = [for (final r in rs) ...r.offers.where((o) => o.epoch == e)];
      final stages = [
        for (final s in ['complex_life', 'society', 'civilization'])
          if (rs.any((r) => r.stageEpoch[s] == e)) '$s ${pct(rs.where((r) => r.stageEpoch[s] == e).length, rs.length)}',
      ];
      out.writeln('| ${e + 1} | ${pct(es.length, rs.length)} | ${_n(_mean([for (final x in es) x.passive]))} / ${_n(_mean([for (final x in es) x.bonus]))} | '
          '${_n(median([for (final x in es) x.epEnd]))} | ${_n(_mean([for (final x in es) x.affordable]), 1)} / ${_n(_mean([for (final x in es) x.useful]), 1)} | '
          '${_n(_mean([for (final x in es) x.buys]), 1)} | ${_n(_mean([for (final x in es) x.drops]), 1)} | ${_n(median([for (final x in es) x.population]))} | '
          '${_n(_mean([for (final x in es) x.regions]), 1)} | '
          '${['hunger', 'heat', 'cold', 'event', 'predation', 'transit', 'mutation'].map((k) => _n(death(k))).join(' / ')} | '
          '${offers.length} (${pct(offers.where((o) => o.tempting).length, offers.length)}) | '
          '${ev.entries.map((x) => '${x.key} ${(100 * x.value / rs.length).round()}').join(', ')} | ${stages.join(', ')} |');
    }
  }
  final offers = [for (final r in runs) ...r.offers];
  if (offers.isNotEmpty) {
    out
      ..writeln()
      ..writeln('## Offers by gene (all policies)')
      ..writeln()
      ..writeln('| Gene | Offers | Tempting | Helps more | Hurts more | No change |')
      ..writeln('|---|---|---|---|---|---|');
    for (final g in {for (final g in content.genes) g.id.value}) {
      final x = offers.where((o) => o.gene == g).toList();
      if (x.isEmpty) continue;
      out.writeln('| $g | ${x.length} | ${pct(x.where((o) => o.tempting).length, x.length)} | ${pct(x.where((o) => o.helped > o.hurt).length, x.length)} | '
          '${pct(x.where((o) => o.hurt > o.helped).length, x.length)} | ${pct(x.where((o) => o.hurt == o.helped).length, x.length)} |');
    }
  }
  return out.toString();
}
