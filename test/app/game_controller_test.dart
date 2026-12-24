import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/tick_scheduler.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';

void main() {
  Duration ms(int n) => Duration(milliseconds: n);

  test('the scheduler steps by TICK_SECONDS / speed, caps a slow frame at 4 and drops the rest', () {
    final s = TickScheduler(tickSeconds: 1);
    expect(s.stepsFor(ms(0), 1), 0); // the first frame only starts the clock
    expect(s.stepsFor(ms(999), 1), 0);
    expect(s.stepsFor(ms(1001), 1), 1);
    expect(s.stepsFor(ms(1501), 2), 1); // 0.5 s at 2×
    expect(s.stepsFor(ms(1751), 4), 1); // 0.25 s at 4×
    expect(s.stepsFor(ms(11751), 4), maxStepsPerFrame); // a 10 s stall
    expect(s.stepsFor(ms(11800), 4), 0); // the stall's time was dropped
  });

  test('the controller starts paused, runs while playing, and publishes once per batch', () {
    final ticks = ManualTicks();
    final c = GameController(content: testContent, seeds: FixedSeeds(), ticks: ticks);
    c.newRun(const OriginId('water'), Difficulty.gentle);
    expect(c.snapshot.value!.status, RunStatus.awaitingPlacement);
    expect(c.clock.value.paused, isTrue);
    c.submit(const PlaceLife(RegionId('brimming_basin')));
    expect(ticks.running, isFalse);

    var notifications = 0;
    c.snapshot.addListener(() => notifications++);
    final events = <SimEvent>[];
    c.events.listen(events.add);
    final step = (testContent.balance.tickSeconds * 1000).round();
    c.play(4);
    expect(ticks.running, isTrue);
    ticks.frame(ms(0));
    ticks.frame(Duration(milliseconds: step)); // 4 steps at 4×
    expect(c.snapshot.value!.tick, 4);
    expect(notifications, 1);
    expect(events.whereType<EpochStarted>(), hasLength(1));

    c.pause();
    expect(ticks.running, isFalse);
    ticks.frame(Duration(milliseconds: 10 * step));
    expect(c.snapshot.value!.tick, 4);
  });

  test('commands apply at once while paused, and the run ending stops the clock', () {
    final ticks = ManualTicks();
    final c = GameController(content: testContent, seeds: FixedSeeds(), ticks: ticks)..newRun(const OriginId('water'), Difficulty.gentle);
    c.submit(const PlaceLife(RegionId('brimming_basin')));
    final r = c.submit(const BuyGene(GeneId('frost_lattice')));
    expect(r.events.whereType<GeneDevelopmentStarted>(), hasLength(1));
    expect(c.snapshot.value!.genes.firstWhere((g) => g.id == const GeneId('frost_lattice')).display, GeneDisplay.developing);
    c.play();
    c.submit(const EndRun());
    expect(c.snapshot.value!.status, RunStatus.ended);
    expect(ticks.running, isFalse);
    expect(c.clock.value.paused, isTrue);
  });

  test('collect pickups automatically: each fading pickup is taken at its last moment, when the setting is on', () async {
    final s = testServices();
    final faded = <PickupExpired>[], taken = <PickupCollected>[];
    s.controller.events.listen((e) {
      if (e is PickupExpired) faded.add(e);
      if (e is PickupCollected && !e.auto) taken.add(e);
    });
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(400);
    expect(faded, isNotEmpty);
    expect(taken, isEmpty);

    await s.settings.update((v) => v.copyWith(collectPickups: true));
    faded.clear();
    s.controller.advance(400);
    expect(faded, isEmpty);
    expect(taken, isNotEmpty);
    expect(taken.every((e) => e.kind == PickupKind.naturalSelection), isTrue);
  });
}
