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
  group('the mark of a gene is the first of these that is true:', () {
    const trait = StageCheckKind.trait;
    for (final (what, gene, kind, count, hurts, helps) in [
      ('brings the next stage closer', geneView('ember_skin', needs: trait, now: counts(helps: 3)), GeneMarkKind.stage, 0, 0, 0),
      ('and says what it hurts', geneView('ember_skin', needs: trait, now: counts(helps: 1, hurts: 2)), GeneMarkKind.stage, 0, 2, 0),
      ('helps, and no fewer than it hurts', geneView('ember_skin', now: counts(helps: 2, hurts: 2, opens: 1)), GeneMarkKind.helps, 2, 2, 0),
      ('opens regions', geneView('ember_skin', now: counts(helps: 1, hurts: 2, opens: 3)), GeneMarkKind.opens, 3, 2, 0),
      ('will help in the event', geneView('ember_skin', now: counts(hurts: 1), soon: counts(helps: 2, hurts: 1)), GeneMarkKind.soon, 2, 1, 0),
      ('hurts', geneView('ember_skin', now: counts(helps: 1, hurts: 2), soon: counts(helps: 1, hurts: 2)), GeneMarkKind.hurts, 2, 0, 1),
      ('changes nothing', geneView('ember_skin', now: counts(same: 3), soon: counts(hurts: 1)), GeneMarkKind.same, 0, 0, 0),
    ]) {
      test(what, () {
        final mark = geneMark(gene)!;
        expect((mark.kind, mark.count, mark.alsoHurts, mark.alsoHelps), (kind, count, hurts, helps));
      });
    }

    test('it says which event and which regions', () {
      expect(geneMark(geneView('ember_skin', soon: counts(helps: 1)))!.event, longWinter);
      final opens = geneView('ember_skin', now: counts(opens: 2));
      expect(geneMark(opens)!.regions, opens.preview!.opens);
    });
  });

  test('only a gene the player could get has a mark: waiting for nothing, for EP or for a free slot', () {
    GeneMark? mark({GeneDisplay display = GeneDisplay.revealed, RejectionReason? blockedBy}) =>
        geneMark(geneView('ember_skin', display: display, blockedBy: blockedBy));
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

  group('the best picks:', () {
    final era = StagedEra(origin: 'earth').sim.snapshot;
    const dear = RejectionReason.notEnoughEp;
    List<String> picks(List<GeneView> genes, {Stage stage = Stage.complexLife, CauseKind? collapse}) => [
      for (final pick in bestPicks(
        era.withGenes(genes, stage: stage),
        testContent,
        decline: collapse == null ? null : Decline(lost: 100, cause: Cause(collapse, -100)),
      ))
        pick.value,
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
