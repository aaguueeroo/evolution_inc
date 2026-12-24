import 'dart:convert';

import 'package:evolution_inc/sim/rng.dart';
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

  Simulation started({int seed = 7}) =>
      newRun(content, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));

  /// The save as it would come back from the file.
  Map<String, Object?> roundTrip(Simulation sim) => (jsonDecode(jsonEncode(sim.toSave())) as Map).cast<String, Object?>();

  /// What the screens read from a snapshot.
  String screens(Snapshot s) => jsonEncode([
        s.tick,
        s.ep,
        s.epIncome.perTick,
        s.stage.id,
        s.globalClimate,
        for (final r in s.regions) [r.id.value, r.stock, for (final p in r.populations) [p.species.value, p.size, p.fed, p.fit, p.need, p.gathered, p.rate, p.fedBand.name]],
        for (final g in s.genes) [g.id.value, g.display.name, g.blockedBy?.id, g.cost, g.progress, g.preview?.helped, g.preview?.hurt],
        [s.offer?.gene.value, s.offer?.acceptable],
        [s.society?.cohesion, s.society?.cohesionTarget, s.society?.knowledgePerTick],
        for (final c in s.stageProgress.checks) [c.kind.name, c.required, c.current],
        for (final l in s.log) [l.tick, l.event.toJson()],
      ]);

  test('save → load → continue equals an uninterrupted run, and the screens match right after loading', () {
    for (final (seed, n, m) in [(7, 700, 600), (19, 1000, 440)]) {
      final whole = started(seed: seed);
      playScript(whole, n);
      final saved = roundTrip(whole);
      final loaded = Simulation.fromSave(content, saved);
      expect(screens(loaded.snapshot), screens(whole.snapshot), reason: 'seed $seed right after loading');
      expect(jsonEncode(loaded.toSave()), jsonEncode(whole.toSave()));

      final a = <SimEvent>[], z = <SimEvent>[];
      playScript(whole, n + m, a);
      playScript(loaded, n + m, z);
      expect(jsonEncode(loaded.toSave()), jsonEncode(whole.toSave()), reason: 'seed $seed');
      expect(whole.state.playerSpecies.owned, isNotEmpty, reason: 'the script bought genes');
      expect(
        [for (final e in z) e.toJson()],
        [for (final e in a) e.toJson()],
      );
    }
  });

  test('on Harsh the level and its levers survive the save, and replay holds', () {
    final whole = newRun(content, difficulty: Difficulty.harsh)..submit(const PlaceLife(RegionId('brimming_basin')));
    playScript(whole, 400);
    expect(whole.snapshot.status, RunStatus.running);
    final loaded = Simulation.fromSave(content, roundTrip(whole));
    expect(loaded.snapshot.difficulty, Difficulty.harsh);
    expect(loaded.content.balance.kCiv, content.effective(Difficulty.harsh).balance.kCiv);
    expect((loaded.content.contentVersion, loaded.content.contentHash), (content.contentVersion, content.contentHash));
    expect(screens(loaded.snapshot), screens(whole.snapshot));

    final a = <SimEvent>[], z = <SimEvent>[];
    playScript(whole, b.eraTicks, a);
    playScript(loaded, b.eraTicks, z);
    expect([for (final e in z) e.toJson()], [for (final e in a) e.toJson()]);
    expect(jsonEncode(loaded.toSave()), jsonEncode(whole.toSave()));
    expect(whole.snapshot.outcome!.difficulty, Difficulty.harsh);

    final replayed = Simulation.replay(
      content,
      const NewRunParams(origin: OriginId('water'), seed: 7, difficulty: Difficulty.harsh),
      whole.state.commandLog,
      untilTick: whole.snapshot.tick,
    );
    expect(jsonEncode(replayed.toSave()), jsonEncode(whole.toSave()));
  });

  test('replay: a save made while paused, right after commands, equals replay(untilTick)', () {
    for (final seed in [5, 9]) {
      final sim = started(seed: seed);
      playScript(sim, 500);
      // Paused at tick 500: buy what the run can afford, and one rejected command.
      for (final g in sim.snapshot.genes.where((g) => g.affordable).take(2)) {
        sim.submit(BuyGene(g.id));
      }
      sim.submit(const DropGene(Traits.mobility));
      expect(sim.state.commandLog.last.tick, 500);
      final replayed = Simulation.replay(
        content,
        NewRunParams(origin: const OriginId('water'), seed: seed),
        sim.state.commandLog,
        untilTick: 500,
      );
      expect(jsonEncode(replayed.toSave()), jsonEncode(sim.toSave()), reason: 'seed $seed');
    }
  });

  test('no NaN: runs that die out, one through a boundary event, save cleanly', () {
    void expectFinite(Object? v, String path) {
      if (v is double) expect(v.isFinite, isTrue, reason: path);
      if (v is Map) v.forEach((k, x) => expectFinite(x, '$path.$k'));
      if (v is List) {
        for (var i = 0; i < v.length; i++) {
          expectFinite(v[i], '$path[$i]');
        }
      }
    }

    final wipe = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'events.json', (j) {
      final hail = byId(j, 'events', 'burning_hail');
      ((hail['effects'] as List).first as Map)['fraction'] = 1.0;
    }));
    final sim = newRun(wipe)..submit(const PlaceLife(RegionId('brimming_basin')));
    sim.state.events.add(EventInstance(
      id: sim.state.nextEventInstance++,
      def: wipe.eventById[const EventId('burning_hail')]!,
      target: const EventTargetRef.allRegions(),
      startEpoch: 1,
      phase: EventPhase.scheduled,
    ));
    sim.run(2 * t);
    expect(sim.snapshot.outcome!.outcome, RunOutcome.extinct);
    expect(sim.state.tick, t + 1); // died at the boundary of epoch 1
    expectFinite(jsonDecode(jsonEncode(sim.toSave())), 'save');

    final starved = started(seed: 3);
    starved.state.region(const RegionId('brimming_basin')).food = 1;
    starved.closeAllRoutes();
    starved.state.playerSpecies.populations.single.size = b.pMin * 1.01;
    starved.run(b.eraTicks);
    expectFinite(jsonDecode(jsonEncode(starved.toSave())), 'save');
  });

  test('deck history: saved mid-cooldown, a loaded run draws exactly as an uninterrupted one', () {
    final whole = started(seed: 21);
    // Run to a boundary just after a deck draw whose cooldown is still open.
    while (true) {
      playScript(whole, whole.state.tick + t);
      final epoch = whole.state.tick ~/ t;
      final cooling = whole.state.deck.values.any((d) => d.drawn > 0 && d.availableFrom > epoch);
      if (cooling || whole.snapshot.status != RunStatus.running) break;
    }
    expect(whole.snapshot.status, RunStatus.running);
    final loaded = Simulation.fromSave(content, roundTrip(whole));
    final a = <SimEvent>[], z = <SimEvent>[];
    playScript(whole, b.eraTicks, a);
    playScript(loaded, b.eraTicks, z);
    List<Object?> draws(List<SimEvent> es) => [
          for (final e in es)
            if (e is EventWarned || e is EventStarted) e.toJson(),
        ];
    expect(draws(z), draws(a));
    expect(draws(a), isNotEmpty);
    expect(jsonEncode(loaded.toSave()), jsonEncode(whole.toSave()));
  });

  group('versions', () {
    Map<String, Object?> save() {
      final sim = started();
      playScript(sim, 3 * t);
      return roundTrip(sim);
    }

    test('the same content resumes exactly; a balance patch resumes with the new numbers', () {
      expect((Simulation.load(content, save()) as Resumed).exact, isTrue);
      final patched = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) => j['kBirth'] = (j['kBirth'] as num) * 1.01));
      final r = Simulation.load(patched, save()) as Resumed;
      expect(r.exact, isFalse);
      r.simulation.step();
      expect(r.simulation.snapshot.tick, 3 * t + 1);
    });

    test('another major version, other time constants or a missing id cannot resume, and keep their score', () {
      final major = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) => j['contentVersion'] = '9.0.0'));
      final m = Simulation.load(major, save()) as Incompatible;
      expect(m.reason, IncompatibleReason.majorVersion);
      expect(m.score.tier, Tier.survivor);
      expect(m.score.epochsSurvived, (save()['score']! as Map)['epochsSurvived']);
      expect((m.score.origin, m.score.seed), ('water', 7));
      expect(m.score.maxStage, Stage.fromId((save()['run']! as Map)['stage']! as String));
      expect(m.score.score, greaterThan(0));

      final time = save()..['ticksPerEpoch'] = t + 1;
      expect((Simulation.load(content, time) as Incompatible).reason, IncompatibleReason.timeConstants);

      final gone = save();
      ((gone['species']! as List).first as Map)['owned'] = ['no_such_gene'];
      final g = Simulation.load(content, gone) as Incompatible;
      expect((g.reason, g.detail), (IncompatibleReason.missingContent, 'gene no_such_gene no longer exists'));
      expect(() => Simulation.fromSave(content, gone), throwsA(isA<SaveIncompatible>()));

      final level = Simulation.load(content, save()..['difficulty'] = 'nightmare') as Incompatible;
      expect(level.reason, IncompatibleReason.missingContent);
    });

    test('a deck event or rival the save does not know starts as at run start', () {
      final s = save();
      (s['deck']! as List).removeWhere((d) => (d as Map)['event'] == 'drought');
      ((s['rng']! as Map)['rivals'] as Map).remove('pale_drifters');
      (s['species']! as List).removeWhere((sp) => (sp as Map)['id'] == 'cinder_stalkers');
      (s['rivals']! as List).removeWhere((r) => (r as Map)['rival'] == 'cinder_stalkers');
      final sim = Simulation.fromSave(content, s);
      final st = sim.state;
      final drought = st.deck[const EventId('drought')]!;
      expect((drought.drawn, drought.availableFrom), (0, 0));
      expect(st.rng.rivals[const RivalId('pale_drifters')]!.state,
          RngStreams.rivalStream(st.seed, const RivalId('pale_drifters')).state);
      expect(st.rivals.last.status, RivalStatus.notScheduled);
      expect(st.species.last.populations, isEmpty);
      sim.run(t); // and it plays on
    });

    test('an old save with an offer for a gene the species has, or is developing, loads without it', () {
      for (final (gene, stays) in [('spark_nodes', false), ('ember_skin', false), ('slow_burn', true)]) {
        final sim = started();
        sim.state.player.ep = 1000;
        sim.state.playerSpecies.owned.add(const GeneId('spark_nodes'));
        sim.submit(const BuyGene(GeneId('ember_skin')));
        sim.state.player.offer = PendingOffer(GeneId(gene), const DrawbackId('heavy_gene'), t);
        final loaded = Simulation.fromSave(content, roundTrip(sim));
        expect(loaded.snapshot.offer?.gene, stays ? GeneId(gene) : null, reason: gene);
        loaded.step();
      }
    });

    test('a save resumed after a patch shortened the era still ends (END-3 ≥)', () {
      final sim = started();
      playScript(sim, 15 * t + 5);
      final short = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) => j['epochsPerEra'] = 14));
      final r = Simulation.load(short, roundTrip(sim)) as Resumed;
      expect(r.exact, isFalse);
      final end = r.simulation.step().events.whereType<RunEnded>().single;
      expect(end.outcome, RunOutcome.eraEnd);
    });

    test('a file that is not a save of this schema is refused', () {
      expect(() => Simulation.load(content, save()..['format'] = 'other'), throwsFormatException);
      expect(() => Simulation.load(content, save()..['schemaVersion'] = saveSchemaVersion + 1), throwsFormatException);
    });
  });
}
