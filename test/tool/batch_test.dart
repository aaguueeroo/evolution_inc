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
}
