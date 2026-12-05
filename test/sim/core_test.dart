import 'dart:convert';

import 'package:evolution_inc/sim/sim.dart';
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

  test('no command edits the world, in any run status', () {
    const commands = <Command>[
      PlaceLife(RegionId('brimming_basin')),
      BuyGene(GeneId('ember_skin')),
      DropGene(Traits.mobility),
      AnswerOffer(accept: true),
      EndRun(),
    ];
    for (final placed in [false, true]) {
      for (final ended in [false, true]) {
        for (final cmd in commands) {
          final sim = newRun(content);
          if (placed) sim.submit(const PlaceLife(RegionId('brimming_basin')));
          if (placed) sim.step();
          if (ended) sim.submit(const EndRun());
          final before = jsonEncode(sim.worldJson());
          sim.submit(cmd);
          expect(jsonEncode(sim.worldJson()), before, reason: '${cmd.runtimeType} placed=$placed ended=$ended');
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
    final sim = newRun(content)..submit(const PlaceLife(RegionId('brimming_basin')));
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
}
