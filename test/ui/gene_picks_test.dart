// What each gene would do, on its card, and the good picks of the Genes screen
// (spec gene-trees-ui). The rule is tested in test/app/gene_advice_test.dart.

import 'package:evolution_inc/app/gene_advice.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/play/gene_bits.dart';
import 'package:evolution_inc/ui/play/gene_mark.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/gene_texts.dart';
import 'package:evolution_inc/ui/play/gene_tree.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/gene_views.dart';
import 'game_harness.dart';
import 'screen_harness.dart';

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
    expect(find.bySemanticsLabel('Body'), findsOneWidget);
    // Which land, only a label has the room to say.
    const opens = 'could also live in Furnace Spires, 25 EP, you can develop it';
    expect(find.bySemanticsLabel('Ember Skin, Heat resistance level 1, good pick now, $opens'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Slow Burn, Efficiency level 1, hurts 1 of your populations, 25 EP')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Ember Skin, $opens'));
    await tester.pumpAndSettle();
    expect(inPane(GenePane, 'Good pick now'), findsOneWidget);
    expect(inPane(GenePane, 'Could also live in: Furnace Spires'), findsOneWidget);
    await tester.tap(find.text('Develop for 25 EP'));
    await tester.pumpAndSettle();
    expect(inPane(GenePane, 'Good pick now'), findsNothing);

    // The other one lacks EP now.
    const empty = Offset(330, 100);
    await tester.tapAt(empty);
    await tester.pumpAndSettle();
    expect(find.text('Worth saving for'), findsOneWidget);
    expect(find.bySemanticsLabel('Survival, 1 good pick'), findsOneWidget);

    // With both slots busy nothing can start.
    setEp(s.controller, 100);
    s.controller.submit(const BuyGene(GeneId('slow_burn')));
    await tester.pumpAndSettle();
    expect(find.text('Both slots are busy. A gene can start when one finishes.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('good pick')), findsNothing);
    handle.dispose();
  });

  testWidgets('with no good pick, saving is a move too', (tester) async {
    await pumpGame(tester, settings: played, origin: const OriginId('fire'), home: const RegionId('cinder_terraces'));
    await openGenes(tester);
    expect(inPane(GenesSpeciesPane, 'Nothing helps right now'), findsOneWidget);
    expect(find.textContaining('Keeping your EP is a good move too'), findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is GeneNode && w.advised), findsNothing);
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
