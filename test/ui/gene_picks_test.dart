// What each gene would do, on its card, and the good picks of the Genes screen
// (spec gene-trees-ui). The rule is tested in test/app/gene_advice_test.dart.

import 'package:evolution_inc/app/gene_advice.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/ui/play/gene_bits.dart';
import 'package:evolution_inc/ui/play/gene_mark.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/gene_texts.dart';
import 'package:evolution_inc/ui/play/gene_tree.dart';
import 'package:evolution_inc/ui/play/help_row.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/gene_views.dart';
import 'game_harness.dart';
import 'screen_harness.dart';
import 'test_app.dart';

void main() {
  Future<void> openGenes(WidgetTester tester) async {
    await tester.tap(find.text('Genes'));
    await tester.pumpAndSettle();
  }

  Finder inPane(Type pane, String text) => find.descendant(of: find.byType(pane), matching: find.text(text));

  testWidgets('the first gene of a first era: the list, the cards, the tabs and the pane say the same, and follow what is developed', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester, settings: played, origin: const OriginId('earth'), home: const RegionId('folded_ridges'));
    await openGenes(tester);
    expect(inPane(GenesSpeciesPane, 'Good picks now'), findsOneWidget);
    expect(find.bySemanticsLabel('Survival, 2 good picks'), findsOneWidget);
    expect(find.bySemanticsLabel('Body, 1 good pick'), findsOneWidget);
    // Each opens a land of its own, which the list names.
    expect(find.text('\ufffc\u00a0Opens Furnace Spires ▼\u00a01', findRichText: true), findsOneWidget);
    expect(find.text('\ufffc\u00a0Opens Pale Crown ▼\u00a01', findRichText: true), findsOneWidget);
    const opens = 'your species could also live in Furnace Spires, hurts 1 of your populations, 25 EP, you can develop it';
    expect(find.bySemanticsLabel('Ember Skin, Heat resistance level 1, good pick now, $opens'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Slow Burn, Efficiency level 1, hurts 1 of your populations, 25 EP')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ember Skin, $opens'));
    await tester.pumpAndSettle();
    expect(inPane(GenePane, 'Good pick now'), findsOneWidget);
    expect(inPane(GenePane, 'Your species could also live in: Furnace Spires'), findsOneWidget);
    await tester.tap(find.text('Develop for 25 EP'));
    await tester.pumpAndSettle();
    expect(inPane(GenePane, 'Good pick now'), findsNothing);

    // The others lack EP now, on the list, the cards and the pane.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(inPane(GenesSpeciesPane, 'Worth saving for'), findsOneWidget);
    expect(find.bySemanticsLabel('Survival, 1 good pick'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Frost Lattice, Cold resistance level 1, worth saving for, ')));
    await tester.pumpAndSettle();
    expect(inPane(GenePane, 'Worth saving for'), findsOneWidget);

    // With both slots busy nothing can start.
    setEp(s.controller, 100);
    s.controller.submit(const BuyGene(GeneId('slow_burn')));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Both slots are busy. A gene can start when one finishes.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('good pick')), findsNothing);
    handle.dispose();
  });

  testWidgets('the Genes button calls for the good picks that can be developed now, until they are seen', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played, origin: const OriginId('earth'), home: const RegionId('folded_ridges'));
    String? badge() => tester.widget<CornerButton>(find.descendant(of: find.byType(GenesButton), matching: find.byType(CornerButton))).badge;
    expect(badge(), '3');
    setEp(s.controller, 5);
    await tester.pump();
    expect(badge(), isNull, reason: 'worth saving for is not now');
    setEp(s.controller, 1000);
    await tester.pump();
    expect(badge(), '3', reason: 'not every gene there is EP for');
    await openGenes(tester);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(badge(), isNull);
  });

  testWidgets('in a collapse, first what answers it, and nothing for the next stage', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller, state = debugStateOf(c.simulation!), perEpoch = s.content.balance.ticksPerEpoch;
    c.advance(perEpoch * 2);
    state.playerSpecies.populations.first.size *= 40; // far more than the land can feed
    setEp(c, 1000);
    c.advance(perEpoch + 1);
    expect(state.stage, Stage.complexLife);
    expect(c.decline.current, isNotNull);
    await openGenes(tester);
    final rows = find.descendant(of: find.byType(GenesSpeciesPane), matching: find.byType(HelpRow));
    expect(find.descendant(of: rows.first, matching: find.text('Slow Burn')), findsOneWidget);
    expect(find.descendant(of: rows, matching: find.textContaining('Next stage', findRichText: true)), findsNothing);
    expect(find.descendant(of: find.byType(GeneTree), matching: find.textContaining('Next stage', findRichText: true)), findsNothing);
    await tester.tap(find.text('Mind'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(GeneTree), matching: find.textContaining('Next stage', findRichText: true)), findsWidgets);
  });

  testWidgets('the genes of the list stand under when they pay; a warned event has its own', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final genes = [
      geneView('slow_burn', now: counts(helps: 1)),
      geneView('spark_nodes', needs: StageCheckKind.trait, blockedBy: RejectionReason.notEnoughEp),
      geneView('frost_lattice', now: counts(hurts: 3), soon: counts(helps: 2, hurts: 1)),
    ];
    final snapshot = s.controller.snapshot.value!.withGenes(genes);
    final picks = bestPicks(snapshot, testContent);
    await pumpScreen(tester, Scaffold(body: GenesSpeciesPane(snapshot: snapshot, picks: picks, noPick: null, onGene: (_) {})), services: s);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    final order = ['Good picks now', 'Slow Burn', 'Good for the Long Winter', 'Frost Lattice', 'Worth saving for', 'Spark Nodes'].map(top).toList();
    expect(order, [...order]..sort());
    // Both numbers are of the winter, not one of it and one of today.
    expect(find.text('\ufffc\u00a0Will help 2 populations ▼\u00a01', findRichText: true), findsOneWidget);
  });

  testWidgets('with no good pick, it says why', (tester) async {
    // Water in Glare Flats needs nothing yet.
    await pumpGame(tester, settings: played, home: const RegionId('glare_flats'));
    await openGenes(tester);
    expect(inPane(GenesSpeciesPane, 'No good pick right now'), findsOneWidget);
    expect(find.textContaining('Keep your EP'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GeneNode && w.pick != null), findsNothing);
  });

  testWidgets('a mark without the room gives way in steps: a little smaller, in fewer words, smaller; how many it hurts stays', (tester) async {
    Future<(String, double)> shown(GeneMark mark, double width) async {
      await pumpScreen(
        tester,
        Center(
          child: SizedBox(width: width, child: Builder(builder: (context) => GeneMarkView.fitted(mark, texts: GeneTexts(context)))),
        ),
      );
      final text = find.descendant(of: find.byType(GeneMarkView), matching: find.byType(RichText)).first;
      final span = tester.widget<RichText>(text).text.toPlainText(includePlaceholders: false).replaceAll('\u00a0', ' ').trim();
      return (span, tester.getRect(text).width / tester.getSize(text).width);
    }

    const mark = GeneMark(GeneMarkKind.stage, alsoHurts: 2);
    final whole = await shown(mark, 1000);
    expect(whole, ('Next stage ▼ 2', 1));
    final width = tester.getSize(find.descendant(of: find.byType(GeneMarkView), matching: find.byType(RichText)).first).width;
    final (text, scale) = await shown(mark, width * 0.95);
    expect(text, 'Next stage ▼ 2');
    expect(scale, closeTo(0.95, 0.01));
    expect(await shown(mark, width * 0.85), ('Stage ▼ 2', 1));
    // One without a shorter text shrinks as it must.
    final (helps, small) = await shown(const GeneMark(GeneMarkKind.helps, count: 3, alsoHurts: 1), 60);
    expect(helps, '▲ Helps 3 ▼ 1');
    expect(small, lessThan(0.9));
  });

  testWidgets('an event that would only change the lands doesn\'t count the same populations again', (tester) async {
    Future<void> show(Counts soon) =>
        pumpScreen(tester, Scaffold(body: FitPreview(preview: geneView('ember_skin', now: counts(same: 2, opens: 1), soon: soon).preview!)));
    await show(counts(same: 2));
    expect(find.textContaining('Long Winter'), findsNothing);
    await show(counts(same: 1, helps: 1));
    expect(find.textContaining('Long Winter'), findsOneWidget);
  });
}
