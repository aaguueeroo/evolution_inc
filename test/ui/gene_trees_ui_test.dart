import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

void main() {
  Future<void> openGenes(WidgetTester tester) async {
    await tester.tap(find.text('Genes'));
    await tester.pumpAndSettle();
  }

  testWidgets('the Survival tree shows its nodes in their states', (tester) async {
    final (s, _) = await pumpGame(tester);
    final st = debugStateOf(s.controller.simulation!);
    st.playerSpecies.owned.addAll(const [GeneId('ember_skin')]);
    st.player.revealed.addAll(const [GeneId('ember_skin'), GeneId('heat_vents')]);
    st.player.ep = 1000;
    s.controller.submit(const BuyGene(GeneId('frost_lattice'))); // developing
    await tester.pump();
    await openGenes(tester);
    expect(find.text('Genes'), findsWidgets);
    expect(find.text('Developed'), findsOneWidget); // Ember Skin
    expect(find.text('0.3 epochs'), findsOneWidget); // Frost Lattice, 20 ticks at Water's speed
    expect(find.textContaining('EP'), findsWidgets); // costs
    expect(find.text('Not found yet'), findsWidgets); // children of revealed genes
    expect(find.text('Developing: 1 of 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Develop works while paused and starts the ring at once', (tester) async {
    final (s, _) = await pumpGame(tester);
    expect(s.controller.clock.value.paused, isTrue);
    await openGenes(tester);
    await tester.tap(find.text('Frost Lattice'));
    await tester.pumpAndSettle();
    expect(find.text('Develop for 25 EP'), findsOneWidget);
    expect(find.text('Develops in 0.3 epochs'), findsOneWidget);
    await tester.ensureVisible(find.text('Develop for 25 EP'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Develop for 25 EP'));
    await tester.pumpAndSettle();
    final v = s.controller.snapshot.value!.genes.firstWhere((g) => g.id == const GeneId('frost_lattice'));
    expect(v.display, GeneDisplay.developing);
    expect(find.text('0.3 epochs'), findsOneWidget);
  });

  testWidgets('disabled Develop says the snapshot\'s reason; Drop asks first; a pinned gene has no Drop', (tester) async {
    final (s, _) = await pumpGame(tester);
    final st = debugStateOf(s.controller.simulation!);
    st.player.ep = 3;
    st.playerSpecies.owned.addAll(const [GeneId('ember_skin'), GeneId('frost_lattice'), GeneId('tempered_hide'), GeneId('slow_burn')]);
    st.player.revealed.addAll(const [GeneId('heat_vents'), GeneId('ice_mantle'), GeneId('tempered_hide'), GeneId('thrift_cells')]);
    s.controller.submit(const DropGene(Traits.communication)); // republish
    await tester.pump();
    await openGenes(tester);

    // Not enough EP.
    await tester.tap(find.text('Heat Vents'));
    await tester.pumpAndSettle();
    final cost = s.controller.snapshot.value!.genes.firstWhere((g) => g.id == const GeneId('heat_vents')).cost!;
    await tester.ensureVisible(find.text('Needs ${(cost - 3).ceil()} more EP'));
    expect(find.text('Needs ${(cost - 3).ceil()} more EP'), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();

    // Pinned by the combination gene: no Drop, and the reason.
    await tester.tap(find.text('Ember Skin'));
    await tester.pumpAndSettle();
    expect(find.text('Drop gene'), findsNothing);
    await tester.ensureVisible(find.text('Tempered Hide needs it, so it can\'t be dropped.'));
    expect(find.text('Tempered Hide needs it, so it can\'t be dropped.'), findsOneWidget);
    await tester.tap(find.byTooltip('Close').last);
    await tester.pumpAndSettle();

    // Slow Burn can drop: it asks first.
    await tester.tap(find.text('Slow Burn'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Drop gene'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Drop gene'));
    await tester.pumpAndSettle();
    expect(find.text('Drop Slow Burn?'), findsOneWidget);
    await tester.tap(find.text('Drop gene').last);
    await tester.pumpAndSettle();
    final slow = s.controller.snapshot.value!.genes.firstWhere((g) => g.id == const GeneId('slow_burn'));
    expect(slow.display, GeneDisplay.dropping);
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
