import 'package:evolution_inc/sim/rules/events.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

void main() {
  final content = shippedContent();
  final quiet = quietContent();
  final b = content.balance;
  final t = b.ticksPerEpoch;

  Simulation placed(ContentCatalog c, {int seed = 7}) =>
      newRun(c, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));

  EventInstance schedule(Simulation sim, String event, EventTargetRef target, {int start = 1}) {
    final s = sim.state;
    final inst = EventInstance(
      id: s.nextEventInstance++,
      def: sim.content.eventById[EventId(event)]!,
      target: target,
      startEpoch: start,
      phase: EventPhase.scheduled,
    );
    s.events.add(inst);
    return inst;
  }

  /// Steps until the clock reads [tick]; returns every event on the way.
  List<SimEvent> until(Simulation sim, int tick) {
    final out = <SimEvent>[];
    while (sim.state.tick < tick) {
      out.addAll(sim.step().events);
    }
    return out;
  }

  List<SimEvent> byEvent(List<SimEvent> events) => [
        for (final e in events)
          if (e is EventWarned ||
              e is EventStarted ||
              e is EventEnded ||
              (e is ConditionsChanged && e.cause.kind == CauseKind.event) ||
              (e is RouteChanged && e.cause.kind == CauseKind.event))
            e,
      ];

  RegionView region(Simulation sim, String id) => sim.snapshot.regions.firstWhere((r) => r.id == RegionId(id));

  test('the schedules become jittered instances at run start, the same for the same seed', () {
    for (var seed = 1; seed <= 40; seed++) {
      final s = newRun(content, seed: seed).state;
      final winters = [for (final e in s.events) if (e.def.id.value == 'long_winter') e.startEpoch];
      final starts = {for (final e in s.events) e.def.id.value: (e.startEpoch, e.target, e.phase)};
      expect([for (final e in s.events) e.def.id.value], ['long_winter', 'warm_pulse', 'long_winter', 'land_bridge', 'great_flood']);
      expect(winters.first, inInclusiveRange(9, 11));
      expect(starts['warm_pulse']!.$1, inInclusiveRange(14, 16));
      expect(winters.last, inInclusiveRange(19, 21));
      expect(starts['land_bridge']!.$1, inInclusiveRange(7, 9));
      expect(starts['land_bridge']!.$2, const EventTargetRef.route(RouteId('drift_basin')));
      expect(starts['great_flood']!.$2, const EventTargetRef.route(RouteId('basin_flats')));
      expect(starts.values.every((v) => v.$3 == EventPhase.scheduled), isTrue);
      expect(newRun(content, seed: seed).state.events.map((e) => e.toJson()), s.events.map((e) => e.toJson()));
    }
  });

  test('a global climate event is warned, moves every region, then reverts', () {
    final sim = placed(quiet);
    schedule(sim, 'long_winter', const EventTargetRef.world());
    final warned = sim.step().events.whereType<EventWarned>().single;
    expect((warned.event.value, warned.startsAtEpoch), ('long_winter', 1));
    expect(sim.snapshot.events.single.phase, EventPhase.warned);

    final start = byEvent(until(sim, t + 1));
    expect(start.first, isA<EventStarted>());
    final change = start.whereType<ConditionsChanged>().single;
    expect((change.region, change.dial, change.from, change.to), (null, Dial.temperature, 0, -1));
    expect(sim.snapshot.globalClimate, -1);
    for (final r in sim.state.regions) {
      expect(region(sim, r.id.value).dials.temperature, (r.temperature - 1).clamp(-b.tEffLimit, b.tEffLimit));
    }

    final end = byEvent(until(sim, 5 * t + 1));
    expect(end.last, isA<EventEnded>());
    final back = end.whereType<ConditionsChanged>().single;
    expect((back.from, back.to), (-1, 0));
    expect(sim.snapshot.globalClimate, 0);
    expect(sim.state.events, isEmpty);
  });

  test('a temporary dial change hits only its region and reverts; a permanent one stays', () {
    final sim = placed(quiet);
    schedule(sim, 'drought', const EventTargetRef.region(RegionId('chill_drift')));
    schedule(sim, 'uplift', const EventTargetRef.region(RegionId('brimming_basin')));
    final start = byEvent(until(sim, t + 1));
    final changes = start.whereType<ConditionsChanged>().map((e) => (e.region?.value, e.dial, e.from, e.to)).toList();
    expect(changes, [('chill_drift', Dial.food, 4, 2), ('brimming_basin', Dial.terrain, 0, 1)]);
    // The instant uplift starts and ends at the same boundary.
    expect([
      for (final e in start)
        if (e is EventStarted) ('started', e.event.value) else if (e is EventEnded) ('ended', e.event.value),
    ], [
      ('started', 'drought'),
      ('started', 'uplift'),
      ('ended', 'uplift'),
    ]);
    expect(region(sim, 'chill_drift').capacity, b.kCap * 2);
    expect(region(sim, 'chill_drift').stock, lessThanOrEqualTo(b.kCap * 2));

    final end = byEvent(until(sim, 3 * t + 1));
    expect(end.whereType<ConditionsChanged>().map((e) => (e.region?.value, e.from, e.to)), [('chill_drift', 2, 4)]);
    expect(sim.state.region(const RegionId('brimming_basin')).terrain, 1);
    expect(region(sim, 'brimming_basin').dials.terrain, 1);
  });

  test('an eruption takes its share of the population and stock in its region only', () {
    final sim = placed(quiet);
    sim.put(0, 'folded_ridges', 30);
    schedule(sim, 'eruption', const EventTargetRef.region(RegionId('brimming_basin')));
    until(sim, t);
    final size = sim.sizeOf(0, 'brimming_basin');
    final stock = region(sim, 'brimming_basin').stock;
    final r = sim.step();

    final basin = region(sim, 'brimming_basin').populations.single;
    expect(basin.lastTick, contains(Cause(CauseKind.event, -size * 0.25, 'eruption')));
    final ridges = region(sim, 'folded_ridges').populations.single;
    expect(ridges.lastTick.where((c) => c.kind == CauseKind.event), isEmpty);
    final food = region(sim, 'brimming_basin').dials.food;
    expect(region(sim, 'brimming_basin').stock, lessThan(stock * 0.3 + b.kRegrow * food));
    expect(
      byEvent(r.events).whereType<ConditionsChanged>().map((e) => (e.region?.value, e.dial, e.from, e.to)),
      [('brimming_basin', Dial.temperature, 0, 1)],
    );
    final end = byEvent(until(sim, 2 * t + 1)).whereType<ConditionsChanged>();
    expect(end.map((e) => (e.region?.value, e.from, e.to)), [('brimming_basin', 1, 0)]);
  });

  test('route events close a route for a while, or open one for good', () {
    final sim = placed(quiet);
    schedule(sim, 'great_flood', const EventTargetRef.route(RouteId('basin_flats')));
    schedule(sim, 'land_bridge', const EventTargetRef.route(RouteId('drift_basin')));
    bool open(String id) => sim.snapshot.routes.firstWhere((r) => r.id == RouteId(id)).open;
    final others = {for (final r in sim.snapshot.routes) r.id: r.open}
      ..remove(const RouteId('basin_flats'))
      ..remove(const RouteId('drift_basin'));

    final start = byEvent(until(sim, t + 1)).whereType<RouteChanged>();
    expect(start.map((e) => (e.route.value, e.open)), [('basin_flats', false), ('drift_basin', true)]);
    expect(open('basin_flats'), isFalse);
    expect(open('drift_basin'), isTrue);
    for (final e in others.entries) {
      expect(open(e.key.value), e.value);
    }

    final end = byEvent(until(sim, 5 * t + 1)).whereType<RouteChanged>();
    expect(end.map((e) => (e.route.value, e.open)), [('basin_flats', true)]);
    expect(open('drift_basin'), isTrue);
    expect(sim.state.route(const RouteId('drift_basin')).open, isTrue);
  });

  test('a per-tick loss acts on every tick of its epoch and stops at its end', () {
    final sim = placed(quiet);
    schedule(sim, 'blight', const EventTargetRef.region(RegionId('brimming_basin')));
    until(sim, t);
    for (var i = 0; i < t; i++) {
      sim.step();
      final hit = region(sim, 'brimming_basin').populations.single.lastTick.where((c) => c.kind == CauseKind.event);
      expect(hit.single.ref, 'blight');
      expect(hit.single.amount, lessThan(0));
    }
    sim.step();
    expect(region(sim, 'brimming_basin').populations.single.lastTick.where((c) => c.kind == CauseKind.event), isEmpty);
  });

  test('an all-regions target with a filter keeps the regions that passed when it was chosen', () {
    final c = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'events.json', (j) {
      (byId(j, 'events', 'burning_hail')['target'] as Map)['filter'] = {'occupied': true};
    }));
    final sim = placed(c);
    sim.put(0, 'glare_flats', 20);
    final s = sim.state;
    final target = chooseTarget(c.eventById[const EventId('burning_hail')]!, s, c.balance, s.rng.events);
    final occupied = [
      for (final r in s.regions)
        if (s.species.any((sp) => sp.populationIn(r.id) != null)) r.id,
    ];
    expect(target.regions, occupied);
    expect(EventTargetRef.fromJson(target.toJson()), target);
    for (final r in s.regions) {
      expect(target.hits(r.id), occupied.contains(r.id));
    }
    expect(const EventTargetRef.allRegions().hits(const RegionId('pale_crown')), isTrue);
  });

  test('over many runs the deck keeps its rules: in time, one at a time, counts, cooldowns, gates', () {
    final era = b.epochsPerEra;
    final drawn = <String, int>{};
    for (var seed = 1; seed <= 30; seed++) {
      final sim = placed(content, seed: seed);
      sim.state.stage = Stage.society; // every deck event has weight here
      final starts = <String, List<int>>{};
      var previous = sim.snapshot;
      while (sim.snapshot.status == RunStatus.running) {
        final epoch = sim.state.tick ~/ t;
        final boundary = sim.state.tick % t == 0;
        final r = sim.step();
        for (final e in r.events) {
          if (e is EventWarned) {
            expect(e.startsAtEpoch, epoch + 1);
            expect(e.startsAtEpoch, lessThanOrEqualTo(era - 1));
            if (e.event.value == 'eruption') {
              final at = previous.regions.firstWhere((x) => x.id == e.target.region);
              expect(at.populations, isNotEmpty, reason: 'seed $seed: eruption drawn on an empty region');
            }
          }
          if (e is EventStarted && content.eventById[e.event]!.deck != null) {
            (starts[e.event.value] ??= []).add(epoch);
          }
        }
        if (boundary) {
          final open = <EventId>{};
          for (final inst in sim.state.events.where((i) => i.def.deck != null)) {
            expect(open.add(inst.def.id), isTrue, reason: 'seed $seed: ${inst.def.id.value} twice at once');
          }
        }
        previous = r.snapshot;
      }
      for (final MapEntry(key: id, value: epochs) in starts.entries) {
        final def = content.eventById[EventId(id)]!;
        expect(epochs.length, lessThanOrEqualTo(def.deck!.maxCount));
        expect(epochs.first, greaterThanOrEqualTo(def.deck!.minEpoch));
        for (var i = 1; i < epochs.length; i++) {
          expect(epochs[i], greaterThanOrEqualTo(epochs[i - 1] + def.durationEpochs + def.deck!.cooldownEpochs));
        }
        drawn[id] = (drawn[id] ?? 0) + epochs.length;
        final record = sim.state.deck[EventId(id)]!;
        expect(record.drawn, greaterThanOrEqualTo(epochs.length));
      }
    }
    // Every deck event came up somewhere, and the hail never before epoch 17
    // (checked above through minEpoch).
    expect(drawn.keys.toSet(), {for (final e in content.events) if (e.deck != null) e.id.value});
  });
}
