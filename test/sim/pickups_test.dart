import 'dart:convert';
import 'dart:math' show max;

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/sim/systems/ecology_systems.dart' show DeriveSystem;
import 'package:evolution_inc/sim/systems/pickup_systems.dart';
import 'package:evolution_inc/sim/tick_context.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

// Spec PICK (docs/design/01-systems-spec.md §5.19).
void main() {
  const basin = RegionId('brimming_basin');
  const drift = RegionId('chill_drift');
  final content = shippedContent();
  final b = content.balance;

  ContentCatalog tuned(Map<String, Object> balance) =>
      ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) => j.addAll(balance)));

  /// Every beat gives a pickup.
  final always = tuned({'pickupChance': 1});

  Simulation started({ContentCatalog? c, int seed = 7}) => newRun(c ?? content, seed: seed)..submit(const PlaceLife(basin));

  /// Steps until a pickup of [kind] is on the map and returns it.
  PickupView waitFor(Simulation sim, PickupKind kind) {
    while (true) {
      final p = sim.snapshot.pickups.where((p) => p.kind == kind).firstOrNull;
      if (p != null) return p;
      expect(sim.snapshot.status, RunStatus.running);
      sim.step();
    }
  }

  RejectionReason? rejection(StepResult r) => r.events.whereType<CommandRejected>().firstOrNull?.reason;

  test('a pickup can be collected before each of its ticks, down to the last, and only once', () {
    for (final kind in PickupKind.values) {
      final sim = started(c: always);
      final first = waitFor(sim, kind);
      expect((first.ticksLeft, first.ttlTicks), (b.pickupTtlTicks, b.pickupTtlTicks));
      expect(first.value, first.value.roundToDouble());
      sim.run(b.pickupTtlTicks - 1);
      final last = sim.snapshot.pickups.firstWhere((p) => p.id == first.id);
      expect(last.ticksLeft, 1, reason: kind.id);

      final ep = sim.snapshot.ep;
      final got = sim.submit(CollectPickup(first.id)).events.single as PickupCollected;
      expect((got.pickup, got.kind, got.value, got.auto), (first.id, kind, first.value, false));
      expect(sim.snapshot.ep, ep + first.value);
      expect(sim.snapshot.pickups.where((p) => p.id == first.id), isEmpty);

      expect(rejection(sim.submit(CollectPickup(first.id))), RejectionReason.noPickup);
      expect(sim.snapshot.ep, ep + first.value);
    }
  });

  test('left alone, a new-region pickup pays itself once and a natural-selection one fades', () {
    final sim = started(c: always);
    final settled = waitFor(sim, PickupKind.newRegion);
    final events = <PickupEvent>[];
    sim.run(b.eraTicks, (r) {
      final before = events.length;
      events.addAll(r.events.whereType<PickupEvent>());
      final paid = events.skip(before).whereType<PickupCollected>().fold(0.0, (a, e) => a + e.value);
      expect(paid == 0 || paid % b.epColony == 0, isTrue, reason: 'only new regions pay themselves');
    });
    final auto = events.whereType<PickupCollected>().toList();
    expect(auto.map((e) => e.pickup), contains(settled.id));
    expect(auto.every((e) => e.auto && e.kind == PickupKind.newRegion && e.value == b.epColony), isTrue);
    expect(auto.map((e) => e.region).toSet(), hasLength(auto.length), reason: 'once per region');
    final faded = events.whereType<PickupExpired>().toList();
    expect(faded, isNotEmpty);
    expect(faded.every((e) => e.kind == PickupKind.naturalSelection), isTrue);
    expect(sim.snapshot.status, RunStatus.ended);
    expect(sim.snapshot.pickups, isEmpty);
    expect(sim.snapshot.log.where((l) => l.event is PickupEvent), isEmpty);
  });

  test('natural selection: at each beat, on a settled region, one at a time, worth that tick\'s income', () {
    final sim = started(c: always);
    var seen = 0;
    while (sim.snapshot.status == RunStatus.running) {
      final settled = [for (final p in sim.state.playerSpecies.populations) if (p.settled) p.region.id];
      final tick = sim.snapshot.tick;
      final r = sim.step();
      for (final e in r.events.whereType<PickupAppeared>().where((e) => e.kind == PickupKind.naturalSelection)) {
        seen++;
        expect(tick % b.pickupEveryTicks, 0);
        expect(settled, contains(e.region));
        expect(e.value, max(b.pickupMinEp, (b.pickupIncomeTicks * r.snapshot.epIncome.perTick).floor()));
      }
      final alive = r.snapshot.pickups;
      expect(alive.where((p) => p.kind == PickupKind.naturalSelection).length, lessThanOrEqualTo(1));
      expect(alive.map((p) => p.region).toSet(), hasLength(alive.length), reason: 'one per region');
    }
    expect(seen, b.eraTicks ~/ b.pickupEveryTicks - 1);
  });

  group('where a natural-selection pickup lands', () {
    /// A beat with settled populations in the Basin (no stress) and the
    /// Chill Drift (one level of cold), nothing on the map.
    TickContext beat() {
      final sim = started(c: always)..put(0, drift.value, 40);
      final s = sim.state..tick = b.pickupEveryTicks;
      for (final p in s.playerSpecies.populations) {
        p.settled = true;
      }
      final ctx = TickContext(s, always);
      DeriveSystem().run(ctx);
      return ctx;
    }

    Pickup? draw(TickContext ctx) {
      final before = ctx.state.player.pickups.length;
      PickupSystem().run(ctx);
      return ctx.state.player.pickups.length > before ? ctx.state.player.pickups.removeLast() : null;
    }

    test('moderate stress weighs PICKUP_HARSH_WEIGHT to 1', () {
      final ctx = beat();
      const n = 4000;
      final hits = [for (var i = 0; i < n; i++) draw(ctx)!.region].where((r) => r == drift).length;
      expect(hits / n, closeTo(b.pickupHarshWeight / (b.pickupHarshWeight + 1), 0.03));
    });

    test('never on a region that has one, nor on an unsettled one, nor past PICKUP_MAX_ALIVE', () {
      final ctx = beat();
      final player = ctx.state.player;
      void place(RegionId r) => player.addPickup(PickupKind.newRegion, r, 10, tick: ctx.tick, ttlTicks: b.pickupTtlTicks);
      place(drift);
      expect({for (var i = 0; i < 50; i++) draw(ctx)!.region}, {basin});
      ctx.state.playerSpecies.populationIn(basin)!.settled = false;
      expect(draw(ctx), isNull);

      player.pickups.clear();
      for (final r in always.regions.where((r) => r.id != basin && r.id != drift).take(b.pickupMaxAlive)) {
        place(r.id);
      }
      expect(draw(ctx), isNull);
      player.pickups.removeLast();
      expect(draw(ctx), isNotNull);
    });
  });

  /// A passive run that collects each natural-selection pickup when [when]
  /// says so; the total collected and each tick's world and populations.
  (int, double, List<String>, Set<int>) passive(bool Function(PickupView p) when, {int seed = 7}) {
    final sim = started(seed: seed);
    var n = 0, total = 0.0;
    final worlds = <String>[];
    var last = <int>{};
    while (sim.snapshot.status == RunStatus.running) {
      for (final p in sim.snapshot.pickups.where((p) => p.kind == PickupKind.naturalSelection && when(p))) {
        n++;
        total += (sim.submit(CollectPickup(p.id)).events.single as PickupCollected).value;
      }
      last = {for (final p in sim.snapshot.pickups) p.id};
      sim.step();
      worlds.add(jsonEncode([
        sim.worldJson(),
        for (final sp in sim.state.species) [for (final p in sp.populations) [p.region.id.value, p.size, p.settled]],
      ]));
    }
    return (n, total, worlds, last);
  }

  test('collecting changes only EP, and collecting at the last moment loses nothing', () {
    final (none, _, untouched, _) = passive((p) => false);
    final (many, total, world, _) = passive((p) => true);
    expect((none, many > 10), (0, true));
    expect(world, untouched, reason: 'the same world and populations at every tick');

    final (lateMany, lateTotal, lateWorld, leftOver) = passive((p) => p.ticksLeft == 1);
    expect(lateWorld, untouched);
    // All of them but the ones still on the map when the era ends.
    expect(lateMany + leftOver.length, many);
    if (leftOver.isEmpty) expect(lateTotal, total);
  });

  /// A player who collects some pickups and buys the first gene it can.
  void play(Simulation sim, int untilTick, [List<SimEvent>? out]) {
    while (sim.snapshot.tick < untilTick && sim.snapshot.status == RunStatus.running) {
      for (final p in sim.snapshot.pickups.where((p) => p.id.isOdd && p.ticksLeft < 20)) {
        out?.addAll(sim.submit(CollectPickup(p.id)).events);
      }
      final g = sim.snapshot.tick % 37 == 0 ? sim.snapshot.genes.where((g) => g.affordable).firstOrNull : null;
      if (g != null) out?.addAll(sim.submit(BuyGene(g.id)).events);
      final r = sim.step();
      out?.addAll(r.events);
    }
  }

  test('determinism and replay hold with collections', () {
    final a = started(), z = started();
    final ea = <SimEvent>[], ez = <SimEvent>[];
    play(a, 600, ea);
    play(z, 600, ez);
    expect(ea.whereType<PickupCollected>().where((e) => !e.auto), isNotEmpty);
    expect(jsonEncode([for (final e in ez) e.toJson()]), jsonEncode([for (final e in ea) e.toJson()]));
    expect(jsonEncode(z.toSave()), jsonEncode(a.toSave()));
    final replayed = Simulation.replay(
      content,
      const NewRunParams(origin: OriginId('water'), seed: 7),
      a.state.commandLog,
      untilTick: 600,
    );
    expect(jsonEncode(replayed.toSave()), jsonEncode(a.toSave()));
  });

  test('a save with both kinds on the map continues exactly', () {
    final whole = started(c: always);
    while (whole.snapshot.pickups.map((p) => p.kind).toSet().length < 2) {
      whole.step();
    }
    final saved = (jsonDecode(jsonEncode(whole.toSave())) as Map).cast<String, Object?>();
    final loaded = Simulation.fromSave(always, saved);
    List<Object> shown(Simulation s) => [for (final p in s.snapshot.pickups) (p.id, p.region, p.kind, p.value, p.ticksLeft)];
    expect(shown(loaded), shown(whole));
    final a = <SimEvent>[], z = <SimEvent>[];
    play(whole, 900, a);
    play(loaded, 900, z);
    expect(jsonEncode([for (final e in z) e.toJson()]), jsonEncode([for (final e in a) e.toJson()]));
    expect(jsonEncode(loaded.toSave()), jsonEncode(whole.toSave()));
    // Every pickup event also reads back.
    for (final e in a.whereType<PickupEvent>()) {
      expect(SimEvent.fromJson(e.toJson()).toJson(), e.toJson());
    }
  });
}
