// What the game says of each gene now, and which ones it calls good picks
// (spec gene-trees-ui, «The best picks»; 08 §6.6).

import 'package:evolution_inc/app/decline_watch.dart';
import 'package:evolution_inc/app/gene_advice.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import 'achievements/era_harness.dart';
import '../ui/test_app.dart';
import 'gene_views.dart';

void main() {
  final era = StagedEra(origin: 'earth').sim.snapshot;

  group('the mark of a gene is the first of these that is true:', () {
    const trait = StageCheckKind.trait;
    for (final (what, gene, kind, count, hurts, helps) in [
      ('brings the next stage closer', geneView('ember_skin', needs: trait, now: counts(helps: 3)), GeneMarkKind.stage, 0, 0, 0),
      ('and says what it hurts', geneView('ember_skin', needs: trait, now: counts(helps: 1, hurts: 2)), GeneMarkKind.stage, 0, 2, 0),
      ('helps, and no fewer than it hurts', geneView('ember_skin', now: counts(helps: 2, hurts: 2, opens: 1)), GeneMarkKind.helps, 2, 2, 0),
      ('will help in the event, and says what it hurts in it, not today', geneView('ember_skin', now: counts(hurts: 4, opens: 1), soon: counts(helps: 2, hurts: 1)), GeneMarkKind.soon, 2, 1, 0),
      ('opens regions', geneView('ember_skin', now: counts(helps: 1, hurts: 2, opens: 3)), GeneMarkKind.opens, 3, 2, 0),
      ('hurts', geneView('ember_skin', now: counts(helps: 1, hurts: 2), soon: counts(helps: 1, hurts: 2)), GeneMarkKind.hurts, 2, 0, 1),
      ('hurts more than it helps in the event it is for', geneView('ember_skin', now: counts(hurts: 5), soon: counts(helps: 1, hurts: 6)), GeneMarkKind.hurts, 5, 0, 0),
      ('changes nothing', geneView('ember_skin', now: counts(same: 3), soon: counts(hurts: 1)), GeneMarkKind.same, 0, 0, 0),
    ]) {
      test(what, () {
        final mark = geneMark(gene, era)!;
        expect((mark.kind, mark.count, mark.alsoHurts, mark.alsoHelps), (kind, count, hurts, helps));
      });
    }

    test('it says which event and which regions', () {
      expect(geneMark(geneView('ember_skin', soon: counts(helps: 1)), era)!.event, longWinter);
      final opens = geneView('ember_skin', now: counts(opens: 2));
      expect(geneMark(opens, era)!.regions, opens.preview!.opens);
    });
  });

  test('only a gene the player could get has a mark: waiting for nothing, for EP or for a free slot', () {
    GeneMark? mark({GeneDisplay display = GeneDisplay.revealed, RejectionReason? blockedBy}) =>
        geneMark(geneView('ember_skin', display: display, blockedBy: blockedBy), era);
    for (final reason in [null, RejectionReason.notEnoughEp, RejectionReason.noFreeSlot]) {
      expect(mark(blockedBy: reason), isNotNull, reason: '$reason');
    }
    for (final reason in [RejectionReason.needsParent, RejectionReason.stageLocked, RejectionReason.traitMaxed]) {
      expect(mark(blockedBy: reason), isNull, reason: '$reason');
    }
    for (final display in GeneDisplay.values.where((d) => d != GeneDisplay.revealed)) {
      expect(mark(display: display), isNull, reason: '$display');
    }
  });

  /// A gene that takes [viewDevTicks], beside a society that fills its
  /// knowledge without it in [ticksLeft].
  Snapshot learning(GeneView gene, {required int? ticksLeft}) => era.withGenes(
    [gene],
    stage: Stage.society,
    society: SocietyView(
      status: SocietyStatus.active,
      cohesion: 1,
      cohesionTarget: 1,
      cohesionNeeded: 0.5,
      knowledge: 1,
      knowledgeMax: 100,
      knowledgePerTick: 1,
      knowledgeTicksLeft: ticksLeft,
      cohesionTerms: const [],
    ),
  );
  final lastEpoch = era.epochsPerEra * era.ticksPerEpoch - viewDevTicks;

  test('a gene brings no stage closer if the stage comes first without it, or the era ends first', () {
    final gene = geneView('far_mind', needs: StageCheckKind.knowledge, now: counts(hurts: 2));
    for (final (ticksLeft, stage) in [(null, true), (viewDevTicks + 1, true), (viewDevTicks, false)]) {
      final s = learning(gene, ticksLeft: ticksLeft);
      expect(geneMark(gene, s)!.kind, stage ? GeneMarkKind.stage : GeneMarkKind.hurts, reason: '$ticksLeft');
      expect(bestPicks(s, testContent), stage ? hasLength(1) : isEmpty, reason: '$ticksLeft');
    }
    expect(geneMark(gene, era.withGenes([gene], tick: lastEpoch - 1))!.kind, GeneMarkKind.stage);
    expect(geneMark(gene, era.withGenes([gene], tick: lastEpoch))!.kind, GeneMarkKind.hurts);
  });

  test('ready for the event: counting the wait for EP and for a slot; only a gene that helps more in it', () {
    const winter = EventView(
      instance: 1,
      event: longWinter,
      target: EventTargetRef.world(),
      phase: EventPhase.warned,
      startEpoch: 1,
      endEpoch: 3,
    );
    bool? before(GeneView g, {double ep = 50, int tick = 0}) =>
        readyForEvent(g, era.withGenes([g], ep: ep, income: 0.5, tick: tick, events: [winter]))?.before;
    final cold = geneView('frost_lattice', now: counts(hurts: 1), soon: counts(helps: 1));
    final lastChance = era.ticksPerEpoch - viewDevTicks;
    expect(before(cold, tick: lastChance), isTrue);
    expect(before(cold, tick: lastChance + 1), isFalse);
    final dear = geneView('frost_lattice', now: counts(hurts: 1), soon: counts(helps: 1), blockedBy: RejectionReason.notEnoughEp);
    expect(before(dear, ep: 50 - 0.5 * lastChance), isTrue);
    expect(before(dear, ep: 50 - 0.5 * (lastChance + 1)), isFalse);
    expect(before(geneView('chorus', now: counts(helps: 1), soon: counts(helps: 1, hurts: 1))), isNull);
    expect(before(geneView('ice_mantle', now: counts(hurts: 1), soon: counts(helps: 1), blockedBy: RejectionReason.needsParent)), isNull);
  });

  group('the best picks:', () {
    const dear = RejectionReason.notEnoughEp;
    Decline? falls(CauseKind? kind) => kind == null ? null : Decline(lost: 100, cause: Cause(kind, -100));
    List<PickKind> kinds(List<GeneView> genes) => [for (final pick in bestPicks(era.withGenes(genes), testContent)) pick.kind];
    List<String> picks(List<GeneView> genes, {Stage stage = Stage.complexLife, CauseKind? collapse, int? tick}) => [
      for (final pick in bestPicks(era.withGenes(genes, stage: stage, tick: tick), testContent, decline: falls(collapse)))
        pick.gene.id.value,
    ];
    final helps = counts(helps: 1), opens = counts(opens: 1);

    test('only what can be developed now or only lacks EP; none while the slots are busy', () {
      expect(picks([geneView('ember_skin', now: helps), geneView('slow_burn', now: helps, blockedBy: dear)]), ['ember_skin', 'slow_burn']);
      for (final reason in [RejectionReason.noFreeSlot, RejectionReason.needsParent, RejectionReason.stageLocked]) {
        expect(picks([geneView('ember_skin', now: helps, blockedBy: reason)]), isEmpty, reason: '$reason');
      }
      expect(picks([geneView('ember_skin', now: helps, display: GeneDisplay.developing)]), isEmpty);
    });

    test('a gene without a reason is none', () {
      expect(picks([geneView('ember_skin'), geneView('slow_burn', now: counts(hurts: 1))]), isEmpty);
    });

    test('by reason: the next stage, then help, then regions', () {
      expect(
        picks([
          geneView('ember_skin', now: opens),
          geneView('slow_burn', now: helps),
          geneView('spark_nodes', needs: StageCheckKind.trait, now: counts(hurts: 3)),
        ]),
        ['spark_nodes', 'slow_burn', 'ember_skin'],
      );
    });

    test('in a collapse, first what answers it, as «What can help» orders it; nothing for the next stage', () {
      final genes = [
        geneView('ember_skin', now: helps),
        geneView('heat_vents', now: counts(helps: 2)),
        geneView('slow_burn', now: counts(helps: 3)),
        geneView('spark_nodes', needs: StageCheckKind.trait),
      ];
      expect(picks(genes, collapse: CauseKind.heat), ['heat_vents', 'ember_skin', 'slow_burn']);
      // The next one is already on its way: it isn't advised again.
      expect(picks([...genes.skip(1), geneView('ember_skin', display: GeneDisplay.developing)], collapse: CauseKind.heat), ['heat_vents', 'slow_burn']);
    });

    test('help: at least one, no fewer than it hurts, and the most of them once those are taken away', () {
      expect(
        picks([
          geneView('ember_skin', now: counts(helps: 1, hurts: 2)),
          geneView('frost_lattice', now: counts(helps: 3, hurts: 2)),
          geneView('slow_burn', now: counts(helps: 2)),
        ]),
        ['slow_burn', 'frost_lattice'],
      );
    });

    test('the counts of the event that is coming take the place of today\'s', () {
      expect(
        picks([
          geneView('ember_skin', now: counts(helps: 3), soon: counts(hurts: 3)),
          geneView('frost_lattice', now: counts(hurts: 1), soon: counts(helps: 2)),
        ]),
        ['frost_lattice'],
      );
    });

    test('regions: at least as many as it hurts, the most first, then what hurts fewer; not for a society', () {
      final genes = [
        geneView('ember_skin', now: counts(opens: 1, hurts: 2)),
        geneView('frost_lattice', now: counts(opens: 2, hurts: 1)),
        geneView('slow_burn', now: counts(opens: 2)),
      ];
      expect(picks(genes), ['slow_burn', 'frost_lattice']);
      expect(picks(genes, stage: Stage.society), isEmpty);
      // Of the event that is coming: whom it hurts then, and only a region it
      // won't close again.
      expect(
        picks([
          geneView('ember_skin', now: opens, soon: counts(opens: 1, hurts: 2)),
          geneView('frost_lattice', now: opens, soon: counts(same: 1)),
          geneView('slow_burn', now: counts(same: 1), soon: opens),
          geneView('heat_vents', now: counts(opens: 1, hurts: 2), soon: opens),
        ]),
        ['heat_vents'],
      );
    });

    test('the next stage: a trait it asks for before knowledge or cohesion, then what hurts fewer', () {
      GeneView needs(String id, StageCheckKind kind, [int hurts = 0]) => geneView(id, needs: kind, now: counts(hurts: hurts));
      expect(picks([needs('kin_bonds', StageCheckKind.cohesion), needs('echo_loops', StageCheckKind.trait, 2)]), ['echo_loops', 'kin_bonds']);
      expect(picks([needs('kin_bonds', StageCheckKind.trait, 2), needs('echo_loops', StageCheckKind.trait, 1)]), ['echo_loops', 'kin_bonds']);
    });

    test('among equals, what can be developed now, then the cheaper, then the order of the genes', () {
      GeneView dearer(String id) => geneView(id, now: helps, blockedBy: dear);
      expect(picks([dearer('ember_skin'), dearer('frost_lattice'), geneView('slow_burn', now: helps, cost: 80)]), ['slow_burn', 'ember_skin']);
      expect(picks([geneView('ember_skin', now: helps, cost: 60), geneView('slow_burn', now: helps)]), ['slow_burn', 'ember_skin']);
      expect(picks([geneView('slow_burn', now: helps), geneView('ember_skin', now: helps)]), ['ember_skin', 'slow_burn']);
    });

    test('those that can be developed now go first on the list, but take no one\'s place in it', () {
      GeneView stage(String id) => geneView(id, needs: StageCheckKind.trait, blockedBy: dear);
      final genes = [stage('spark_nodes'), stage('echo_loops'), geneView('slow_burn', now: helps), geneView('ember_skin', now: opens)];
      expect(picks(genes), ['slow_burn', 'spark_nodes', 'echo_loops']);
    });

    test('the last one readies most for the event that is coming, unless another does already', () {
      GeneView cold(String id, {Counts? soon}) => geneView(id, now: counts(hurts: 5), soon: soon ?? counts(helps: 3, hurts: 2));
      final stage = [for (final id in ['spark_nodes', 'echo_loops']) geneView(id, needs: StageCheckKind.trait)];
      final helping = geneView('slow_burn', now: counts(helps: 3));
      expect(picks([cold('frost_lattice')]), ['frost_lattice']);
      // In the place of the third, and after what can't be paid for yet.
      expect(picks([...stage, helping, cold('frost_lattice')]), ['spark_nodes', 'echo_loops', 'frost_lattice']);
      final saving = [for (final id in ['spark_nodes', 'echo_loops']) geneView(id, needs: StageCheckKind.trait, blockedBy: dear)];
      expect(picks([...saving, helping, cold('frost_lattice')]), ['spark_nodes', 'echo_loops', 'frost_lattice']);
      // One of them is enough: the one that hurts fewest for whom it helps.
      expect(picks([...stage, helping, cold('ember_skin', soon: counts(helps: 3, hurts: 3)), cold('frost_lattice')]), ['spark_nodes', 'echo_loops', 'frost_lattice']);
      final another = geneView('slow_burn', now: helps, soon: counts(helps: 2));
      expect(picks([...stage, another, cold('frost_lattice')]), ['spark_nodes', 'echo_loops', 'slow_burn']);
      // Never one that hurts more than it helps in the event it is for.
      expect(picks([cold('frost_lattice', soon: counts(helps: 1, hurts: 6))]), isEmpty);
      // The event must raise whom it helps.
      expect(picks([geneView('frost_lattice', now: counts(helps: 1, hurts: 2), soon: counts(helps: 1, hurts: 2))]), isEmpty);
    });

    test('each says when it pays: now, in the event that is coming, or once it can be paid for, in this order', () {
      final genes = [
        geneView('ember_skin', needs: StageCheckKind.trait, blockedBy: dear),
        geneView('frost_lattice', now: counts(hurts: 1), soon: counts(helps: 2)),
        geneView('slow_burn', now: opens, soon: opens),
      ];
      expect(picks(genes), ['slow_burn', 'frost_lattice', 'ember_skin']);
      expect(kinds(genes), [PickKind.now, PickKind.event, PickKind.saving]);
      expect(kinds([geneView('frost_lattice', now: counts(hurts: 5), soon: counts(helps: 3, hurts: 2), blockedBy: dear)]), [PickKind.saving]);
    });

    test('only what is ready before the era ends, also in a collapse', () {
      final genes = [geneView('ember_skin', now: helps), geneView('frost_lattice', now: counts(hurts: 1), soon: counts(helps: 1, hurts: 1))];
      expect(picks(genes, tick: lastEpoch - 1), hasLength(2));
      for (final collapse in [null, CauseKind.heat]) {
        expect(picks(genes, tick: lastEpoch, collapse: collapse), isEmpty);
      }
    });

    test('with none, it says why; not while none could start anyway', () {
      NoPick? why(List<GeneView> genes, {Stage? stage, CauseKind? collapse, int? tick}) =>
          noPick(era.withGenes(genes, stage: stage, tick: tick), decline: falls(collapse));
      final found = [geneView('ember_skin', now: counts(hurts: 1))];
      expect(why(found, stage: Stage.cells), NoPick.cells);
      expect(why(found, stage: Stage.complexLife), NoPick.costs);
      expect(why(found, stage: Stage.civilization), NoPick.civilization);
      expect(why(found, stage: Stage.civilization, collapse: CauseKind.hunger), NoPick.collapse);
      expect(why(found, collapse: CauseKind.hunger, tick: lastEpoch), NoPick.eraEnds);
      expect(why([geneView('ember_skin', blockedBy: RejectionReason.noFreeSlot)]), isNull);
    });

    test('three at most, and no more than two for the same reason', () {
      final genes = [
        for (final id in ['spark_nodes', 'echo_loops', 'kin_bonds']) geneView(id, needs: StageCheckKind.trait),
        for (final id in ['ember_skin', 'frost_lattice']) geneView(id, now: helps),
      ];
      expect(picks(genes), ['spark_nodes', 'echo_loops', 'ember_skin']);
      expect(picks(genes.take(3).toList()), ['spark_nodes', 'echo_loops']);
    });
  });
}
