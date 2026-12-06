import 'dart:convert';

import 'package:evolution_inc/sim/rules/derive.dart';
import 'package:evolution_inc/sim/rules/environment.dart';
import 'package:evolution_inc/sim/rules/rivals.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

void main() {
  final content = shippedContent();
  final b = content.balance;
  final t = b.ticksPerEpoch;
  const drifters = RivalId('pale_drifters');
  const stalkers = RivalId('cinder_stalkers');

  Simulation placed(ContentCatalog c, {int seed = 7}) =>
      newRun(c, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));

  test('relabel: with the rivals in the other order, each rival plays out the same, by id', () {
    final swapped = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'rivals.json', (j) {
      j['rivals'] = (j['rivals'] as List).reversed.toList();
    }));
    expect(swapped.rivals.first.id, stalkers);
    for (final seed in [3, 11]) {
      final a = placed(content, seed: seed), z = placed(swapped, seed: seed);
      a.state.stage = Stage.complexLife; // both rivals arrive early and live longer
      z.state.stage = Stage.complexLife;
      String of(Simulation sim, String id) => jsonEncode(sim.state.species.firstWhere((sp) => sp.id.value == id).toJson());
      var arrived = 0;
      while (a.snapshot.status == RunStatus.running) {
        arrived += a.step().events.whereType<RivalArrived>().length;
        z.step();
        for (final id in ['player', drifters.value, stalkers.value]) {
          expect(of(a, id), of(z, id), reason: 'seed $seed tick ${a.state.tick} $id');
        }
      }
      expect(z.snapshot.status, a.snapshot.status);
      expect(arrived, 2);
    }
  });

  test('over many runs each rival arrives in its window, warned, in the best region its normal dials allow', () {
    var arrivals = 0;
    for (var seed = 1; seed <= 24; seed++) {
      final sim = placed(content, seed: seed);
      final early = seed.isEven;
      if (early) sim.state.stage = Stage.complexLife;
      final warned = <RivalId, int>{};
      final due = <RivalId, int>{};
      while (sim.snapshot.status == RunStatus.running) {
        final epoch = sim.state.tick ~/ t;
        if (sim.state.tick % t == 0) {
          // RIV-1 with the stage as B4 sees it (before this tick's T11).
          for (final def in content.rivals) {
            final open = (epoch + 1 >= def.arrivalMinEpoch && sim.state.stage >= def.arrivalMinStage) ||
                epoch + 1 >= def.arrivalMaxEpoch;
            if (open) due.putIfAbsent(def.id, () => epoch + 1);
          }
        }
        final r = sim.step();
        for (final e in r.events) {
          if (e is RivalWarned) {
            expect(e.arrivesAtEpoch, epoch + 1);
            warned[e.rival] = e.arrivesAtEpoch;
          }
          if (e is RivalArrived) {
            arrivals++;
            final def = content.rivals.firstWhere((x) => x.id == e.rival);
            expect(warned[e.rival], epoch, reason: 'seed $seed: ${e.rival.value} arrived unwarned');
            expect(epoch, due[e.rival], reason: 'seed $seed: ${e.rival.value}');
            expect(epoch, inInclusiveRange(def.arrivalMinEpoch, def.arrivalMaxEpoch));
            if (early) expect(epoch, def.arrivalMinEpoch);
            final s = sim.state;
            final sp = s.species[def.index + 1];
            final choices = entryRegions(def, s);
            expect(choices.map((x) => x.id), contains(e.region));
            double score(RegionState x) {
              final u = unitValues(Genome.of(sp, content, epoch), null, effectiveDials(s, x, b), b);
              return u.fit * u.reach;
            }

            final chosen = score(s.region(e.region));
            expect(choices.every((x) => score(x) <= chosen), isTrue, reason: 'seed $seed: ${e.rival.value}');
          }
        }
      }
    }
    expect(arrivals, greaterThan(24));
  });

  test('predation books: prey lose exactly the kills, and the predator eats PRED-3', () {
    for (final strength in [0, 2]) {
      final sim = placed(quietContent())..closeAllRoutes();
      sim
        ..put(0, 'cinder_terraces', 120)
        ..put(1, 'cinder_terraces', 80)
        ..put(2, 'cinder_terraces', 40);
      sim.state.species[1].baseLevels[Traits.strength] = strength;
      final sizes = [120.0, 80.0];
      final exposures = [120.0, 80.0 / (1 + b.kDef * strength)];
      final total = exposures[0] + exposures[1];
      final kills = [
        for (var i = 0; i < 2; i++)
          (sizes[i] * b.predMaxShare) < (b.kPred * 40 * exposures[i] / (total + b.predHalf))
              ? sizes[i] * b.predMaxShare
              : b.kPred * 40 * exposures[i] / (total + b.predHalf),
      ];
      sim.step();
      final region = sim.snapshot.regions.firstWhere((r) => r.id == const RegionId('cinder_terraces'));
      PopulationView pop(String id) => region.populations.firstWhere((p) => p.species.value == id);
      for (final (i, id) in [(0, 'player'), (1, drifters.value)]) {
        final lost = pop(id).lastTick.where((c) => c.kind == CauseKind.predation).single;
        expect(lost.amount, closeTo(-kills[i], 1e-12), reason: '$id strength $strength');
        expect(lost.ref, stalkers.value);
      }
      final hunter = pop(stalkers.value);
      final need = 40 * hunter.upkeepPerCapita;
      final eaten = b.kPreyFood * (kills[0] + kills[1]);
      expect(hunter.preyFood, closeTo(eaten < need ? eaten : need, 1e-12));
      expect(hunter.lastTick.where((c) => c.kind == CauseKind.predation), isEmpty);
    }
  });

  test('the rival AI and free mutations never raise Strength or Efficiency', () {
    final causes = <ProgressSource>{};
    for (var seed = 1; seed <= 16; seed++) {
      final sim = placed(content, seed: seed);
      sim.state.stage = Stage.complexLife;
      while (sim.snapshot.status == RunStatus.running) {
        for (final e in sim.step().events.whereType<RivalEvolved>()) {
          expect(e.trait, isNot(anyOf(Traits.strength, Traits.efficiency)), reason: 'seed $seed');
          final sp = sim.state.species.firstWhere((x) => x.id.value == e.rival.value);
          expect(sp.baseLevels[e.trait], e.level);
          causes.add(e.cause);
        }
      }
    }
    expect(causes, {ProgressSource.adaptation, ProgressSource.freeMutation});
  });

  test('a rival that loses its last population is extinct and never returns', () {
    final sim = placed(quietContent())..closeAllRoutes();
    sim.put(1, 'furnace_spires', b.pMin * 1.5); // a cold species in the hottest region
    final extinct = <SpeciesId>[];
    final arrived = <RivalId>[];
    sim.run(16 * t, (r) {
      extinct.addAll(r.events.whereType<SpeciesExtinct>().map((e) => e.species));
      arrived.addAll(r.events.whereType<RivalArrived>().map((e) => e.rival));
    });
    expect(extinct, [SpeciesId(drifters.value)]);
    expect(sim.state.rivals.first.status, RivalStatus.extinct);
    expect(sim.state.species[1].populations, isEmpty);
    expect(arrived, [stalkers]);
  });
}
