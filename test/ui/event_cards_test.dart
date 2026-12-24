import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/ui/play/gene_bits.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/ui/widgets/pointing_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';
import 'game_harness.dart';
import 'test_app.dart';

void main() {
  void schedule(AppServices s, String event, EventTargetRef target) {
    final st = debugStateOf(s.controller.simulation!);
    st.events.add(EventInstance(
      id: st.nextEventInstance++,
      def: s.content.eventById[EventId(event)]!,
      target: target,
      startEpoch: 1,
      phase: EventPhase.scheduled,
    ));
  }

  testWidgets('a world-wide warning pauses with its card, and resumes at the same speed', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    schedule(s, 'long_winter', const EventTargetRef.world());
    c.play(2);
    c.advance(1); // tick 0 warns what starts at epoch 1
    await settleFrames(tester);
    expect(find.text('Next epoch'), findsOneWidget);
    expect(find.text('Long Winter'), findsWidgets);
    expect(c.clock.value.paused, isTrue);
    // It reaches every land, so it points at none (08 §6.8).
    expect(s.map.highlight.value, MapHighlight.none);
    await tester.tap(find.text('Got it'));
    await settleFrames(tester);
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    c.pause();
  });

  testWidgets('two cards arriving together show one after the other', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    schedule(s, 'long_winter', const EventTargetRef.world());
    schedule(s, 'great_flood', const EventTargetRef.route(RouteId('basin_flats')));
    c.advance(1);
    await settleFrames(tester);
    expect(find.text('Long Winter'), findsWidgets);
    expect(find.text('Great Flood'), findsNothing);
    await tester.tap(find.text('Got it'));
    await settleFrames(tester);
    expect(find.text('Great Flood'), findsWidgets);
    // A route's card points at its two lands, and gives the map back.
    expect(
      s.map.highlight.value,
      const MapHighlight(MapHighlightKind.regions, {RegionId('brimming_basin'), RegionId('glare_flats')}),
    );
    expect(s.map.camera.value!.$1, isA<FrameRegions>());
    await tester.tap(find.text('Got it'));
    await settleFrames(tester);
    expect(find.text('Next epoch'), findsNothing);
    expect(s.map.highlight.value, MapHighlight.none);
    expect(s.map.camera.value!.$1, isA<ReleaseFrame>());
  });

  final perEpoch = shippedContent().balance.ticksPerEpoch;

  ContentCatalog alwaysOffers() =>
      ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) => j['kFree'] = 1.0));

  testWidgets('an offer pauses with its card; Decline answers it and the game resumes', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played, content: alwaysOffers());
    final c = s.controller;
    c.play(1);
    c.advance(61); // the boundary of epoch 1 makes an offer
    await settleFrames(tester);
    expect(find.text('A free mutation'), findsOneWidget);
    expect(find.text('Comes with'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Expires in')), findsOneWidget);
    expect(c.clock.value.paused, isTrue);
    await tester.ensureVisible(find.text('Decline'));
    await tester.tap(find.text('Decline'));
    await settleFrames(tester);
    expect(c.snapshot.value!.offer, isNull);
    expect(c.clock.value.paused, isFalse);
    c.pause();
  });

  group('a card takes no touch meant for the one before it:', () {
    for (final reduce in [true, false]) {
      for (final byItself in [false, true]) {
        for (final offer in [true, false]) {
          for (final late in [40, 120, 200]) {
            testWidgets('${offer ? 'an offer' : 'a warning'} behind a warning that ${byItself ? 'closes by itself' : 'is tapped'}, '
                '$late ms later${reduce ? ', reduce motion' : ''}', (tester) async {
              final (s, _) = await pumpGame(
                tester,
                settings: AppSettings(
                  reduceMotion: reduce ? ReduceMotionSetting.on : ReduceMotionSetting.off,
                  tutorialSeen: const {1, 2, 3, 4, 5, 6},
                  pauseForDecisions: !byItself,
                ),
                content: offer ? alwaysOffers() : null,
              );
              final c = s.controller;
              // The offer is made at the start of the second epoch.
              final behind = find.text(offer ? 'A free mutation' : 'Burning Hail'), answer = find.text(offer ? 'Accept' : 'Got it');
              void second() => offer
                  ? c.advance(2)
                  : c.debugPublish([const EventWarned(91, EventId('burning_hail'), EventTargetRef.allRegions(), 9)]);
              if (offer) c.advance(perEpoch - 1);
              await settleFrames(tester);
              expect(find.byType(PointingCard), findsNothing);
              // Without the pauses, a warning's card closes when its epoch comes.
              c.debugPublish([EventWarned(90, const EventId('long_winter'), const EventTargetRef.world(), byItself ? 1 : 9)]);
              await settleFrames(tester);
              expect(find.text('Long Winter'), findsWidgets);
              if (byItself) {
                second();
                if (!offer) c.advance(perEpoch);
              } else {
                second();
                await tester.pump();
                expect(find.text('Long Winter'), findsWidgets);
                await tester.tap(find.text('Got it'));
              }
              await tester.pump();
              await tester.pump(Duration(milliseconds: late));
              expect(behind, findsWidgets);
              await touchAt(tester, tester.getCenter(answer.last));
              await settleFrames(tester);
              expect(behind, findsWidgets);
              if (offer) expect(c.snapshot.value!.offer, isNotNull);
              await touchAt(tester, tester.getCenter(answer));
              await settleFrames(tester);
              expect(find.byType(PointingCard), findsNothing);
              if (offer) expect(c.snapshot.value!.offer, isNull);
              c.pause();
            });
          }
        }
      }
    }

    for (final late in [60, 160, 280]) {
      testWidgets('nor does what is under the last one, $late ms later', (tester) async {
        final (s, _) = await pumpGame(tester, settings: played);
        s.controller.debugPublish([const EventWarned(90, EventId('long_winter'), EventTargetRef.world(), 9)]);
        await settleFrames(tester);
        final button = tester.getCenter(find.text('Got it'));
        await touchAt(tester, button);
        await tester.pump(Duration(milliseconds: late));
        await touchAt(tester, button);
        await settleFrames(tester);
        expect(find.byType(PointingCard), findsNothing);
        expect(s.map.selected.value, isNull);
        await touchAt(tester, button);
        await settleFrames(tester);
        expect(s.map.selected.value, isNotNull, reason: 'there is a land there');
      });
    }

    testWidgets('a screen reader\'s action isn\'t held', (tester) async {
      final handle = tester.ensureSemantics();
      final (s, _) = await pumpGame(tester, settings: played);
      s.controller.debugPublish([RivalWarned(s.content.rivals.first.id, 9)]);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 40));
      tester.semantics.tap(find.semantics.byLabel('Got it'));
      await settleFrames(tester);
      expect(find.byType(PointingCard), findsNothing);
      handle.dispose();
    });
  });

  testWidgets('with the setting off the offer shows without pausing, and closes with a banner when it expires', (tester) async {
    final (s, _) = await pumpGame(
      tester,
      content: alwaysOffers(),
      settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3, 4, 5, 6}, pauseForDecisions: false),
    );
    final c = s.controller;
    c.play(1);
    c.advance(61);
    await settleFrames(tester);
    expect(find.text('A free mutation'), findsOneWidget);
    expect(c.clock.value.paused, isFalse);
    c.pause();
    c.advance(s.content.balance.offerTtlTicks);
    await settleFrames(tester);
    expect(find.text('A free mutation'), findsNothing);
    // Banners queue behind earlier ones (4 s each).
    var seen = false;
    for (var i = 0; i < 5 && !seen; i++) {
      seen = find.text('The free mutation faded away.').evaluate().isNotEmpty;
      if (!seen) await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(seen, isTrue);
  });

  testWidgets('Civilization always pauses; End the era now ends it', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    final st = debugStateOf(c.simulation!);
    // A society that meets SOC-1, so knowledge holds at the threshold.
    st.playerSpecies.owned.addAll(const [
      GeneId('spark_nodes'),
      GeneId('echo_loops'),
      GeneId('thought_web'),
      GeneId('kin_bonds'),
      GeneId('signal_glow'),
    ]);
    st
      ..stage = Stage.society
      ..society = SocietyState(status: SocietyStatus.active, cohesion: 0.9, knowledge: s.content.balance.kCiv);
    c.advance(1);
    await settleFrames(tester);
    expect(find.text('Civilization'), findsWidgets);
    expect(find.text('Keep going'), findsOneWidget);
    await tester.tap(find.text('End the era now'));
    await settleFrames(tester);
    expect(c.snapshot.value!.status, RunStatus.ended);
  });

  group('with the pauses off, a warning lasts until what it warns of starts;', () {
    const noPauses = AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3, 4, 5, 6}, pauseForDecisions: false);

    Future<GameController> playing(WidgetTester tester, void Function(AppServices) prepare) async {
      final (s, _) = await pumpGame(tester, settings: noPauses);
      prepare(s);
      s.controller
        ..play(1)
        ..advance(1); // tick 0 warns what comes at epoch 1
      await settleFrames(tester);
      return s.controller;
    }

    testWidgets('its card closes by itself, and the news tell the rest', (tester) async {
      final c = await playing(tester, (s) => schedule(s, 'long_winter', const EventTargetRef.world()));
      c.advance(perEpoch - 2);
      await settleFrames(tester);
      expect(find.text('Next epoch'), findsOneWidget);
      c.advance(2);
      await settleFrames(tester);
      expect(find.byType(PointingCard), findsNothing);
      expect(find.byType(NewsLine), findsOneWidget);
      c.pause();
    });

    testWidgets('a rival\'s too', (tester) async {
      final c = await playing(tester, (_) {});
      c.debugPublish([RivalWarned(c.content.rivals.first.id, 1)]);
      await settleFrames(tester);
      expect(find.text('Next epoch'), findsOneWidget);
      c.advance(perEpoch);
      await settleFrames(tester);
      expect(find.byType(PointingCard), findsNothing);
      c.pause();
    });

    testWidgets('those that waited behind another are never shown, and what still stands is', (tester) async {
      final c = await playing(tester, (s) {
        schedule(s, 'long_winter', const EventTargetRef.world());
        schedule(s, 'great_flood', const EventTargetRef.route(RouteId('basin_flats')));
      });
      c.debugPublish([
        RivalWarned(c.content.rivals.first.id, 1),
        const EventWarned(90, EventId('burning_hail'), EventTargetRef.allRegions(), 2),
      ]);
      await settleFrames(tester);
      expect(find.text('Long Winter'), findsWidgets);
      c.advance(perEpoch);
      await settleFrames(tester);
      expect(find.byType(PointingCard), findsOneWidget);
      expect(find.text('Burning Hail'), findsWidgets);
      await tester.tap(find.text('Got it'));
      await settleFrames(tester);
      expect(find.byType(PointingCard), findsNothing);
      c.pause();
    });
  });

  testWidgets('the gene on offer bought from a warning: the offer goes, with nothing said', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    debugStateOf(c.simulation!).player
      ..ep = 1000
      ..offer = PendingOffer(const GeneId('frost_lattice'), const DrawbackId('heavy_gene'), 50);
    c
      ..submit(const DropGene(Traits.communication)) // republish
      ..debugPublish(const [
        EventWarned(90, EventId('long_winter'), EventTargetRef.world(), 1),
        OfferMade(GeneId('frost_lattice'), DrawbackId('heavy_gene'), 50),
      ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('See genes'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(GenePane), matching: find.byType(FilledButton)));
    await tester.pumpAndSettle();
    expect(c.snapshot.value!.genes.firstWhere((g) => g.id == const GeneId('frost_lattice')).display, GeneDisplay.developing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PointingCard), findsNothing);
    expect(find.byType(NewsLine), findsNothing);
  });

  for (final language in ['en', 'es']) {
    testWidgets('on the small phone every free mutation shows its drawback and how it fits without scrolling, $language', (tester) async {
      final (s, _) = await pumpGame(tester, settings: played, language: language);
      final content = s.content, c = s.controller;
      final st = debugStateOf(c.simulation!)..stage = Stage.society;
      for (final r in content.regions) {
        if (st.playerSpecies.populationIn(r.id) == null) st.playerSpecies.addPopulation(r, 20);
      }
      void offer(GeneDef gene, DrawbackDef drawback) {
        Iterable<GeneId> parents(GeneDef g) => {for (final p in g.requires) ...parents(content.geneById[p]!), ...g.requires};
        st.playerSpecies.owned
          ..clear()
          ..addAll(parents(gene));
        st.player.offer = PendingOffer(gene.id, drawback.id, st.tick + 50);
        c.submit(const DropGene(Traits.communication)); // rejected: only a new snapshot
      }

      offer(content.genes.first, content.balance.offerDrawbacks.first);
      c.debugPublish([OfferMade(content.genes.first.id, content.balance.offerDrawbacks.first.id, st.tick + 50)]);
      await tester.pumpAndSettle();
      for (final gene in content.genes) {
        for (final drawback in content.balance.offerDrawbacks) {
          offer(gene, drawback);
          if (!c.snapshot.value!.offer!.acceptable) continue; // past its trait's highest level: never offered
          await tester.pump();
          final seen = tester.getRect(find.descendant(of: find.byType(PointingCard), matching: find.byType(SingleChildScrollView)));
          final cost = tester.getRect(find.textContaining(drawback.description.inLanguage(language), findRichText: true));
          final fit = tester.getRect(find.byType(FitPreview));
          final what = '${gene.id.value} with ${drawback.id.value}';
          expect(cost.top, greaterThan(tester.getRect(find.text(gene.name.inLanguage(language))).bottom), reason: what);
          expect(fit.top, greaterThanOrEqualTo(cost.bottom), reason: what);
          expect(fit.bottom, lessThanOrEqualTo(seen.bottom), reason: what);
        }
      }
    });
  }

  testWidgets('on the small phone the tip on a climate warning is read whole', (tester) async {
    final climate = shippedContent().events.where((e) => e.warn && e.effects.any((f) => f is GlobalClimateEffect));
    expect(climate, isNotEmpty);
    for (final language in ['en', 'es']) {
      for (final event in climate) {
        final (s, _) = await pumpGame(tester, settings: played.copyWith(tutorialSeen: {1, 2, 3, 4, 6, 7}), language: language);
        s.controller.debugPublish([EventWarned(90, event.id, const EventTargetRef.world(), 1)]);
        await tester.pumpAndSettle();
        expect(find.text(lookupAppLocalizations(Locale(language)).tutorial5), findsOneWidget);
        final text = tester.state<ScrollableState>(find.descendant(of: find.byType(PointingCard), matching: find.byType(Scrollable)));
        expect(text.position.maxScrollExtent, 0, reason: '${event.id.value}, $language');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
