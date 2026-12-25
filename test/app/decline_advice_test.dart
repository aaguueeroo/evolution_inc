import 'package:evolution_inc/app/decline_advice.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';
import 'achievements/era_harness.dart';

void main() {
  const heat = Cause(CauseKind.heat, -30), hunger = Cause(CauseKind.hunger, -30);
  final hot = [for (final r in testContent.regions) if (r.temperature > 0) r.id.value];
  final mild = [for (final r in testContent.regions) if (r.temperature == 0) r.id.value];

  /// What is advised, with [regions] lived in, all of them hungry, and
  /// [genes] owned.
  List<String> advice(StagedEra e, Cause? cause, List<String> regions, [List<String> genes = const []]) {
    e
      ..liveIn(regions)
      ..own(genes);
    for (final p in e.player.populations) {
      p.last = TickResult(
        sizeLastTick: p.size,
        fed: 0.4,
        rate: 0,
        gathered: 0.4 * p.size * testContent.balance.u0,
        foragingLoss: 0,
        privateFood: 0,
        preyFood: 0,
        takenByOthers: 0,
        causes: const [],
      );
    }
    e.see();
    return [for (final g in genesAgainst(cause, e.sim.snapshot, testContent)) g.id.value];
  }

  test('only a gene that answers the cause, can be had soon and helps more than it hurts', () {
    final e = StagedEra(origin: 'earth');
    expect(advice(e, heat, [hot.first]), ['ember_skin'], reason: 'Heat Vents needs it first');
    expect(advice(e, heat, [hot.first], ['ember_skin']), isNot(contains('ember_skin')));
    expect(advice(e, heat, [hot.first, ...mild.take(2)]), isEmpty, reason: 'it costs the other two food');
    expect(advice(e, const Cause(CauseKind.event, -30, 'eruption'), [hot.first]), isEmpty);
    expect(advice(e, null, [hot.first]), isEmpty);
    expect(advice(e, heat, [hot.first]), isNotEmpty);
    e.sim.submit(const BuyGene(GeneId('ember_skin')));
    expect([for (final g in genesAgainst(heat, e.sim.snapshot, testContent)) g.id.value], ['ember_skin'], reason: 'on its way');
  });

  test('a gene to drop is one no land the species lives in needs, now or in the climate to come', () {
    final e = StagedEra(origin: 'earth');
    GeneId? spare(List<String> regions, List<String> genes) {
      advice(e, hunger, regions, genes);
      return spareGene(e.sim.snapshot, testContent);
    }

    expect(spare(mild.take(1).toList(), ['ember_skin'])?.value, 'ember_skin');
    expect(spare([hot.first], ['ember_skin']), isNull);
    expect(spare(mild.take(1).toList(), ['slow_burn']), isNull, reason: 'it saves food itself');
    expect(spare(mild.take(1).toList(), []), isNull);
  });

  test('dropping a resistance says how many it would leave to the heat or the cold, now or in the climate to come', () {
    final e = StagedEra(origin: 'air')..own(['ember_skin']);
    DropCost? cost(List<String> regions, String gene) {
      e.liveIn(regions);
      e.see();
      return dropCost(testContent.geneById[GeneId(gene)]!, e.sim.snapshot, testContent);
    }

    final cool = [for (final r in testContent.regions) if (r.temperature <= 0) r.id.value];
    expect(cost([...hot.take(2), ...cool.take(1)], 'ember_skin'), (kind: CauseKind.heat, populations: 2, event: null));
    expect(cost(cool, 'ember_skin'), isNull);
    expect(cost(hot, 'slow_burn'), isNull);
    e.state.events.add(EventInstance(
      id: 90,
      def: testContent.eventById[const EventId('warm_pulse')]!,
      target: const EventTargetRef.world(),
      startEpoch: 1,
      phase: EventPhase.warned,
    ));
    expect(cost(mild.take(1).toList(), 'ember_skin'), (kind: CauseKind.heat, populations: 1, event: const EventId('warm_pulse')));
  });

  group('a resistance is not spare while an event only hides the heat or the cold it is for:', () {
    final regions = testContent.regions;
    for (final (event, gene, land) in [
      ('long_winter', 'ember_skin', regions.firstWhere((r) => r.temperature == 1)),
      ('warm_pulse', 'frost_lattice', regions.firstWhere((r) => r.temperature == -1)),
      ('long_winter', 'frost_lattice', regions.firstWhere((r) => r.temperature == 0)),
      ('warm_pulse', 'ember_skin', regions.firstWhere((r) => r.temperature == 0)),
    ]) {
      for (final phase in [EventPhase.warned, EventPhase.active]) {
        test('$gene in ${land.id.value}, $event ${phase.name}', () {
          final e = StagedEra(origin: 'earth');
          e.state.events.add(EventInstance(
            id: 90,
            def: testContent.eventById[EventId(event)]!,
            target: const EventTargetRef.world(),
            startEpoch: 1,
            phase: phase,
          ));
          advice(e, hunger, [land.id.value], [gene]);
          expect(spareGene(e.sim.snapshot, testContent), isNull);
        });
      }
    }
  });
}
