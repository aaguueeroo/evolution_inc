import 'dart:convert';

import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

void main() {
  final content = shippedContent();
  final quiet = quietContent();

  test('a food-limited region settles its stock at the equilibrium share x*', () {
    final sim = newRun(quiet)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..closeAllRoutes();
    sim.run(1200);
    final basin = sim.snapshot.regions.firstWhere((r) => r.id == const RegionId('brimming_basin'));
    expect(basin.stock / basin.capacity, closeTo(equilibriumStockShare(quiet.balance), 0.01));
  });

  test('growth then crash: the stock buffer is eaten, then the population settles', () {
    final sim = newRun(quiet)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..closeAllRoutes();
    var peak = 0.0;
    sim.run(1200, (r) => peak = peak > r.snapshot.playerTotal ? peak : r.snapshot.playerTotal);
    final settled = sim.snapshot.playerTotal;
    expect(peak, greaterThan(settled * 1.1));
    final before = sim.snapshot.playerTotal;
    sim.run(100);
    expect((sim.snapshot.playerTotal - before).abs() / before, lessThan(0.02));
  });

  test('relabel: two identical species with swapped indices mirror bit for bit', () {
    // Rival randomness off: each rival draws from a stream named by its id,
    // so only the ecology is compared here (the rivals' by-id relabel test
    // is in rivals_test.dart).
    final twins = twinRivalContent(
      edit: (r, i) => r['ai'] = {...r['ai'] as Map, 'noise': 0},
      balance: (j) => j['kFree'] = 0.0,
    );
    Simulation world({required bool swapped}) {
      final sim = newRun(twins, seed: 3)..submit(const PlaceLife(RegionId('folded_ridges')));
      sim.put(swapped ? 2 : 1, 'brimming_basin', 30);
      sim.put(swapped ? 1 : 2, 'brimming_basin', 12);
      return sim;
    }

    final a = world(swapped: false), b = world(swapped: true);
    for (var t = 0; t < 600; t++) {
      a.step();
      b.step();
      for (final r in twins.regions) {
        expect(a.sizeOf(1, r.id.value), b.sizeOf(2, r.id.value), reason: 'tick $t ${r.id.value}');
        expect(a.sizeOf(2, r.id.value), b.sizeOf(1, r.id.value), reason: 'tick $t ${r.id.value}');
        expect(a.sizeOf(0, r.id.value), b.sizeOf(0, r.id.value), reason: 'tick $t ${r.id.value}');
      }
    }
  });

  test('a climate shift reverses who holds a region', () {
    final twins = twinRivalContent(edit: (r, i) => r['baseLevels'] = {'cold_resistance': 2}, shiftEveryEpochs: 1000);
    final sim = newRun(twins, seed: 5)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim
      ..closeAllRoutes()
      ..put(1, 'brimming_basin', 20)
      ..run(300);
    // Both still live there; the player leads and would exclude the rival.
    expect(sim.sizeOf(1, 'brimming_basin'), greaterThan(0));
    expect(sim.sizeOf(0, 'brimming_basin'), greaterThan(sim.sizeOf(1, 'brimming_basin')));
    sim.state.region(const RegionId('brimming_basin')).temperature = -2;
    sim.run(1500);
    expect(sim.sizeOf(1, 'brimming_basin'), greaterThan(sim.sizeOf(0, 'brimming_basin')));
  });

  test('mobility pays on rugged ground and costs on open ground', () {
    final twins = twinRivalContent(
      edit: (r, i) => r['baseLevels'] = {'mobility': i == 0 ? 0 : 2},
    );
    final sim = newRun(twins, seed: 8)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim
      ..closeAllRoutes()
      ..put(1, 'folded_ridges', 20)
      ..put(2, 'folded_ridges', 20)
      ..put(1, 'glare_flats', 20)
      ..put(2, 'glare_flats', 20)
      ..run(1400);
    expect(sim.sizeOf(2, 'folded_ridges'), greaterThan(sim.sizeOf(1, 'folded_ridges')), reason: 'rugged: mobile wins');
    expect(sim.sizeOf(1, 'glare_flats'), greaterThan(sim.sizeOf(2, 'glare_flats')), reason: 'open: immobile wins');
  });

  test('at rest nothing migrates (MIG_GAIN < 1, static world)', () {
    final calm = twinRivalContent(shiftEveryEpochs: 1000, epochsPerEra: 100, quiet: true);
    final sim = newRun(calm, seed: 2)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim.run(3000);
    var moved = 0.0;
    sim.run(500, (r) {
      for (final region in r.snapshot.regions) {
        for (final p in region.populations) {
          for (final c in p.lastTick) {
            if (c.kind == CauseKind.migrationIn || c.kind == CauseKind.migrationOut) moved += c.amount.abs();
          }
        }
      }
    });
    expect(moved, 0);
  });

  test('a fully fed population shrinking from cold stress leaves (C35)', () {
    final sim = newRun(content, seed: 4)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim.state.region(const RegionId('brimming_basin')).temperature = -2;
    var left = 0.0;
    sim.run(30, (r) {
      final basin = r.snapshot.regions.firstWhere((x) => x.id == const RegionId('brimming_basin'));
      for (final c in basin.populations.expand((p) => p.lastTick)) {
        if (c.kind == CauseKind.migrationOut) left += -c.amount;
      }
    });
    expect(left, greaterThan(0));
    expect(sim.sizeOf(0, 'folded_ridges') + sim.sizeOf(0, 'glare_flats') + sim.sizeOf(0, 'cinder_terraces'), greaterThan(0));
  });

  test('two flows founding one empty region: the founders are fully fed next tick (OI-30)', () {
    final sim = newRun(content, seed: 12)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim.put(0, 'cinder_terraces', 30);
    for (final id in ['brimming_basin', 'cinder_terraces']) {
      sim.state.region(RegionId(id)).temperature = -2;
    }
    var founded = false;
    for (var t = 0; t < 120 && !founded; t++) {
      final r = sim.step();
      final flats = r.snapshot.regions.firstWhere((x) => x.id == const RegionId('glare_flats'));
      final arrivals = flats.populations.expand((p) => p.lastTick).where((c) => c.kind == CauseKind.migrationIn).map((c) => c.ref).toSet();
      founded = arrivals.length == 2;
    }
    expect(founded, isTrue, reason: 'both neighbors should found Glare Flats in the same tick');
    final next = sim.step().snapshot.regions.firstWhere((x) => x.id == const RegionId('glare_flats'));
    expect(next.populations.first.fed, 1);
  });

  test('every report explains its change, and a dying run saves without NaN', () {
    final sim = newRun(content, seed: 6)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..closeAllRoutes();
    for (final r in sim.state.regions) {
      r.temperature = 2;
    }
    final reports = <PopulationChanged>[];
    StepResult? last;
    for (var i = 0; i < content.balance.eraTicks && sim.snapshot.status == RunStatus.running; i++) {
      last = sim.step();
      reports.addAll(last.events.whereType<PopulationChanged>());
    }
    expect(last!.events.whereType<RunEnded>().single.outcome, RunOutcome.extinct);
    expect(reports, isNotEmpty);
    for (final p in reports) {
      final sum = p.causes.fold(0.0, (a, c) => a + c.amount);
      expect(sum, closeTo(p.to - p.from, 1e-6 * (p.from.abs() + 1)));
    }
    expect(() => jsonEncode(sim.toSave()), returnsNormally);
  });

  test('with migration on, every report explains its change, founding included', () {
    for (final seed in [1, 2, 3]) {
      final sim = newRun(content, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));
      var founded = 0;
      for (var i = 0; i < content.balance.eraTicks && sim.snapshot.status == RunStatus.running; i++) {
        final before = {for (final r in sim.state.playerSpecies.populations) r.region.id};
        final r = sim.step();
        founded += sim.state.playerSpecies.populations.where((p) => !before.contains(p.region.id)).length;
        for (final p in r.events.whereType<PopulationChanged>()) {
          final sum = p.causes.fold(0.0, (a, c) => a + c.amount);
          expect(sum, closeTo(p.to - p.from, 1e-6 * (p.to.abs() + 1)), reason: 'seed $seed tick ${sim.state.tick} ${p.region.value}');
        }
      }
      expect(founded, greaterThan(0), reason: 'seed $seed founded no population');
    }
  });
}
