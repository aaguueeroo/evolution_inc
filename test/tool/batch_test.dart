// Whole eras by the dozen: more than the default 30 s on a busy machine.
@Timeout(Duration(minutes: 3))
library;

import 'package:evolution_inc/app/decline_watch.dart';
import 'package:evolution_inc/app/gene_advice.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/batch/policies.dart';
import '../../tool/batch/report.dart';
import '../../tool/batch/runner.dart';
import '../sim/helpers/content_files.dart';

void main() {
  final files = shippedContentFiles();
  final content = ContentCatalog.fromFiles(files);
  final jobs = jobsFor(origins: ['water', 'fire'], policies: policyNames, build: 'auto', seeds: 2);

  test('the same command line gives the same report, however the work is split', () async {
    final a = await runAll(files, jobs, isolates: 1);
    final z = await runAll(files, jobs, isolates: 3);
    final ra = markdownReport(a, content: content, command: 'test');
    expect(markdownReport(z, content: content, command: 'test'), ra);
    expect(csvReport(z), csvReport(a));
    expect(markdownReport(await runAll(files, jobs, isolates: 1), content: content, command: 'test'), ra);
  });

  test('the report covers E3, E5, E6, E7 and E8, and every run is in the CSV', () async {
    final runs = await runAll(files, jobs, isolates: 2);
    final report = markdownReport(runs, content: content, command: 'test');
    for (final heading in ['## E3', '## E5', '## E6', '## E7', '## E8', '## Extinction risk', '## Outcomes by policy']) {
      expect(report, contains(heading));
    }
    expect(csvReport(runs).split('\n'), hasLength(jobs.length + 1));
    expect(runs.fold(0, (a, r) => a + r.unexplained), 0);
  });

  test('policies collect pickups with their own chance; the options override it', () async {
    Future<double> share(String policy, {double? collect, bool late = false}) async {
      final runs = await runAll(files,
          jobsFor(origins: ['water', 'fire'], policies: [policy], build: 'auto', seeds: 2, collect: collect, collectLate: late),
          isolates: 2);
      int sum(int Function(EpBooks) of) => runs.fold(0, (a, r) => a + of(r.ep));
      return sum((e) => e.collected) / sum((e) => e.appeared);
    }

    // About 110 pickups each, the same ones on every run of the test.
    for (final MapEntry(key: policy, value: chance) in PickupCollector.byPolicy.entries) {
      expect(await share(policy), closeTo(chance, 0.12), reason: policy);
    }
    expect(await share('competent', collect: 0), 0);
    // All but those still on the map when the era ends.
    expect(await share('idle', collect: 1, late: true), greaterThan(0.9));
  });

  test('a level other than Gentle is named in the report, the CSV and the job; Gentle reads as before levels', () async {
    List<Job> at(Difficulty d) => jobsFor(origins: ['water'], policies: ['idle'], build: 'auto', seeds: 1, difficulty: d);
    expect(at(Difficulty.gentle).single.key, 'water/idle/-/1');
    expect(at(Difficulty.harsh).single.key, 'water/idle/-/1/harsh');
    final gentle = await runAll(files, at(Difficulty.gentle), isolates: 1);
    final harsh = await runAll(files, at(Difficulty.harsh), isolates: 1);
    expect(csvReport(gentle), isNot(contains('gentle')));
    expect(csvReport(harsh).split('\n').map((l) => l.split(',').last), ['difficulty', 'harsh']);
    expect(markdownReport(gentle, content: content, command: 'test'), isNot(contains('difficulty')));
    expect(markdownReport(harsh, content: content, command: 'test'), contains('difficulty harsh'));
  });

  test('benchmark: a headless era takes well under a second', () {
    final sim = Simulation.newRun(content, const NewRunParams(origin: OriginId('water'), seed: 4))
      ..submit(const PlaceLife(RegionId('brimming_basin')));
    final watch = Stopwatch()..start();
    var steps = 0;
    while (sim.snapshot.status == RunStatus.running) {
      sim.step();
      steps++;
    }
    expect(steps, content.balance.eraTicks);
    expect(watch.elapsedMilliseconds, lessThan(1000));
  });

  test('the competent policy skips a build gene its preview says hurts more populations than it helps', () {
    // Air on open ground: more Mobility only costs food there.
    final sim = Simulation.newRun(content, const NewRunParams(origin: OriginId('air'), seed: 3));
    sim.submit(const PlaceLife(RegionId('brimming_basin')));
    sim.step();
    final snap = sim.snapshot;
    final rowing = snap.genes.firstWhere((g) => g.id == const GeneId('rowing_cilia'));
    expect(rowing.preview!.hurt, greaterThan(rowing.preview!.helped));
    final wide = CompetentPolicy(content, const OriginId('air'), 'wide');
    expect(wide.wishList(snap), isNot(contains('rowing_cilia')));
  });

  test('the advised policy develops the first good pick; a pick\'s card always says something good of it', () {
    final sim = Simulation.newRun(content, const NewRunParams(origin: OriginId('earth'), difficulty: Difficulty.normal, seed: 5));
    sim.submit(PlaceLife(sim.snapshot.startRegions.first.region));
    final policy = AdvisedPolicy(content);
    final watch = DeclineWatch();
    var events = <SimEvent>[];
    var bought = 0;
    while (sim.snapshot.status == RunStatus.running) {
      final s = sim.snapshot;
      watch.observe(StepResult(s, events));
      final picks = bestPicks(s, content, decline: watch.current);
      expect(picks.length, lessThanOrEqualTo(3));
      for (final (:gene, kind: _) in picks) {
        expect(geneMark(gene, s)!.kind, isNot(anyOf(GeneMarkKind.hurts, GeneMarkKind.same)), reason: '${gene.id.value} at ${s.tick}');
      }
      for (final command in policy.decide(s, events, PolicyRandom(1))) {
        if (command is BuyGene) {
          expect(command.gene, picks.first.gene.id, reason: 'at ${s.tick}');
          bought++;
        }
        sim.submit(command);
      }
      events = sim.step().events;
    }
    expect(bought, greaterThan(5));
  });

  test('who follows the advice does better than who reads the genes, and far better than who buys none', () async {
    Future<double> score(String policy) async {
      final runs = await runAll(files,
          jobsFor(origins: [for (final o in content.origins) o.id.value], policies: [policy], build: 'auto', seeds: 3, difficulty: Difficulty.normal),
          isolates: 3);
      return runs.fold(0, (a, r) => a + r.score) / runs.length;
    }

    final idle = await score('idle'), reader = await score('reader'), advised = await score('advised');
    expect(advised, greaterThan(reader));
    expect(reader, greaterThan(idle));
  });
}
