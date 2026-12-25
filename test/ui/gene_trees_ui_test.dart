import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/gene_tree.dart';
import 'package:evolution_inc/ui/screens/genes_screen.dart';
import 'package:evolution_inc/ui/widgets/buttons.dart';
import 'package:evolution_inc/ui/widgets/gene_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'screen_harness.dart';
import 'test_app.dart';

void main() {
  Future<void> openGenes(WidgetTester tester) async {
    await tester.tap(find.text('Genes'));
    await tester.pumpAndSettle();
  }

  GeneView view(AppServices s, String id) => s.controller.snapshot.value!.genes.firstWhere((g) => g.id.value == id);

  testWidgets('time stops while Genes is open and goes on as it was (LX-01)', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.controller.play(2);
    await tester.pump();
    await tester.tap(find.text('Genes'));
    await settleFrames(tester);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.tap(find.byTooltip('Back'));
    await settleFrames(tester);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 2));

    // A game the player paused stays paused.
    s.controller.pause();
    await tester.pump();
    await openGenes(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(GenesScreen), findsNothing);
    expect(s.controller.clock.value.paused, isTrue);
  });

  testWidgets('Develop starts the gene and stays there; empty space goes back to the species', (tester) async {
    final (s, _) = await pumpGame(tester);
    await openGenes(tester);
    expect(find.text('Your species'), findsOneWidget);
    await tester.tap(find.widgetWithText(GeneNode, 'Frost Lattice'));
    await tester.pumpAndSettle();
    expect(find.text('Your species'), findsNothing);
    // 20 ticks at Water's speed.
    expect(find.text('Ready in 0.3 epochs (20 s at 1×)'), findsOneWidget);
    await tester.tap(find.text('Develop for 25 EP'));
    await tester.pumpAndSettle();
    expect(view(s, 'frost_lattice').display, GeneDisplay.developing);
    expect(find.text('0.3 epochs'), findsOneWidget, reason: 'its node');
    expect(find.textContaining('Develop for'), findsNothing);
    expect(find.text("Time stands still while you're here."), findsOneWidget);
    expect(find.text('Slots busy: 1 of 2'), findsOneWidget);
    await tester.tapAt(const Offset(330, 100));
    await tester.pumpAndSettle();
    expect(find.text('Your species'), findsOneWidget);
  });

  testWidgets('from one gene to another and back, faster than they fade, breaks nothing', (tester) async {
    await pumpGame(tester);
    await openGenes(tester);
    Finder node(String gene) => find.descendant(of: find.byType(GeneTree), matching: find.text(gene));
    await tester.tap(node('Ember Skin'));
    await tester.pumpAndSettle();
    for (final gene in ['Frost Lattice', 'Ember Skin', 'Frost Lattice']) {
      await tester.tap(node(gene));
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(GenePane), matching: find.text('Frost Lattice')), findsOneWidget);
  });

  testWidgets('a gene that can\'t be developed says why, to a screen reader too; Drop asks first; a pinned gene has no Drop',
      (tester) async {
    final (s, _) = await pumpGame(tester);
    final st = debugStateOf(s.controller.simulation!);
    st.player.ep = 3;
    st.playerSpecies.owned.addAll(const [GeneId('ember_skin'), GeneId('frost_lattice'), GeneId('tempered_hide'), GeneId('slow_burn')]);
    st.player.revealed.addAll(const [GeneId('heat_vents'), GeneId('ice_mantle'), GeneId('tempered_hide'), GeneId('thrift_cells'), GeneId('furnace_core')]);
    s.controller.submit(const DropGene(Traits.communication)); // republish
    await tester.pump();
    await openGenes(tester);

    // Not enough EP: how many are missing, and why it costs that.
    const priceNote = 'Each gene you have makes the next ones cost more.';
    await tester.tap(find.text('Heat Vents'));
    await tester.pumpAndSettle();
    expect(find.text('Needs ${(view(s, 'heat_vents').cost! - 3).ceil()} more EP'), findsOneWidget);
    expect(find.text(priceNote), findsOneWidget);

    // Locked: the node says only that, its label the reason.
    expect(find.bySemanticsLabel(RegExp('^Furnace Core, Heat resistance level 3, Needs Heat Vents\$')), findsOneWidget);
    await tester.tap(find.text('Furnace Core'));
    await tester.pumpAndSettle();
    expect(find.text('Needs Heat Vents'), findsOneWidget);
    expect(find.text(priceNote), findsNothing);

    // Pinned by the combination gene: no Drop, and the reason.
    await tester.tap(find.text('Ember Skin'));
    await tester.pumpAndSettle();
    expect(find.text('Drop gene'), findsNothing);
    expect(find.text('Tempered Hide needs it, so it can\'t be dropped.'), findsOneWidget);

    // Slow Burn can drop: it asks first.
    await tester.tap(find.text('Slow Burn'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drop gene'));
    await tester.pumpAndSettle();
    expect(find.text('Drop Slow Burn?'), findsOneWidget);
    expect(view(s, 'slow_burn').display, GeneDisplay.owned);
    await tester.tap(find.text('Drop gene').last);
    await tester.pumpAndSettle();
    expect(view(s, 'slow_burn').display, GeneDisplay.dropping);
    expect(find.byType(GenesScreen), findsOneWidget);
  });

  testWidgets('a «?» names only the parents already found; a chain\'s end is its trait\'s highest level', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester, settings: played);
    final player = debugStateOf(s.controller.simulation!).player;
    Future<void> reveal(String id) async {
      player.revealed.add(GeneId(id));
      s.controller.submit(const DropGene(Traits.communication)); // republish
      await tester.pumpAndSettle();
    }

    await reveal('kin_bonds');
    await openGenes(tester);
    await tester.tap(find.text('Mind'));
    await tester.pumpAndSettle();
    // Common Larder, from Kin Bonds and Thrift Cells, still a «?» at most.
    expect(find.text('+ Thrift Cells'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Thrift Cells')), findsNothing);
    await reveal('thrift_cells');
    expect(find.text('+ Thrift Cells'), findsOneWidget);
    final larder = find.bySemanticsLabel('Not found yet, needs Thrift Cells and Kin Bonds');
    expect(larder, findsOneWidget);
    await tester.tap(larder);
    await tester.pumpAndSettle();
    expect(find.text('Develop Thrift Cells and Kin Bonds and it will show itself.'), findsOneWidget);

    // Water starts one level up in Efficiency.
    await reveal('quiet_metabolism');
    await tester.tap(find.text('Survival'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Quiet Metabolism, Efficiency level 3,')), findsOneWidget);
    handle.dispose();
  });

  for (final language in ['en', 'es']) {
    testWidgets('what can\'t be undone is read before choosing, without scrolling, $language', (tester) async {
      final (s, _) = await pumpGame(tester, settings: played, language: language);
      final st = debugStateOf(s.controller.simulation!)..player.ep = 1000;
      st.stage = Stage.society;
      for (final gene in s.content.genes.where((g) => g.combination)) {
        st.playerSpecies.owned.addAll(gene.requires);
        st.player.revealed.addAll([...gene.requires, gene.id]);
      }
      s.controller.submit(const DropGene(Traits.communication)); // republish
      await tester.pumpAndSettle();
      await openGenes(tester);
      for (final gene in s.content.genes.where((g) => g.combination)) {
        await tester.tap(find.text(s.content.treeById[gene.tree]!.name.inLanguage(language)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(gene.name.inLanguage(language)).first);
        await tester.pumpAndSettle();
        final warning = find.textContaining(language == 'en' ? 'Permanent.' : 'Permanente.');
        final text = find.descendant(of: find.byType(GenePane), matching: find.byType(SingleChildScrollView));
        expect(tester.getRect(warning).bottom, lessThanOrEqualTo(tester.getRect(text).bottom), reason: gene.id.value);
      }
    });
  }

  testWidgets('with the legend open, the gene chosen comes back at a tap', (tester) async {
    await pumpGame(tester, settings: played);
    await openGenes(tester);
    final node = find.widgetWithText(GeneNode, 'Frost Lattice');
    await tester.tap(node);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('What the marks mean'));
    await tester.pumpAndSettle();
    expect(find.byType(GenesLegendPane), findsOneWidget);
    await tester.tap(node);
    await tester.pumpAndSettle();
    expect(find.byType(GenePane), findsOneWidget);
    await tester.tap(node);
    await tester.pumpAndSettle();
    expect(find.byType(GenesSpeciesPane), findsOneWidget);
  });

  testWidgets('«See genes» on a warning opens the gene that answers it', (tester) async {
    for (final (event, gene) in [
      ('long_winter', 'Frost Lattice'),
      ('warm_pulse', 'Ember Skin'),
      // No gene keeps a land bridge or burning hail away.
      ('burning_hail', null),
    ]) {
      final (s, _) = await pumpGame(tester, settings: played);
      scheduleEvent(s, event, event == 'burning_hail' ? const EventTargetRef.allRegions() : const EventTargetRef.world());
      s.controller.advance(1);
      await tester.pumpAndSettle();
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('See genes'), gene == null ? findsNothing : findsOneWidget, reason: event);
      if (gene != null) {
        await tester.tap(find.text('See genes'));
        await tester.pumpAndSettle();
        expect(find.descendant(of: find.byType(GenePane), matching: find.text(gene)), findsOneWidget);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a hunter\'s card leads to Strength, a grazer\'s to no gene', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    for (final rival in s.content.rivals) {
      s.controller.debugPublish([RivalWarned(rival.id, 1)]);
      await tester.pumpAndSettle();
      expect(find.text('See genes'), rival.predator ? findsOneWidget : findsNothing, reason: rival.id.value);
      await tester.tap(find.text(rival.predator ? 'See genes' : 'Got it'));
      await tester.pumpAndSettle();
      if (!rival.predator) continue;
      final gene = tester.widget<GenePane>(find.byType(GenePane)).id;
      expect(s.content.geneById[gene]!.trait, Traits.strength);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }
  });

  for (final (size, insets) in [(smallPhone, EdgeInsets.zero), (largePhone, const EdgeInsets.only(left: 59, bottom: 21))]) {
    for (final (language, scale) in [('en', 1.0), ('es', 1.0), ('es', 1.3), ('en', 2.0), ('es', 2.0)]) {
      testWidgets('Genes fits ${size.width.round()}×${size.height.round()}, $language at ${(scale * 100).round()}%', (tester) async {
        final (s, _) = await pumpGame(tester, settings: played, size: size, insets: insets, language: language, textScale: scale);
        // Every state at once, with a large sum of EP.
        final st = debugStateOf(s.controller.simulation!)..player.ep = 1042;
        st.stage = Stage.society;
        final genes = s.content.genes;
        st.playerSpecies.owned.addAll([for (final g in genes) if (g.tier < 3 && !g.combination && g.id.value != 'ember_skin') g.id]);
        st.player.revealed.addAll([for (final g in genes) g.id]);
        s.controller.submit(const BuyGene(GeneId('ember_skin')));
        await tester.pump();
        await openGenes(tester);
        expect(tester.takeException(), isNull);
        final pane = size.width - (size == smallPhone ? 264 : 300 + 59);
        for (final tree in s.content.trees) {
          await tester.tap(find.text(tree.name.inLanguage(language)));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: tree.id.value);
          // It opens on the last tier found, Mind's fourth too.
          final last = genes.where((g) => g.tree == tree.id).reduce((a, b) => b.tier > a.tier ? b : a);
          expect(tester.getRect(find.text(last.name.inLanguage(language)).first).right, lessThanOrEqualTo(pane));
          // The parents from other trees, each within its node.
          for (final chip in find.textContaining('+ ').evaluate()) {
            await tester.ensureVisible(find.byWidget(chip.widget));
            await tester.pumpAndSettle();
            final r = tester.getRect(find.byWidget(chip.widget));
            expect(r.left, greaterThanOrEqualTo(insets.left), reason: '${chip.widget}');
            expect(r.right, lessThanOrEqualTo(pane), reason: '${chip.widget}');
            final nodes = [for (final n in find.byType(GeneNode).evaluate()) tester.getRect(find.byWidget(n.widget))];
            expect(nodes.where((n) => n.left <= r.left && r.right <= n.right && n.top <= r.bottom && r.top <= n.top), hasLength(1), reason: '${chip.widget}');
            // It takes no taps of the card above.
            final touch = tester.getRect(find.ancestor(of: find.byWidget(chip.widget), matching: find.byType(GestureDetector)).first);
            expect(nodes.where((n) => n.overlaps(touch)), hasLength(1), reason: '${chip.widget}');
          }
          for (final g in genes.where((g) => g.tree == tree.id)) {
            // Its name, with no word broken in two.
            final name = tester.renderObject<RenderParagraph>(
              find.descendant(of: find.text(g.name.inLanguage(language)), matching: find.byType(RichText)).first,
            );
            for (final word in RegExp(r'\S+').allMatches(g.name.inLanguage(language))) {
              final lines = name.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end)).map((b) => b.top);
              expect(lines.toSet(), hasLength(1), reason: word.group(0));
            }
            expect(name.didExceedMaxLines, isFalse, reason: g.id.value);
            final node = find.ancestor(of: find.text(g.name.inLanguage(language)), matching: find.byType(GeneNode)).first;
            await tester.ensureVisible(node);
            await tester.pumpAndSettle();
            final r = tester.getRect(node);
            expect(r.left, greaterThanOrEqualTo(insets.left), reason: g.id.value);
            expect(r.right, lessThanOrEqualTo(pane), reason: g.id.value);
            await tester.tap(node);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: g.id.value);
            // Its action is whole and in reach, with two lines at least to
            // read above it.
            final button = find.descendant(of: find.byType(GenePane), matching: find.byWidgetPredicate((w) => w is PrimaryButton || w is SecondaryButton));
            if (button.evaluate().isNotEmpty) {
              expect(tester.getRect(button).bottom, lessThanOrEqualTo(size.height - insets.bottom), reason: g.id.value);
              expect(button.hitTestable(), findsOneWidget, reason: g.id.value);
            }
            final text = find.descendant(of: find.byType(GenePane), matching: find.byType(SingleChildScrollView));
            expect(tester.getSize(text).height, greaterThanOrEqualTo(scale * 2 * AppType.body.fontSize! * AppType.body.height!), reason: g.id.value);
          }
        }
      });
    }
  }

  testWidgets('a gene chosen from outside the tree is whole in view, with its chip', (tester) async {
    // At large text the fourth row starts below the screen.
    final (s, _) = await pumpGame(tester, settings: played, textScale: 1.3, origin: const OriginId('earth'), home: const RegionId('folded_ridges'));
    debugStateOf(s.controller.simulation!).playerSpecies.populations.first.size *= 40; // it goes hungry
    setEp(s.controller, 1000);
    s.controller.advance(2);
    await tester.pump();
    await openGenes(tester);
    Rect node(String name) => tester.getRect(find.widgetWithText(GeneNode, name));
    expect(node('Slow Burn').bottom, greaterThan(smallPhone.height));
    await tester.tap(find.descendant(of: find.byType(GenesSpeciesPane), matching: find.text('Slow Burn')));
    await tester.pumpAndSettle();
    expect(node('Slow Burn').bottom, lessThanOrEqualTo(smallPhone.height));
    // The way back to the list.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(GenesSpeciesPane), findsOneWidget);
  });

  testWidgets('a gene\'s name is whole on any card, and none of its words breaks', (tester) async {
    final genes = testContent.genes;
    for (final (language, scale) in [('en', 1.0), ('es', 1.0), ('en', 1.3), ('es', 1.3)]) {
      for (var node = AppSize.geneNodeMinWidth; node <= AppSize.geneNodeMaxWidth; node += 5) {
        // A card's padding and border, and the room for a good pick's disc.
        final width = node - 2 * (AppSpace.s + 1.5) - 10;
        await pumpScreen(
          tester,
          SingleChildScrollView(
            child: Column(
              children: [
                for (final g in genes)
                  SizedBox(width: width, height: 2 * 16 * scale, child: GeneName(g.name.inLanguage(language), style: AppType.nodeName)),
              ],
            ),
          ),
          phone: (size: smallPhone, insets: EdgeInsets.zero, language: language, textScale: scale),
        );
        for (final g in genes) {
          final text = g.name.inLanguage(language);
          final name = tester.renderObject<RenderParagraph>(find.descendant(of: find.text(text), matching: find.byType(RichText)));
          expect(name.didExceedMaxLines, isFalse, reason: '$text, $width, $scale');
          for (final word in RegExp(r'\S+').allMatches(text)) {
            final lines = name.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end)).map((b) => b.top);
            expect(lines.toSet(), hasLength(1), reason: '$text, $width, $scale');
          }
        }
      }
    }
  });

  testWidgets('the Species panel opens from the strip with traits, upkeep and income', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.controller.advance(5);
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Your species:')));
    await tester.pumpAndSettle();
    expect(find.text('Your species'), findsWidgets);
    expect(find.text('Fluid Shape'), findsOneWidget);
    expect(find.text('Efficiency'), findsOneWidget);
    await scrollTo(tester, find.textContaining('of base food'));
    await scrollTo(tester, find.textContaining('EP per second'));
    expect(debugStateOf(s.controller.simulation!).stage, Stage.cells);
  });
}
