import 'package:evolution_inc/sim/rules/environment.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';

void main() {
  final content = shippedContent();
  final b = content.balance;

  Simulation placed(int seed) => newRun(content, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));

  test('food books balance every tick over whole eras (asserted in the pipeline)', () {
    for (final seed in [1, 2, 3]) {
      final sim = placed(seed);
      for (var i = 0; i < b.eraTicks; i++) {
        sim.step();
      }
      expect(sim.snapshot.status, RunStatus.ended);
    }
  });

  test('local climate shifts are deterministic and stay within one step of normal', () {
    List<ConditionsChanged> shifts(int seed) {
      final sim = placed(seed);
      final out = <ConditionsChanged>[];
      for (var i = 0; i < b.eraTicks; i++) {
        out.addAll(sim.step().events.whereType<ConditionsChanged>().where((e) => e.cause.kind == CauseKind.climateShift));
      }
      final s = debugStateOf(sim);
      for (final r in s.regions) {
        expect((r.temperature - r.def.temperature).abs(), lessThanOrEqualTo(b.shiftMaxDrift));
        expect((r.food - r.def.food).abs(), lessThanOrEqualTo(b.shiftMaxDrift));
        expect(r.food, inInclusiveRange(1, 5));
      }
      return out;
    }

    final a = shifts(11);
    expect(a, isNotEmpty);
    expect(a.every((e) => e.cause.kind == CauseKind.climateShift && (e.to - e.from).abs() == 1), isTrue);
    expect(shifts(11).map((e) => e.toJson()), a.map((e) => e.toJson()));
  });

  test('the global climate moves every region and is clamped to ±T_EFF_LIMIT', () {
    final s = debugStateOf(placed(5));
    s.events.add(EventInstance(
      id: 1,
      def: content.eventById[const EventId('long_winter')]!,
      target: const EventTargetRef.world(),
      startEpoch: 0,
      phase: EventPhase.active,
    ));
    expect(globalClimate(s), -1);
    final crown = s.region(const RegionId('pale_crown'));
    expect(effectiveDials(s, crown, b).temperature, -3);
    crown.temperature = -2;
    s.events.add(EventInstance(
      id: 2,
      def: content.eventById[const EventId('long_winter')]!,
      target: const EventTargetRef.world(),
      startEpoch: 0,
      phase: EventPhase.active,
    ));
    expect(effectiveDials(s, crown, b).temperature, -b.tEffLimit);
  });

  test('regrowth follows FOOD-3 and spoilage caps the stock when Food drops', () {
    final sim = placed(9);
    final s = debugStateOf(sim);
    final flats = s.region(const RegionId('glare_flats'));
    final cap = b.kCap * flats.food;
    flats.stock = cap / 2;
    sim.step();
    final grow = b.kRegrow * flats.food * (b.regrowFloor + (1 - b.regrowFloor) * 4 * 0.5 * 0.5);
    expect(flats.stock, closeTo(cap / 2 + grow, 1e-9));

    flats.food -= 1;
    sim.step();
    expect(flats.stock, lessThanOrEqualTo(b.kCap * flats.food));
  });
}
