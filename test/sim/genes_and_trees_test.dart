import 'dart:convert';
import 'dart:math' show sqrt;

import 'package:evolution_inc/sim/rules/genes.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/content_files.dart';
import 'helpers/runs.dart';
import 'helpers/scenario.dart';

const _startRegion = {'water': 'brimming_basin', 'fire': 'cinder_terraces'};

void main() {
  final content = shippedContent();
  final b = content.balance;

  Simulation placed({String origin = 'water', ContentCatalog? c}) =>
      newRun(c ?? content, origin: origin)..submit(PlaceLife(RegionId(_startRegion[origin]!)));

  GeneView gene(Simulation sim, String id) => sim.snapshot.genes.firstWhere((g) => g.id == GeneId(id));

  void own(Simulation sim, List<String> ids) {
    for (final id in ids) {
      sim.state.playerSpecies.owned.add(GeneId(id));
      sim.state.player.revealed.add(GeneId(id));
    }
  }

  void reveal(Simulation sim, String id) => sim.state.player.revealed.add(GeneId(id));

  /// Rebuilds the snapshot after a fixture edit, with a command that changes
  /// nothing.
  void refresh(Simulation sim) => sim.submit(const DropGene(Traits.communication));

  CommandRejected rejected(StepResult r) => r.events.whereType<CommandRejected>().single;

  test('root genes are revealed from the start; a child shows as unknown until its parent is owned', () {
    final sim = newRun(content);
    final revealed = [
      for (final g in sim.snapshot.genes)
        if (g.display == GeneDisplay.revealed) g.id.value,
    ];
    expect(revealed, ['ember_skin', 'frost_lattice', 'slow_burn', 'rowing_cilia', 'stone_sinew', 'spark_nodes']);
    expect(gene(sim, 'heat_vents').display, GeneDisplay.unknown);
    expect(gene(sim, 'tempered_hide').display, GeneDisplay.unknown);
    expect(gene(sim, 'furnace_core').display, GeneDisplay.hidden);
  });

  test('each GENE-4 rejection comes in order, and blockedBy names the first failing condition', () {
    void expectBlocked(Simulation sim, String id, RejectionReason reason) {
      refresh(sim);
      expect(gene(sim, id).blockedBy, reason, reason: id);
      final ep = sim.state.player.ep;
      final progress = sim.state.playerSpecies.progress.length;
      final r = sim.submit(BuyGene(GeneId(id)));
      expect(rejected(r).reason, reason, reason: id);
      expect(r.events, hasLength(1));
      expect(sim.state.player.ep, ep);
      expect(sim.state.playerSpecies.progress, hasLength(progress));
    }

    // Every case also has no EP, so condition 7 fails too and must lose.
    // 1: not revealed.
    expectBlocked(placed()..state.player.ep = 0, 'heat_vents', RejectionReason.notRevealed);

    // 2: owned.
    final owning = placed()..state.player.ep = 0;
    own(owning, ['ember_skin']);
    expectBlocked(owning, 'ember_skin', RejectionReason.alreadyHas);
    // 2: developing.
    final developing = placed();
    developing.submit(const BuyGene(GeneId('ember_skin')));
    expectBlocked(developing, 'ember_skin', RejectionReason.alreadyHas);

    // 3 before 4: parent missing and stage too low.
    final orphan = placed()..state.player.ep = 0;
    reveal(orphan, 'furnace_core');
    expectBlocked(orphan, 'furnace_core', RejectionReason.needsParent);
    // 3: parent dropping.
    final dropping = placed();
    own(dropping, ['ember_skin']);
    reveal(dropping, 'heat_vents');
    dropping.submit(const DropGene(Traits.heatResistance));
    dropping.state.player.ep = 0;
    expectBlocked(dropping, 'heat_vents', RejectionReason.needsParent);

    // 4 before 5: Fire's heat bias + two genes is max, but the stage gate comes first.
    final staged = placed(origin: 'fire')..state.player.ep = 0;
    own(staged, ['ember_skin', 'heat_vents']);
    reveal(staged, 'furnace_core');
    expectBlocked(staged, 'furnace_core', RejectionReason.stageLocked);

    // 5 before 6: trait maxed, with both slots busy.
    final maxed = placed(origin: 'fire')..state.player.ep = 1000;
    own(maxed, ['ember_skin', 'heat_vents']);
    reveal(maxed, 'furnace_core');
    maxed.state.stage = Stage.complexLife;
    maxed
      ..submit(const BuyGene(GeneId('slow_burn')))
      ..submit(const BuyGene(GeneId('rowing_cilia')))
      ..state.player.ep = 0;
    expectBlocked(maxed, 'furnace_core', RejectionReason.traitMaxed);
    // 5: levels still developing count. The shipped trees are one chain per
    // trait, so a fixture makes the three heat genes roots of the first stage.
    final flat = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'genes.json', (j) {
      for (final id in ['heat_vents', 'furnace_core']) {
        byId(j, 'genes', id)
          ..['requires'] = <String>[]
          ..['stage'] = 'cells';
      }
    }));
    final pending = placed(origin: 'fire', c: flat)..state.player.ep = 1000;
    pending
      ..submit(const BuyGene(GeneId('ember_skin')))
      ..submit(const BuyGene(GeneId('heat_vents')))
      ..state.player.ep = 0;
    expectBlocked(pending, 'furnace_core', RejectionReason.traitMaxed); // bias 1 + 2 developing

    // 6: both development slots busy.
    final slots = placed()..state.player.ep = 1000;
    slots
      ..submit(const BuyGene(GeneId('ember_skin')))
      ..submit(const BuyGene(GeneId('frost_lattice')))
      ..state.player.ep = 0;
    expectBlocked(slots, 'slow_burn', RejectionReason.noFreeSlot);

    // 7: not enough EP; eligible but not affordable.
    final poor = placed()..state.player.ep = 0;
    expectBlocked(poor, 'ember_skin', RejectionReason.notEnoughEp);
    expect(gene(poor, 'ember_skin').eligible, isTrue);
    expect(gene(poor, 'ember_skin').affordable, isFalse);

    // An unknown id is not revealed.
    expect(rejected(placed().submit(const BuyGene(GeneId('no_such_gene')))).reason, RejectionReason.notRevealed);
  });

  test('a gene costs TIER_COST × costFactor × (1 + K_COMPLEX × committed), and the snapshot shows that price', () {
    final sim = placed()..state.player.ep = 1000;
    final shown = gene(sim, 'ember_skin').cost!;
    final first = sim.submit(const BuyGene(GeneId('ember_skin'))).events.whereType<GeneDevelopmentStarted>().single;
    expect(first.cost, b.tierCost[0] * 1.0);
    expect(shown, first.cost);
    expect(gene(sim, 'spark_nodes').cost, closeTo(b.tierCost[0] * (1 + b.kComplex), 1e-12));
    final second = sim.submit(const BuyGene(GeneId('spark_nodes'))).events.whereType<GeneDevelopmentStarted>().single;
    expect(second.cost, closeTo(b.tierCost[0] * (1 + b.kComplex), 1e-12));
    expect(sim.state.player.ep, closeTo(1000 - first.cost - second.cost, 1e-9));
    expect(gene(sim, 'ember_skin').cost, isNull);
  });

  test('development takes its time (Water: thermal genes at half, rounded up), then the level and children arrive', () {
    final sim = placed()..state.player.ep = 1000;
    expect(gene(sim, 'frost_lattice').devTicks, 20); // 40 at 50%
    expect(gene(sim, 'slow_burn').devTicks, 45); // not thermal
    final started = sim.submit(const BuyGene(GeneId('frost_lattice'))).events.whereType<GeneDevelopmentStarted>().single;
    expect(started.ticks, 20);
    expect(gene(sim, 'frost_lattice').display, GeneDisplay.developing);

    sim.run(10);
    expect(gene(sim, 'frost_lattice').progress, closeTo(0.5, 1e-12));
    expect(gene(sim, 'frost_lattice').ticksLeft, 10);
    sim.run(9);
    expect(sim.state.playerSpecies.owned, isEmpty);
    final done = sim.step();
    expect(done.events.whereType<GeneDeveloped>().single.target, 'frost_lattice');
    expect(done.events.whereType<GeneRevealed>().map((e) => e.gene.value), ['ice_mantle']);
    expect(gene(sim, 'frost_lattice').display, GeneDisplay.owned);
    expect(sim.snapshot.species.first.levels[Traits.coldResistance], 1);
    expect(gene(sim, 'ice_mantle').devTicks, 23); // 45 at 50%, rounded up

    // Fire has no speed-up.
    final fire = placed(origin: 'fire')..state.player.ep = 1000;
    expect(gene(fire, 'frost_lattice').devTicks, 40);
  });

  test('dropping removes the top level after DROP_PERCENT of its time, with no EP back', () {
    final sim = placed();
    own(sim, ['frost_lattice', 'ice_mantle', 'slow_burn']);
    reveal(sim, 'glacier_core');
    sim.state.playerSpecies.surcharges[const GeneId('ice_mantle')] = 1.0;

    final world = jsonEncode(sim.worldJson());
    final start = sim.submit(const DropGene(Traits.coldResistance)).events.whereType<GeneDropStarted>().single;
    expect(jsonEncode(sim.worldJson()), world);
    expect(start.gene.value, 'ice_mantle');
    expect(start.ticks, 12); // 45 × 50% × 50%, rounded up
    expect(gene(sim, 'ice_mantle').display, GeneDisplay.dropping);
    expect(rejected(sim.submit(const DropGene(Traits.coldResistance))).reason, RejectionReason.alreadyDropping);
    expect(rejected(sim.submit(const BuyGene(GeneId('glacier_core')))).reason, RejectionReason.needsParent);
    expect(
      sim.submit(const DropGene(Traits.efficiency)).events.whereType<GeneDropStarted>().single.ticks,
      23, // 45 × 50%, not thermal
    );

    sim.run(11);
    expect(sim.state.playerSpecies.owned, contains(const GeneId('ice_mantle')));
    final ep = sim.state.player.ep;
    final r = sim.step();
    expect(r.events.whereType<GeneDropped>().single.gene.value, 'ice_mantle');
    expect(sim.state.playerSpecies.surcharges, isEmpty);
    expect(sim.snapshot.species.first.levels[Traits.coldResistance], 1);
    final bonuses = r.events.whereType<EpBonus>().fold(0.0, (a, e) => a + e.amount);
    expect(sim.state.player.ep - ep, closeTo(sim.snapshot.epIncome.perTick + bonuses, 1e-9));

    // The origin's own level can't be dropped.
    expect(rejected(placed().submit(const DropGene(Traits.efficiency))).reason, RejectionReason.nothingToDrop);
  });

  test('a parent of a combination gene is pinned, and a combination gene never offers a drop', () {
    for (final owned in [true, false]) {
      final sim = placed()..state.player.ep = 1000;
      own(sim, ['ember_skin', 'frost_lattice']);
      if (owned) {
        own(sim, ['tempered_hide']);
      } else {
        reveal(sim, 'tempered_hide');
        sim.submit(const BuyGene(GeneId('tempered_hide')));
      }
      for (final t in [Traits.heatResistance, Traits.coldResistance]) {
        final r = rejected(sim.submit(DropGene(t)));
        expect(r.reason, RejectionReason.requiredBy);
        expect(r.ref, 'tempered_hide');
      }
      for (final t in Traits.all) {
        final starts = sim.submit(DropGene(t)).events.whereType<GeneDropStarted>();
        expect(starts.where((e) => e.gene.value == 'tempered_hide'), isEmpty);
      }
    }
  });

  test('buying the gene on offer ends the offer at once, and only for that gene', () {
    final sim = placed()..state.player.ep = 1000;
    sim.state.player.offer = PendingOffer(const GeneId('ember_skin'), const DrawbackId('heavy_gene'), 30);
    sim.step();
    expect(sim.snapshot.offer!.acceptable, isTrue);
    expect(sim.snapshot.offer!.ticksLeft, 29);
    sim.submit(const BuyGene(GeneId('frost_lattice')));
    expect(sim.snapshot.offer!.acceptable, isTrue);

    final r = sim.submit(const BuyGene(GeneId('ember_skin')));
    expect(r.events.whereType<GeneDevelopmentStarted>().single.gene.value, 'ember_skin');
    expect(r.events.last, isA<OfferResolved>().having((e) => e.result, 'result', OfferResult.bought));
    expect(sim.snapshot.offer, isNull);
    expect(sim.state.playerSpecies.surcharges, isEmpty);
    expect(rejected(sim.submit(const AnswerOffer(accept: true))).reason, RejectionReason.noOffer);
  });

  test('an offer whose parent is dropped meanwhile says so, and is withdrawn on accept', () {
    final sim = placed();
    own(sim, ['frost_lattice']);
    sim.state.player.offer = PendingOffer(const GeneId('ice_mantle'), const DrawbackId('heavy_gene'), 30);
    sim.submit(const DropGene(Traits.coldResistance));
    expect(sim.snapshot.offer!.acceptable, isFalse);
    expect(sim.snapshot.offer!.blockedBy, RejectionReason.needsParent);

    final r = sim.submit(const AnswerOffer(accept: true));
    expect(r.events, hasLength(2));
    expect(rejected(r).reason, RejectionReason.needsParent);
    expect(r.events.last, isA<OfferResolved>().having((e) => e.result, 'result', OfferResult.withdrawn));
    expect(sim.snapshot.offer, isNull);
    expect(sim.state.playerSpecies.surcharges, isEmpty);
  });

  test('closing an offer that can not be taken is no «no»: the gene may come again', () {
    final sim = placed();
    own(sim, ['frost_lattice']);
    sim.state.player.offer = PendingOffer(const GeneId('ice_mantle'), const DrawbackId('heavy_gene'), 30);
    sim.submit(const DropGene(Traits.coldResistance));
    final r = sim.submit(const AnswerOffer(accept: false));
    expect(r.events.single, isA<OfferResolved>().having((e) => e.result, 'result', OfferResult.rejected), reason: 'no news of it');
    expect(sim.state.player.offer, isNull);
    expect(sim.state.player.declined, isEmpty);
  });

  test('an accepted offer develops without a slot or EP, counts as committed, and applies its drawback', () {
    final sim = placed()..state.player.ep = 1000;
    sim
      ..submit(const BuyGene(GeneId('ember_skin')))
      ..submit(const BuyGene(GeneId('frost_lattice')));
    sim.state.player.offer = PendingOffer(const GeneId('slow_burn'), const DrawbackId('heavy_gene'), 30);
    refresh(sim);
    expect(sim.snapshot.offer!.preview, isNotNull);
    final ep = sim.state.player.ep;

    final r = sim.submit(const AnswerOffer(accept: true));
    expect(r.events.first, isA<OfferResolved>().having((e) => e.result, 'result', OfferResult.accepted));
    final started = r.events.whereType<GeneDevelopmentStarted>().single;
    expect((started.gene.value, started.cost, started.ticks, started.cause), ('slow_burn', 0.0, 45, ProgressSource.offer));
    expect(sim.state.player.ep, ep);
    expect(sim.state.playerSpecies.surcharges[const GeneId('slow_burn')], 1.0);
    expect(gene(sim, 'spark_nodes').cost, closeTo(b.tierCost[0] * (1 + 3 * b.kComplex), 1e-12));

    // A population-loss drawback takes its share from every population.
    final toll = placed();
    toll.put(0, 'chill_drift', 40);
    toll.state.player.offer = PendingOffer(const GeneId('spark_nodes'), const DrawbackId('mutation_toll'), 30);
    final before = {for (final p in toll.state.playerSpecies.populations) p.region.id: p.size};
    final world = jsonEncode(toll.worldJson());
    toll.submit(const AnswerOffer(accept: true));
    expect(jsonEncode(toll.worldJson()), world);
    for (final p in toll.state.playerSpecies.populations) {
      expect(p.size, closeTo(before[p.region.id]! * 0.85, 1e-9));
    }
    toll.run(5); // the population books still balance

    // Rejecting changes nothing.
    final no = placed();
    no.state.player.offer = PendingOffer(const GeneId('spark_nodes'), const DrawbackId('heavy_gene'), 30);
    final answer = no.submit(const AnswerOffer(accept: false));
    expect(answer.events.single, isA<OfferResolved>().having((e) => e.result, 'result', OfferResult.rejected));
    expect(no.state.playerSpecies.progress, isEmpty);
  });

  test('offers come at epoch boundaries from epoch 1, one at a time, and expire after OFFER_TTL_TICKS', () {
    final c = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) {
      j['kFree'] = 1.0;
      j['offerTtlTicks'] = 100;
    }));
    List<(int, SimEvent)> offers(int seed) {
      final sim = newRun(c, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));
      final out = <(int, SimEvent)>[];
      sim.run(200, (r) {
        for (final e in r.events) {
          if (e is OfferMade || e is OfferResolved) out.add((r.snapshot.tick - 1, e));
        }
      });
      return out;
    }

    final a = offers(7);
    expect([for (final (t, e) in a) (t, e.runtimeType)], [
      (60, OfferMade),
      (160, OfferResolved),
      (180, OfferMade),
    ]);
    final made = a.first.$2 as OfferMade;
    expect(made.expiresAt, 160);
    expect((a[1].$2 as OfferResolved).result, OfferResult.expired);
    expect([for (final (t, e) in offers(7)) [t, e.toJson()]], [for (final (t, e) in a) [t, e.toJson()]]);
  });

  group('which gene is offered (OFFER-1)', () {
    ContentCatalog offering(double aptChance) => ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) {
          j['kFree'] = 1.0;
          j['offerAptChance'] = aptChance;
          j['shiftTempChance'] = 0.0;
          j['shiftReturnChance'] = 0.0;
        }));

    Simulation atBoundary(ContentCatalog c, int seed) {
      final sim = newRun(c, seed: seed)..submit(const PlaceLife(RegionId('brimming_basin')));
      sim.put(0, 'chill_drift', 40);
      sim.run(b.ticksPerEpoch);
      return sim;
    }

    List<GeneDef> eligible(Simulation sim) =>
        [for (final g in content.genes) if (eligibility(g, sim.state, sim.content, first: 2, last: 5) == null) g];
    List<GeneId> apt(Simulation sim) {
      final previews = PreviewBase(sim.state, sim.content);
      return [for (final g in eligible(sim)) if (isApt(previews.of(g))) g.id];
    }

    GeneId offered(Simulation sim) => sim.step().events.whereType<OfferMade>().single.gene;

    test('at OFFER_APT_CHANCE 1 only a gene that does good now; at 0 any; the same seed, the same gene', () {
      var others = 0;
      for (var seed = 1; seed <= 12; seed++) {
        final sim = atBoundary(offering(1), seed);
        final good = apt(sim);
        expect(good.length, inExclusiveRange(0, eligible(sim).length));
        final gene = offered(sim);
        expect(good, contains(gene), reason: 'seed $seed');
        expect(offered(atBoundary(offering(1), seed)), gene);
        if (!good.contains(offered(atBoundary(offering(0), seed)))) others++;
      }
      expect(others, greaterThan(0));
    });

    test('a declined gene waits OFFER_REPEAT_EPOCHS, saved and loaded too; when it was the only one, no offer', () {
      final c = offering(1);
      var sim = atBoundary(c, 7);
      // Only two genes left to offer.
      final keep = [for (final g in eligible(sim)) if (g.requires.isEmpty) g.id].take(2).toList();
      void onlyKept() {
        final owned = sim.state.playerSpecies.owned;
        for (var g = eligible(sim).where((g) => !keep.contains(g.id)).firstOrNull; g != null; g = eligible(sim).where((g) => !keep.contains(g.id)).firstOrNull) {
          owned.add(g.id);
        }
      }

      final offers = <(int, GeneId)>[];
      for (var epoch = 1; epoch <= 12; epoch++) {
        onlyKept();
        for (final e in sim.step().events.whereType<OfferMade>()) {
          offers.add((epoch, e.gene));
          sim.submit(const AnswerOffer(accept: false));
        }
        sim = Simulation.fromSave(c, jsonDecode(jsonEncode(sim.toSave())) as Map<String, Object?>);
        sim.run(b.ticksPerEpoch - 1);
      }
      final first = offers[0].$2, second = offers[1].$2;
      expect({first, second}, keep.toSet());
      expect(offers, [(1, first), (2, second), (1 + b.offerRepeatEpochs, first), (2 + b.offerRepeatEpochs, second)]);
    });

    test('with no apt gene, any other', () {
      final sim = atBoundary(offering(1), 7);
      while (apt(sim).isNotEmpty) {
        sim.state.playerSpecies.owned.add(apt(sim).first);
      }
      final left = [for (final g in eligible(sim)) g.id];
      expect(left, isNotEmpty);
      expect(left, contains(offered(sim)));
    });
  });

  test('EP income follows EP-1, and each region gives its new-region pickup once', () {
    final sim = placed();
    sim
      ..put(0, 'chill_drift', 40) // cold stress 1: harsh but survivable
      ..put(0, 'pale_crown', 25); // stress 2 + terrain 1 = 3 > HARSH_MAX
    final ep = sim.state.player.ep;
    final first = sim.step();
    final total = b.pStart + 40 + 25;
    expect(sim.snapshot.epIncome.fromPopulation, closeTo(b.kEp * sqrt(total), 1e-12));
    expect(sim.snapshot.epIncome.fromHarsh, closeTo(b.kHarsh * 40 / total, 1e-12));
    // Settling pays nothing by itself: it leaves a pickup (CR-07).
    final placedPickups = first.events.whereType<PickupAppeared>().toList();
    expect(placedPickups.map((e) => e.region.value).toSet(), {'brimming_basin', 'chill_drift', 'pale_crown'});
    expect(placedPickups.every((e) => e.kind == PickupKind.newRegion && e.value == b.epColony), isTrue);
    expect(sim.state.player.ep - ep, closeTo(sim.snapshot.epIncome.perTick, 1e-9));

    // Over a long stretch, EP moves only by income, bonuses and pickups
    // (nothing is bought), and no region gives its pickup twice.
    final colonies = [...placedPickups.map((e) => e.region)];
    var last = sim.snapshot.ep;
    sim.run(600, (r) {
      final extra = r.events.fold(0.0, (a, e) => a + (e is EpBonus ? e.amount : e is PickupCollected ? e.value : 0));
      expect(r.snapshot.ep - last, closeTo(r.snapshot.epIncome.perTick + extra, 1e-9));
      last = r.snapshot.ep;
      colonies.addAll([for (final e in r.events) if (e is PickupAppeared && e.kind == PickupKind.newRegion) e.region]);
    });
    expect(colonies.toSet(), hasLength(colonies.length));
  });

  test('the preview of Ice Mantle in a Long Winter counts the cold-stressed populations as helped', () {
    final sim = placed();
    for (final r in ['chill_drift', 'pale_crown', 'cinder_terraces', 'furnace_spires']) {
      sim.put(0, r, 30);
    }
    own(sim, ['frost_lattice']);
    reveal(sim, 'ice_mantle');
    sim.state.events.add(EventInstance(
      id: 1,
      def: content.eventById[const EventId('long_winter')]!,
      target: const EventTargetRef.world(),
      startEpoch: 0,
      phase: EventPhase.active,
    ));
    sim.step();
    expect(sim.snapshot.globalClimate, -1);

    final pops = [
      for (final r in sim.snapshot.regions)
        for (final p in r.populations)
          if (p.species == SpeciesId.player) p,
    ];
    final stressed = {for (final p in pops) if (p.stressCold > 0) p.region};
    expect(stressed, containsAll(const [RegionId('chill_drift'), RegionId('pale_crown')]));
    final preview = gene(sim, 'ice_mantle').preview!;
    expect(preview.helpedRegions.toSet(), stressed);
    expect(preview.helped, stressed.length);
    expect(preview.helped + preview.unchanged + preview.hurt, pops.length);
    expect(preview.hurtRegions.toSet().intersection(stressed), isEmpty);
  });

  test('life just placed is previewed as its first tick will leave it: the advice doesn\'t change a second later', () {
    var same = 0;
    for (final origin in content.origins) {
      for (final start in newRun(content, origin: origin.id.value).snapshot.startRegions) {
        final home = start.region;
        Map<String, (bool helps, bool hurts)> previews(Simulation sim) => {
          for (final g in sim.snapshot.genes)
            if (g.preview case final p?) g.id.value: (p.helpedRegions.contains(home), p.hurtRegions.contains(home)),
        };
        final sim = newRun(content, origin: origin.id.value)..submit(PlaceLife(home));
        final placed = previews(sim);
        sim.step();
        // Where some already leave, those left eat better: nobody can tell.
        if (sim.state.playerSpecies.populations.length > 1) continue;
        expect(placed, previews(sim), reason: '${origin.id.value} on ${home.value}');
        same++;
      }
    }
    expect(same, greaterThan(5));
  });

  test('under a warned change of climate the preview also gives the counts it will have then', () {
    EventInstance event(String id, {EventTargetRef target = const EventTargetRef.world(), int start = 1}) =>
        EventInstance(id: 1, def: content.eventById[EventId(id)]!, target: target, startEpoch: start, phase: EventPhase.warned);

    Simulation warned(EventInstance e) {
      final sim = placed(c: quietContent());
      for (final r in ['glare_flats', 'cinder_terraces']) {
        sim.put(0, r, 30);
      }
      sim.closeAllRoutes();
      own(sim, ['frost_lattice']);
      sim.state.player.revealed.addAll(content.genes.map((g) => g.id));
      sim.run(10);
      sim.state.events.add(e);
      refresh(sim);
      return sim;
    }

    (int, int, int) counts(GenePreview p) => (p.helped, p.unchanged, p.hurt);

    final sim = warned(event('long_winter'));
    final before = {for (final g in sim.snapshot.genes) g.id: ?g.preview};
    // The same moment with the winter begun: what each gene does then.
    sim.state.events.single.phase = EventPhase.active;
    refresh(sim);
    var differ = 0;
    for (final g in sim.snapshot.genes.where((g) => g.preview != null)) {
      final during = before[g.id]!.during;
      expect(counts(during?.preview ?? before[g.id]!), counts(g.preview!), reason: g.id.value);
      expect(during?.event, anyOf(isNull, const EventId('long_winter')));
      expect(g.preview!.during, isNull, reason: 'it is the climate of today');
      if (during != null) differ++;
    }
    expect(differ, greaterThan(0));

    // The route events move no dial; and a gene ready when the winter is over
    // has nothing to say about it.
    final flood = warned(event('great_flood', target: EventTargetRef.route(content.routes.first.id)));
    expect(flood.snapshot.genes.where((g) => g.preview?.during != null), isEmpty);
    final late_ = warned(event('long_winter', start: 1));
    late_.state.tick = late_.state.events.single.endEpoch * b.ticksPerEpoch - 5;
    refresh(late_);
    expect(late_.snapshot.genes.where((g) => g.preview?.during != null), isEmpty);

    // A lasting change: more rough ground for good.
    final uplift = warned(event('uplift', target: const EventTargetRef.region(RegionId('glare_flats'))));
    final rowing = gene(uplift, 'rowing_cilia').preview!;
    expect(rowing.helpedRegions, isNot(contains(const RegionId('glare_flats'))));
    expect(rowing.during!.preview.helpedRegions, contains(const RegionId('glare_flats')));
  });

  test('the snapshot says which owned gene can be dropped and which gene pins it', () {
    final sim = placed();
    own(sim, ['frost_lattice', 'ice_mantle', 'ember_skin', 'tempered_hide']);
    refresh(sim);
    expect(gene(sim, 'ice_mantle').canDrop, isTrue); // the top of Cold
    expect(gene(sim, 'ice_mantle').dropTicks, 12);
    expect(gene(sim, 'frost_lattice').canDrop, isFalse); // the next in its chain needs it
    expect(gene(sim, 'frost_lattice').requiredBy, const GeneId('ice_mantle'));
    expect(gene(sim, 'ember_skin').canDrop, isFalse);
    expect(gene(sim, 'ember_skin').requiredBy, const GeneId('tempered_hide'));
    expect(gene(sim, 'tempered_hide').canDrop, isFalse); // a combination never drops
  });
}
