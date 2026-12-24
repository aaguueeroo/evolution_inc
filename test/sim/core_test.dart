import 'dart:convert';

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/systems/core_systems.dart' show mergeCauses;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';

void main() {
  final content = shippedContent();

  test('a new run waits for placement with full stocks and the origin bias', () {
    final s = newRun(content, origin: 'fire').snapshot;
    expect(s.status, RunStatus.awaitingPlacement);
    expect(s.tick, 0);
    expect(s.species.first.levels[Traits.heatResistance], 1);
    for (final r in s.regions) {
      expect(r.stock, r.capacity);
    }
    expect(s.startRegions.map((r) => r.region.value), ['cinder_terraces', 'furnace_spires']);
  });

  test('life only by placement: before PlaceLife, step() changes nothing', () {
    final sim = newRun(content);
    final before = jsonEncode(sim.toSave());
    expect(sim.step().events, isEmpty);
    expect(jsonEncode(sim.toSave()), before);
    expect(sim.snapshot.species.first.present, isFalse);
  });

  test('determinism: same seed, origin and commands give the same run', () {
    Simulation play() {
      final sim = newRun(content, seed: 1234);
      sim.submit(const PlaceLife(RegionId('brimming_basin')));
      for (var i = 0; i < 300; i++) {
        sim.step();
      }
      return sim;
    }

    expect(jsonEncode(play().toSave()), jsonEncode(play().toSave()));
  });

  test('no command edits the world, in any run status, at any level', () {
    const commands = <Command>[
      PlaceLife(RegionId('brimming_basin')),
      BuyGene(GeneId('ember_skin')),
      DropGene(Traits.mobility),
      AnswerOffer(accept: true),
      CollectPickup(1), // the start region's
      CollectPickup(99),
      EndRun(),
    ];
    for (final level in Difficulty.values) {
      for (final (placed, ended) in [(false, false), (false, true), (true, false), (true, true)]) {
        for (final cmd in commands) {
          final sim = newRun(content, difficulty: level);
          if (placed) sim.submit(const PlaceLife(RegionId('brimming_basin')));
          if (placed) sim.step();
          if (ended) sim.submit(const EndRun());
          final before = jsonEncode(sim.worldJson());
          // Twice: the second time most have nothing left to act on.
          for (var i = 0; i < 2; i++) {
            sim.submit(cmd);
            expect(jsonEncode(sim.worldJson()), before, reason: '${cmd.toJson()} ${level.id} placed=$placed ended=$ended');
          }
        }
      }
    }
  });

  test('commands are rejected with the reason that applies', () {
    RejectionReason? reason(Simulation sim, Command c) =>
        sim.submit(c).events.whereType<CommandRejected>().firstOrNull?.reason;

    final sim = newRun(content, origin: 'fire');
    expect(reason(sim, const BuyGene(GeneId('ember_skin'))), RejectionReason.notRunning);
    expect(reason(sim, const PlaceLife(RegionId('pale_crown'))), RejectionReason.invalidStartRegion);
    expect(reason(sim, const PlaceLife(RegionId('cinder_terraces'))), isNull);
    expect(sim.snapshot.status, RunStatus.running);
    expect(reason(sim, const PlaceLife(RegionId('cinder_terraces'))), RejectionReason.notAwaitingPlacement);
    expect(reason(sim, const AnswerOffer(accept: true)), RejectionReason.noOffer);
    expect(reason(sim, const DropGene(Traits.heatResistance)), RejectionReason.nothingToDrop);
    expect(reason(sim, const CollectPickup(1)), RejectionReason.noPickup);
    expect(reason(sim, const EndRun()), isNull);
    expect(reason(sim, const EndRun()), RejectionReason.alreadyEnded);
  });

  test('ending the run scores it and records the outcome', () {
    final sim = newRun(content)..submit(const PlaceLife(RegionId('brimming_basin')));
    final ended = sim.submit(const EndRun()).events.whereType<RunEnded>().single;
    expect(ended.outcome, RunOutcome.endedByPlayer);
    expect(ended.tier, Tier.survivor);
    expect(sim.snapshot.outcome!.score, ended.score);
    expect(sim.snapshot.status, RunStatus.ended);
  });

  test('an era ends after its last tick and counts every epoch', () {
    // Seed 11: with nothing bought, this start outlives both Long Winters.
    final sim = newRun(content, seed: 11)..submit(const PlaceLife(RegionId('brimming_basin')));
    final b = content.balance;
    StepResult? last;
    for (var i = 0; i < b.eraTicks; i++) {
      last = sim.step();
    }
    expect(last!.events.whereType<RunEnded>().single.outcome, RunOutcome.eraEnd);
    expect(sim.snapshot.outcome!.epochsSurvived, b.epochsPerEra);
    expect(sim.step().events, isEmpty);
  });

  test('snapshots are immutable', () {
    final s = newRun(content).snapshot;
    expect(() => s.regions.add(s.regions.first), throwsUnsupportedError);
    expect(() => s.species.first.levels[Traits.mobility] = 3, throwsUnsupportedError);
  });

  test('the log keeps one population line per region and epoch, the player\'s only, with causes that add up', () {
    final sim = newRun(content);
    sim.submit(PlaceLife(sim.snapshot.startRegions.first.region));
    final perEpoch = content.balance.ticksPerEpoch;
    var reports = 0;
    for (var t = 0; t < perEpoch * 8 && sim.snapshot.status == RunStatus.running; t++) {
      reports += sim.step().events.whereType<PopulationChanged>().length;
    }
    final lines = [for (final l in sim.snapshot.log) if (l.event is PopulationChanged) (l.tick, l.event as PopulationChanged)];
    expect(lines, isNotEmpty);
    expect(lines.length, lessThan(reports), reason: 'reports fold');
    final seen = <(int, RegionId)>{};
    for (final (tick, e) in lines) {
      expect(e.species, SpeciesId.player);
      expect(seen.add((tick ~/ perEpoch, e.region)), isTrue, reason: 'one line per region and epoch');
      final sum = e.causes.fold(0.0, (a, c) => a + c.amount);
      expect(sum, closeTo(e.to - e.from, 1e-6 * (1 + e.to.abs())));
    }
  });

  test('mergeCauses sums by kind and ref and drops zero sums', () {
    final merged = mergeCauses(
      const [Cause(CauseKind.births, 5), Cause(CauseKind.hunger, -2), Cause(CauseKind.migrationOut, -1, 'a')],
      const [Cause(CauseKind.births, 3), Cause(CauseKind.hunger, 2), Cause(CauseKind.migrationOut, -1, 'b')],
    );
    expect([for (final c in merged) (c.kind, c.amount, c.ref)], [
      (CauseKind.births, 8.0, null),
      (CauseKind.migrationOut, -1.0, 'a'),
      (CauseKind.migrationOut, -1.0, 'b'),
    ]);
  });
}
