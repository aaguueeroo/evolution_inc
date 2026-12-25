// PREVIEW-1's new lands (CR-30): what a gene opens, and whether life comes.

import 'dart:convert';
import 'dart:math' show Random;

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

const _basin = RegionId('brimming_basin');
const _crown = RegionId('pale_crown');
const _ridges = RegionId('folded_ridges');
const _terraces = RegionId('cinder_terraces');

void main() {
  // A world at rest: no events or climate shifts, and twin rivals of which
  // only the second hunts.
  final still = twinRivalContent(quiet: true, shiftEveryEpochs: 99, edit: (rival, i) => rival['predator'] = i == 1);
  final epoch = still.balance.ticksPerEpoch;

  GeneView gene(Simulation sim, String id) => sim.snapshot.genes.firstWhere((g) => g.id.value == id);
  List<RegionId> opens(Simulation sim, String id) => gene(sim, id).preview!.opens;

  void setRoute(Simulation sim, String id, {required bool open}) => sim.state.route(RouteId(id)).open = open;

  /// Life in the Brimming Basin, with only the routes in [open]. For a species
  /// with no genes the Pale Crown is two degrees too cold.
  Simulation basinWith(List<String> open, {String origin = 'water', Difficulty difficulty = Difficulty.gentle}) {
    final sim = newRun(still, origin: origin, difficulty: difficulty)
      ..submit(const PlaceLife(_basin))
      ..closeAllRoutes();
    for (final r in open) {
      setRoute(sim, r, open: true);
    }
    sim.refresh();
    return sim;
  }

  /// Adds an event that starts, or started, at epoch [start].
  void addEvent(Simulation sim, String id, EventTargetRef target, {EventPhase phase = EventPhase.warned, int start = 1}) {
    final events = sim.state.events;
    final def = still.eventById[EventId(id)]!;
    events.add(EventInstance(id: events.length + 1, def: def, target: target, startEpoch: start, phase: phase));
  }

  /// Gives [gene] to the player as if bought now, whatever it costs.
  void develop(Simulation sim, GeneView gene) =>
      sim.state.playerSpecies.progress.add(GeneProgress.develop(gene.id, gene.devTicks!, ProgressSource.bought));

  test('a gene opens the land it fits, by climate or by strength, and life comes with it and not without it', () {
    Simulation coldLand() => basinWith(['crown_basin']);
    Simulation heldLand() {
      final sim = basinWith(['ridges_basin'])..put(1, _ridges.value, 30);
      return sim..run(5 * epoch); // until the rival rests, with nothing to spare
    }

    for (final (start, id, land) in [(coldLand, 'frost_lattice', _crown), (heldLand, 'stone_sinew', _ridges)]) {
      final sim = start(), without = start();
      expect(opens(sim, id), [land]);
      expect(opens(sim, 'ember_skin'), isEmpty);

      develop(sim, gene(sim, id));
      sim.run(5 * epoch);
      without.run(5 * epoch);
      expect(sim.state.playerSpecies.populationIn(land)?.settled, isTrue, reason: '$land with $id');
      expect(without.sizeOf(0, land.value), 0, reason: '$land without $id');
    }
  });

  test('a gene does not open a land that something else keeps closed, or where the species already lives', () {
    final obstacles = <String, void Function(Simulation sim)>{
      'one degree colder': (sim) => sim.state.region(_crown).temperature = -3,
      'a rival eats its food': (sim) => sim.put(1, _crown.value, 300),
      'a few that hunt live there': (sim) => sim.put(2, _crown.value, 60),
      'no open route': (sim) => setRoute(sim, 'crown_basin', open: false),
      'the only way crosses a land where it does not live': (sim) {
        setRoute(sim, 'crown_basin', open: false);
        setRoute(sim, 'ridges_basin', open: true);
        setRoute(sim, 'crown_ridges', open: true);
      },
      'a few of its own live there, not settled': (sim) => sim.put(0, _crown.value, 5),
    };
    for (final MapEntry(key: obstacle, value: raise) in obstacles.entries) {
      final sim = basinWith(['crown_basin']);
      expect(opens(sim, 'frost_lattice'), [_crown], reason: 'before: $obstacle');
      raise(sim);
      sim.refresh();
      expect(opens(sim, 'frost_lattice'), isEmpty, reason: obstacle);
    }
    expect(opens(basinWith([], origin: 'air'), 'frost_lattice'), [_crown], reason: 'spores need no open route');
  });

  test('a warned event that only changes which lands a gene opens has its own preview; an offer says the same', () {
    final sim = basinWith(['basin_terraces']);
    final b = still.balance;
    addEvent(sim, 'eruption', const EventTargetRef.region(_terraces));
    sim.state.player.offer = PendingOffer(const GeneId('ember_skin'), b.offerDrawbacks.first.id, b.offerTtlTicks);
    sim.refresh();
    for (final preview in [gene(sim, 'ember_skin').preview!, sim.snapshot.offer!.preview!]) {
      expect(preview.opens, isEmpty, reason: 'the Cinder Terraces are warm, but not too warm yet');
      final then = preview.during!.preview;
      expect((then.helped, then.unchanged, then.hurt), (preview.helped, preview.unchanged, preview.hurt));
      expect(then.opens, [_terraces]);
    }

    sim.state.events.single.phase = EventPhase.active;
    sim.refresh();
    expect(opens(sim, 'ember_skin'), [_terraces]);
  });

  // `NewLands` works out the next tick beside the engine: whatever is in a
  // land, it must say what the engine does. The home is so big and so hungry
  // that life leaves, on the next tick, for every land where it would grow.
  test('the lands a gene opens are those where the next tick brings life with the gene and not without it', () {
    final random = Random(1);
    bool oneIn(int n) => random.nextInt(n) == 0;
    var opened = 0;
    for (var world = 0; world < 500; world++) {
      final sim = newRun(
        still,
        origin: still.origins[world % still.origins.length].id.value,
        difficulty: Difficulty.values[world % Difficulty.values.length],
      );
      final home = sim.snapshot.startRegions.first.region;
      sim.submit(PlaceLife(home));
      for (final rival in [1, 2]) {
        sim.put(rival, home.value, 1); // here already, so none arrives
      }
      final s = sim.state..tick = epoch;
      s.playerSpecies.populations.single.size = 1e5;
      // In half of the worlds the next tick changes the climate.
      final changes = random.nextBool();
      if (changes) addEvent(sim, 'long_winter', const EventTargetRef.world());
      for (final r in s.routes) {
        r.open = !oneIn(4);
      }
      for (final r in s.regions.where((r) => r.id != home)) {
        r
          ..temperature = random.nextInt(5) - 2
          ..food = random.nextInt(5) + 1;
        r.stock = random.nextDouble() * still.balance.kCap * r.food;
        for (final rival in [1, 2]) {
          if (!oneIn(5)) sim.put(rival, r.id.value, 50 * random.nextDouble() * r.food);
        }
        final here = EventTargetRef.region(r.id);
        final blightEnds = changes && oneIn(2); // as the next tick starts epoch 1
        if (oneIn(3)) addEvent(sim, 'blight', here, phase: EventPhase.active, start: blightEnds ? 0 : 1);
        if (changes && oneIn(4)) addEvent(sim, 'drought', here);
      }
      sim.refresh();

      final save = sim.toSave();
      Set<RegionId> livesIn([GeneId? gene]) {
        final fork = Simulation.fromSave(still, save);
        fork.state.playerSpecies.owned.addAll([?gene]);
        fork.step();
        return {for (final p in fork.state.playerSpecies.populations) p.region.id};
      }

      final without = livesIn();
      for (final g in sim.snapshot.genes) {
        if (g.preview case final now?) {
          final said = (now.during?.preview ?? now).opens;
          expect(said.toSet(), livesIn(g.id).difference(without), reason: 'world $world, ${g.id}');
          opened += said.length;
        }
      }
    }
    expect(opened, greaterThan(100));
  });

  test('an offer lists only the lands its gene opens with the drawback', () {
    final shut = <String>{};
    for (final drawback in still.balance.offerDrawbacks) {
      final sim = basinWith(['crown_basin'], difficulty: Difficulty.normal)..run(3 * epoch); // home is full
      final frost = gene(sim, 'frost_lattice');
      expect(frost.preview!.opens, [_crown]);
      sim.state.player.offer = PendingOffer(frost.id, drawback.id, sim.snapshot.tick + still.balance.offerTtlTicks);
      sim.refresh();
      final opens = sim.snapshot.offer!.preview!.opens;
      if (opens.isEmpty) shut.add(drawback.id.value);

      sim
        ..submit(const AnswerOffer(accept: true))
        ..run(frost.devTicks! + epoch);
      expect(opens, [if (sim.sizeOf(0, _crown.value) > 0) _crown], reason: drawback.id.value);
    }
    expect(shut, {'slow_births', 'brittle_phase'});
  });

  test('a drawback that ends when the coming event starts does not count in its preview', () {
    final sim = basinWith(['crown_basin', 'drift_basin', 'ridges_basin', 'basin_flats']);
    sim.state.playerSpecies.modifiers.add(const TimedModifier(ModifierKey.stressDeaths, 1.5, 1));
    addEvent(sim, 'long_winter', const EventTargetRef.world());
    sim.refresh();
    final then = gene(sim, 'frost_lattice').preview!.during!.preview;

    sim.state
      ..tick = epoch
      ..events.single.phase = EventPhase.active;
    sim.refresh();
    expect(then.opens, allOf(isNotEmpty, equals(opens(sim, 'frost_lattice'))));
  });

  // The promise itself, over real eras of a species left to itself. Forks of
  // the era develop the gene, or don't, and look for life in the land. Over 96
  // eras of careful and greedy players: 82% with the gene, 25% without.
  test('over real eras most lands a gene opens get life within three epochs, few would without it, none at once', () {
    final content = shippedContent();
    var listed = 0, withGene = 0, withoutGene = 0;
    for (final origin in ['water', 'fire', 'earth', 'air']) {
      for (final seed in [1, 2]) {
        final sim = newRun(content, origin: origin, seed: seed);
        sim.submit(PlaceLife(sim.snapshot.startRegions.first.region));
        Set<RegionId> home() => {for (final p in sim.state.playerSpecies.populations) p.region.id};

        while (sim.snapshot.status == RunStatus.running && sim.snapshot.tick < 18 * epoch) {
          final genes = [for (final g in sim.snapshot.genes) if (g.preview?.opens.isNotEmpty ?? false) g];
          if (sim.snapshot.tick % (2 * epoch) == epoch ~/ 2) {
            final save = jsonEncode(sim.toSave());
            Simulation fork() => Simulation.fromSave(content, jsonDecode(save) as Map<String, Object?>);

            /// Where the species lives at some point of the three epochs after
            /// [fork] could have [g].
            Set<RegionId> lands(Simulation fork, GeneView g) {
              final out = <RegionId>{};
              fork.run(g.devTicks!);
              fork.run(3 * epoch, (_) => out.addAll([for (final p in fork.state.playerSpecies.populations) p.region.id]));
              return out;
            }

            for (final g in genes) {
              final opened = g.preview!.opens.toSet();
              final then = fork();
              expect(gene(then, g.id.value).preview!.opens, g.preview!.opens, reason: 'a resumed era says the same');
              develop(then, g);
              listed += opened.length;
              withGene += opened.intersection(lands(then, g)).length;
              withoutGene += opened.intersection(lands(fork(), g)).length;
            }
          }

          // A land where life can come at once was never closed: only a new
          // epoch or a rival's new gene can open it within a tick.
          final before = home(), closed = {for (final g in genes) ...g.preview!.opens};
          final boundary = sim.snapshot.tick % epoch == 0;
          final events = sim.step().events;
          if (boundary || events.any((e) => e is RivalEvolved)) continue;
          expect(home().difference(before).intersection(closed), isEmpty, reason: '$origin $seed, tick ${sim.snapshot.tick}');
        }
      }
    }
    final rates = '$withGene with the gene and $withoutGene without it, of $listed';
    expect(listed, greaterThan(40), reason: rates);
    expect(withGene / listed, greaterThan(0.7), reason: rates);
    expect(withoutGene / listed, lessThan(0.5), reason: rates);
  });
}
