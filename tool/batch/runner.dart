// Plays one scripted run headless and records what the report needs; runs a
// grid of jobs across isolates (architecture §18).

import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:evolution_inc/sim/sim.dart';

import 'policies.dart';

/// The batch report's policies (`tool/simulate.dart`).
const policyNames = ['random', 'greedy', 'competent', 'idle'];

/// With the first-time players of the pacing report (`tool/pacing.dart`).
const pacingPolicyNames = ['random', 'greedy', 'competent', 'reader', 'guided', 'advised', 'idle'];

final class Job {
  const Job(this.origin, this.policy, this.build, this.seed, {this.difficulty = Difficulty.gentle, this.collect, this.collectLate = false});

  final String origin;
  final String policy;

  /// For the competent policy: tall, wide, strong or auto.
  final String build;
  final int seed;
  final Difficulty difficulty;

  /// Chance of collecting each pickup; null for the policy's own.
  final double? collect;

  /// Collect at the last moment, as the accessibility setting does.
  final bool collectLate;

  /// Names the policy's random stream, so an option that doesn't change the
  /// player's purchases stays out of it, and Gentle adds nothing: its streams
  /// are those of batches from before levels.
  String get key => '$origin/$policy/$build/$seed${difficulty == Difficulty.gentle ? '' : '/${difficulty.id}'}';
}

/// EP a run received, by source (stage bonuses aside), and how
/// many pickups it met.
final class EpBooks {
  double passive = 0;
  double newRegions = 0;
  double naturalSelection = 0;

  /// Natural-selection pickups: how many appeared, how many were collected.
  int appeared = 0;
  int collected = 0;

  double get pickups => newRegions + naturalSelection;

  void add(SimEvent e) {
    switch (e) {
      case PickupAppeared(kind: PickupKind.naturalSelection):
        appeared++;
      case PickupCollected(kind: PickupKind.naturalSelection, :final value):
        collected++;
        naturalSelection += value;
      case PickupCollected(kind: PickupKind.newRegion, :final value):
        newRegions += value;
      default:
        break;
    }
  }
}

/// What one run left behind.
final class RunRecord {
  RunRecord({
    required this.job,
    required this.tier,
    required this.maxStage,
    required this.outcome,
    required this.epochs,
    required this.peak,
    required this.score,
    required this.civEpoch,
    required this.endEpoch,
    required this.buys,
    required this.decisions,
    required this.ticks,
    required this.waits,
    required this.buyGaps,
    required this.build,
    required this.reports,
    required this.unexplained,
    required this.ep,
  });

  final Job job;
  final Tier tier;
  final Stage maxStage;
  final RunOutcome outcome;
  final int epochs;
  final double peak;
  final int score;

  /// Epoch Civilization was reached, if it was.
  final int? civEpoch;
  final int endEpoch;
  final int buys;

  /// Purchases, drops and offer answers.
  final int decisions;
  final int ticks;

  /// After each purchase: ticks until a gene was affordable again, with the
  /// era band (0 early, 1 mid, 2 late) of the purchase.
  final List<(int band, int ticks)> waits;

  /// Ticks between consecutive purchases.
  final List<int> buyGaps;

  /// The run's build: which of the tall, wide and strong genes it owned at
  /// the end (E7).
  final String build;

  /// PopulationChanged reports of a change ≥ 10%, and those whose causes
  /// don't add up to the change (E8).
  final int reports;
  final int unexplained;
  final EpBooks ep;

  bool get civilization => tier == Tier.civilization;

  static const csvHeader =
      'origin,policy,build_setting,seed,tier,max_stage,outcome,epochs,peak,score,civ_epoch,end_epoch,buys,decisions,build,reports,unexplained,'
      'ep_passive,ep_new_regions,ep_natural_selection,pickups_appeared,pickups_collected';

  String get csv => [
        job.origin,
        job.policy,
        job.build,
        job.seed,
        tier.id,
        maxStage.id,
        outcome.id,
        epochs,
        peak.toStringAsFixed(1),
        score,
        civEpoch ?? '',
        endEpoch,
        buys,
        decisions,
        build,
        reports,
        unexplained,
        ep.passive.toStringAsFixed(1),
        ep.newRegions.round(),
        ep.naturalSelection.round(),
        ep.appeared,
        ep.collected,
      ].join(',');
}

Policy policyFor(Job j, ContentCatalog c) => switch (j.policy) {
      'random' => RandomPolicy(),
      'greedy' => GreedyPolicy(),
      'competent' => CompetentPolicy(c, OriginId(j.origin), j.build),
      'reader' => ReaderPolicy(c),
      'guided' => ReaderPolicy(c, guided: true),
      'advised' => AdvisedPolicy(c),
      'idle' => IdlePolicy(),
      final p => throw ArgumentError('unknown policy $p'),
    };

/// One of the scripted player's own streams (`policy`, `pickups`): a hash of
/// the job, never the world's seed alone.
int policySeed(Job j, [String stream = 'policy']) {
  var h = 0x811c9dc5;
  for (final unit in '${j.key}#$stream'.codeUnits) {
    h = ((h ^ unit) * 0x01000193) & 0xffffffff;
  }
  return h;
}

String buildOf(Iterable<String> owned) {
  const signature = {
    'tall': {'slow_burn', 'thrift_cells', 'common_larder', 'quiet_metabolism'},
    'wide': {'rowing_cilia', 'stride_frame', 'trail_song', 'cliff_grip'},
    'strong': {'stone_sinew', 'basalt_bulk', 'crag_plates', 'tempered_hide'},
  };
  final set = owned.toSet();
  final kinds = [
    for (final e in signature.entries)
      if (e.value.intersection(set).length >= 2) e.key,
  ];
  return kinds.isEmpty ? 'plain' : kinds.join('+');
}

RunRecord playRun(ContentCatalog c, Job j) {
  final b = c.balance;
  final sim = Simulation.newRun(c, NewRunParams(origin: OriginId(j.origin), difficulty: j.difficulty, seed: j.seed));
  // Every player starts where its origin fits best (fit × reach), ties first.
  final starts = sim.snapshot.startRegions;
  var start = starts.first;
  for (final r in starts.skip(1)) {
    if (r.fit * r.reach > start.fit * start.reach) start = r;
  }
  sim.submit(PlaceLife(start.region));
  final policy = policyFor(j, c);
  final rng = PolicyRandom(policySeed(j));
  final collector = PickupCollector(probability: j.collect ?? PickupCollector.byPolicy[j.policy]!, late: j.collectLate);
  final collectRng = PolicyRandom(policySeed(j, 'pickups'));
  final ep = EpBooks();
  var events = <SimEvent>[];
  var buys = 0, decisions = 0, reports = 0, unexplained = 0;
  int? lastBuy, waitingSince, waitBand;
  int? civEpoch;
  final waits = <(int, int)>[], gaps = <int>[];
  int band(int tick) {
    final x = tick / b.eraTicks;
    return x < b.bandEdges[0] ? 0 : (x < b.bandEdges[1] ? 1 : 2);
  }

  void count(Iterable<SimEvent> es, int tick) {
    for (final e in es) {
      ep.add(e);
      switch (e) {
        case GeneDevelopmentStarted(cause: ProgressSource.bought):
          buys++;
          decisions++;
          if (lastBuy != null) gaps.add(tick - lastBuy!);
          lastBuy = tick;
          waitingSince = tick;
          waitBand = band(tick);
        case GeneDropStarted() || OfferResolved(result: OfferResult.accepted || OfferResult.rejected):
          decisions++;
        case PopulationChanged(:final from, :final to, :final causes):
          if (from > 0 && (to - from).abs() / from >= 0.1) {
            reports++;
            final sum = causes.fold(0.0, (a, x) => a + x.amount);
            if ((sum - (to - from)).abs() > 1e-6 * math.max(1, to.abs())) unexplained++;
          }
        case CivilizationReached(:final tick):
          civEpoch = tick ~/ b.ticksPerEpoch;
        default:
          break;
      }
    }
  }

  while (sim.snapshot.status == RunStatus.running) {
    final tick = sim.snapshot.tick;
    for (final command in collector.decide(sim.snapshot, collectRng)) {
      count(sim.submit(command).events, tick);
    }
    final snap = sim.snapshot;
    if (waitingSince != null && snap.genes.any((g) => g.affordable)) {
      waits.add((waitBand!, tick - waitingSince!));
      waitingSince = null;
    }
    for (final command in policy.decide(snap, events, rng)) {
      count(sim.submit(command).events, tick);
    }
    final r = sim.step();
    events = r.events;
    ep.passive += r.snapshot.epIncome.perTick;
    count(events, tick);
  }
  final out = sim.snapshot.outcome!;
  final owned = [
    for (final g in sim.snapshot.genes)
      if (g.display == GeneDisplay.owned || g.display == GeneDisplay.dropping) g.id.value,
  ];
  return RunRecord(
    job: j,
    tier: out.tier,
    maxStage: out.maxStage,
    outcome: out.outcome,
    epochs: out.epochsSurvived,
    peak: out.peakPopulation,
    score: out.score,
    civEpoch: civEpoch,
    endEpoch: sim.snapshot.tick ~/ b.ticksPerEpoch,
    buys: buys,
    decisions: decisions,
    ticks: sim.snapshot.tick,
    waits: waits,
    buyGaps: gaps,
    build: buildOf(owned),
    reports: reports,
    unexplained: unexplained,
    ep: ep,
  );
}

/// Every job of the grid, in a fixed order.
List<Job> jobsFor({
  required List<String> origins,
  required List<String> policies,
  required String build,
  required int seeds,
  Difficulty difficulty = Difficulty.gentle,
  double? collect,
  bool collectLate = false,
}) =>
    [
      for (final o in origins)
        for (final p in policies)
          for (var s = 1; s <= seeds; s++) Job(o, p, p == 'competent' ? build : '-', s, difficulty: difficulty, collect: collect, collectLate: collectLate),
    ];

/// Runs [jobs] on [isolates] workers; results come back in job order, so the
/// report never depends on scheduling.
Future<List<RunRecord>> runAll(Map<String, String> files, List<Job> jobs, {int? isolates}) async {
  final workers = math.max(1, math.min(isolates ?? Platform.numberOfProcessors, jobs.length));
  if (workers == 1) {
    final c = ContentCatalog.fromFiles(files);
    return [for (final j in jobs) playRun(c, j)];
  }
  final parts = [
    for (var w = 0; w < workers; w++) [for (var i = w; i < jobs.length; i += workers) i],
  ];
  final done = await Future.wait([
    for (final part in parts)
      Isolate.run(() {
        final c = ContentCatalog.fromFiles(files);
        return [for (final i in part) (i, playRun(c, jobs[i]))];
      }),
  ]);
  final byIndex = <int, RunRecord>{
    for (final list in done)
      for (final (i, r) in list) i: r,
  };
  return [for (var i = 0; i < jobs.length; i++) byIndex[i]!];
}
