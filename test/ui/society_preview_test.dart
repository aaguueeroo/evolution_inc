import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/gene_tree.dart';
import 'package:evolution_inc/ui/play/stage_tab.dart';
import 'package:evolution_inc/ui/widgets/pointing_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

/// What the screens say a gene does for the society (CR-09).
void main() {
  const thinkers = ['spark_nodes', 'echo_loops', 'thought_web', 'kin_bonds', 'signal_glow'];

  Future<AppServices> society(
    WidgetTester tester, {
    List<String> owned = thinkers,
    Stage stage = Stage.society,
    String language = 'en',
    double textScale = 1,
    double knowledge = 200,
    double cohesion = 0.6,
    int tick = 0,
    String? offer,
  }) async {
    final (s, _) = await pumpGame(tester, settings: played, language: language, textScale: textScale);
    final st = debugStateOf(s.controller.simulation!)..player.ep = 500;
    st.playerSpecies.owned.addAll(owned.map(GeneId.new));
    st.player.revealed.addAll(s.content.genes.map((g) => g.id));
    st
      ..tick = tick
      ..stage = stage;
    if (stage == Stage.society) st.society = SocietyState(status: SocietyStatus.active, cohesion: cohesion, knowledge: knowledge);
    s.controller.advance(1);
    if (offer != null) {
      st.player.offer = PendingOffer(GeneId(offer), s.content.balance.offerDrawbacks.first.id, st.tick + 30);
      s.controller
        ..submit(const DropGene(Traits.mobility)) // rejected: it republishes
        ..debugPublish([OfferMade(GeneId(offer), s.content.balance.offerDrawbacks.first.id, st.tick + 30)]);
    }
    await settleFrames(tester);
    return s;
  }

  Future<void> openGene(WidgetTester tester, String tree, String gene) async {
    await tester.tap(find.text(tree));
    await tester.pumpAndSettle();
    final node = find.widgetWithText(GeneNode, gene);
    await tester.ensureVisible(node);
    await tester.pumpAndSettle();
    await tester.tap(node);
    await tester.pumpAndSettle();
  }

  for (final (language, scale, mind, drop, faster, raises, lowers) in [
    ('en', 1.0, 'Mind', 'Drop gene', 'Knowledge 60% faster', 'Raises cohesion', 'Lowers cohesion'),
    ('es', 1.3, 'Mente', 'Descartar gen', 'Conocimiento un 60\u00a0% más rápido', 'Sube la cohesión', 'Baja la cohesión'),
  ]) {
    testWidgets('the gene pane and the drop question say it, $language at ${(scale * 100).round()}%', (tester) async {
      final handle = tester.ensureSemantics();
      final s = await society(tester, language: language, textScale: scale, owned: [...thinkers, 'rooted_kin']);
      String name(String id) => s.content.geneById[GeneId(id)]!.name.inLanguage(language);
      await tester.tap(find.text('Genes'));
      await tester.pumpAndSettle();
      await openGene(tester, mind, name('far_mind'));
      final line = find.descendant(of: find.byType(GenePane), matching: find.text('▲ $faster'));
      await tester.ensureVisible(line);
      expect(find.bySemanticsLabel(faster), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Its action stays whole, in reach.
      expect(find.descendant(of: find.byType(GenePane), matching: find.bySubtype<ButtonStyleButton>()).hitTestable(), findsOneWidget);

      await openGene(tester, mind, name('rooted_kin'));
      expect(find.descendant(of: find.byType(GenePane), matching: find.textContaining(raises)), findsNothing, reason: 'it is owned');
      await tester.tap(find.text(drop));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(PointingCard), matching: find.text('▼ $lowers')), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('the offer card says it, $language at ${(scale * 100).round()}%', (tester) async {
      await society(tester, language: language, textScale: scale, offer: 'far_mind');
      final line = find.descendant(of: find.byType(PointingCard), matching: find.text('▲ $faster'));
      await tester.ensureVisible(line);
      expect(line, findsOneWidget);
      expect(find.descendant(of: find.byType(PointingCard), matching: find.bySubtype<ButtonStyleButton>()).hitTestable(), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });
  }

  // CR-13: what a gene does under the climate that is coming.
  for (final (language, today, during, spoken) in [
    ('en', 'Effect now on your population', 'During the Long Winter', 'During the Long Winter: helps 1, no change 0, hurts 0'),
    ('es', 'Efecto ahora en tu población', 'Durante el Largo Invierno', 'Durante el Largo Invierno: ayuda a 1, igual 0, daña a 0'),
  ]) {
    testWidgets('with the Long Winter warned, the pane shows both climates and a small offer card the one to come, $language', (tester) async {
      final handle = tester.ensureSemantics();
      final s = await society(tester, language: language, textScale: 1.3, stage: Stage.cells, owned: const []);
      final st = debugStateOf(s.controller.simulation!);
      st.events.removeWhere((e) => e.def.id.value == 'long_winter');
      st.events.add(EventInstance(
        id: 99,
        def: s.content.eventById[const EventId('long_winter')]!,
        target: const EventTargetRef.world(),
        startEpoch: 1,
        phase: EventPhase.warned,
      ));
      s.controller.submit(const DropGene(Traits.mobility));
      await tester.pump();
      await tester.tap(find.text('Genes'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(GeneNode, s.content.geneById[const GeneId('frost_lattice')]!.name.inLanguage(language)));
      await tester.pumpAndSettle();
      expect(find.text(today), findsOneWidget);
      expect(find.text(during), findsOneWidget);
      expect(find.bySemanticsLabel(spoken), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      final drawback = s.content.balance.offerDrawbacks.first.id;
      st.player.offer = PendingOffer(const GeneId('frost_lattice'), drawback, st.tick + 30);
      s.controller
        ..submit(const DropGene(Traits.mobility))
        ..debugPublish([OfferMade(const GeneId('frost_lattice'), drawback, st.tick + 30)]);
      await settleFrames(tester);
      expect(find.text(today), findsNothing);
      await tester.ensureVisible(find.text(during));
      await tester.tap(find.text(during));
      await tester.pumpAndSettle();
      expect(find.text(today), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  }

  testWidgets('in Complex life the tree marks the genes a society needs, to a screen reader too', (tester) async {
    final handle = tester.ensureSemantics();
    await society(tester, stage: Stage.complexLife, owned: thinkers.take(3).toList());
    await tester.tap(find.text('Genes'));
    await tester.pumpAndSettle();
    await openGene(tester, 'Mind', 'Kin Bonds');
    expect(find.descendant(of: find.byType(GenePane), matching: find.text('▲ A society needs it')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Kin Bonds, .*, brings the next stage closer, ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Signal Glow, .*, brings the next stage closer, ')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Far Mind, .*stage')), findsNothing);
    handle.dispose();
  });

  for (final (language, stageName, intelligence, society_, civilization, tip) in [
    ('en', 'Complex life', 'Intelligence 3', 'Society', 'A society that fills its knowledge', "Life spreads on its own when it's hungry or under stress. Mobility helps."),
    ('es', 'Vida compleja', 'Inteligencia 3', 'Sociedad', 'Una sociedad que llene su conocimiento', 'La vida se extiende sola cuando tiene hambre o estrés. La movilidad ayuda.'),
  ]) {
    testWidgets('from epoch 1 the Stage tab shows the whole road, and a trait leads to its genes, $language', (tester) async {
      final (s, _) = await pumpGame(tester, settings: played, language: language, textScale: 1.3);
      await tester.tap(find.byType(StageChip));
      await tester.pumpAndSettle();
      if (find.byType(StageTab).evaluate().isEmpty) fail('the Stage tab is not the one that opens');
      Finder on(String text) => find.descendant(of: find.byType(StageTab), matching: find.textContaining(text));
      // The next stage is what is seen first.
      expect(on(stageName).hitTestable(), findsOneWidget);
      expect(on(tip), findsOneWidget);
      await scrollTo(tester, on(civilization));
      expect(on(society_), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.tap(on(intelligence));
      await tester.pumpAndSettle();
      final gene = s.content.geneById[const GeneId('spark_nodes')]!.name.inLanguage(language);
      expect(find.descendant(of: find.byType(GenePane), matching: find.text(gene)), findsOneWidget);
    });
  }

  for (final (text, knowledge, cohesion, tick) in [
    ('Full in under an epoch at this pace.', 990.0, 0.6, 0),
    ('Full in about 5 epochs at this pace.', 850.0, 0.6, 0),
    ('Too slow for this era. Genes can speed it up.', 200.0, 0.6, 1300),
    ('Stopped: cohesion is too low', 200.0, 0.1, 0),
  ]) {
    testWidgets('the Stage tab says what is missing for Civilization: $text', (tester) async {
      await society(tester, knowledge: knowledge, cohesion: cohesion, tick: tick);
      await tester.tap(find.text('World'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Stage'));
      await tester.pumpAndSettle();
      final line = find.descendant(of: find.byType(StageTab), matching: find.text(text));
      await scrollTo(tester, line);
      expect(line, findsOneWidget);
    });
  }
}
