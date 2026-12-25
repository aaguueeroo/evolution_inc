import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/app/tutorial.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/coach_mark.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/ui/play/region_panel.dart';
import 'package:evolution_inc/ui/play/world_panel.dart';
import 'package:evolution_inc/ui/screens/how_to_play_screen.dart';
import 'package:evolution_inc/ui/screens/summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

const firstRun = AppSettings(reduceMotion: ReduceMotionSetting.on);

const speciesBeat = 'This is your species. It grows and spreads on its own. The goal: a civilization before the era ends.';
const mapBeat = 'Zoom in with two fingers or this button, then drag the map. Tap a region to see what happens there.';
const genesBeat = 'You have EP for a gene. Choose it in Genes: it helps in some places and costs food in all.';
const migrationBeat = 'Hunger and stress push life into new regions. Each one leaves a bonus on the map: tap it.';
const migrationDone = 'Hunger and stress push life into new regions.';
const complexLifeBeat = 'Complex life. The way to a civilization is a society: see what it needs here or in World.';
const societyBeat = 'Fill the knowledge bar and you have a civilization. It only grows while cohesion holds.';

/// Up to the first step of the next epoch.
void toNextEpoch(AppServices s) {
  final now = s.controller.snapshot.value!;
  s.controller.advance((now.epoch + 1) * now.ticksPerEpoch - now.tick + 1);
}

void buyFirstGene(GameController c) =>
    c.submit(BuyGene(c.snapshot.value!.genes.firstWhere((g) => g.affordable).id));

void acceptFreeMutation(GameController c) {
  final gene = c.snapshot.value!.genes.firstWhere((g) => g.affordable).id;
  debugStateOf(c.simulation!).player.offer = PendingOffer(gene, const DrawbackId('heavy_gene'), 50);
  c.submit(const AnswerOffer(accept: true));
}

void setStage(GameController c, Stage stage) {
  debugStateOf(c.simulation!).stage = stage;
  c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
}

void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('a first run: your species, then Genes, paused; Next opens Genes, the game runs at 1× after it, and a first gene is ready within E1',
      (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    expect(find.text(speciesBeat), findsOneWidget);
    expect(s.map.highlight.value.kind, MapHighlightKind.regions);
    expect(s.controller.clock.value.paused, isTrue);

    // Then how the map works, from the left of its button.
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text(mapBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    final view = tester.getRect(find.byType(MapViewButton)), at = tester.getRect(find.byType(CoachMarkPointer));
    expect(at.right, lessThanOrEqualTo(view.left));
    expect(at.center.dy, closeTo(view.center.dy, 1));
    expect(tester.getRect(find.byType(CoachMark)).overlaps(s.map.standsOn!(const RegionId('brimming_basin'))!.life), isFalse);

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    expect(s.map.highlight.value, MapHighlight.none);
    expect(s.controller.clock.value.paused, isTrue);

    // Its pointer is right above the Genes button.
    final pointer = tester.getRect(find.byType(CoachMarkPointer)), genes = tester.getRect(find.byType(GenesButton));
    expect(pointer.center.dx, closeTo(genes.center.dx, 1));
    expect(pointer.bottom, lessThanOrEqualTo(genes.top));

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(find.text('Genes'), findsWidgets, reason: 'the Genes screen is open');
    expect(s.controller.clock.value.paused, isTrue, reason: 'time stops in Genes (LX-01)');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    expect(s.settings.value.tutorialSeen, {1, 7, 8});

    // E1: New era to a first developed gene in under 60 s; the origin pick
    // and placement take about 25 s, so a first gene must be ready in 35.
    final snap = s.controller.snapshot.value!;
    final first = snap.genes.where((g) => g.affordable).toList();
    expect(first, isNotEmpty, reason: 'EP for a gene');
    final fastest = first.map((g) => g.devTicks!).reduce((a, b) => a < b ? a : b);
    expect(fastest * testContent.balance.tickSeconds, lessThan(35));
    s.controller.pause();
  });

  testWidgets('closed between the first two beats, the next run starts at the second', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1}));
    await settle(tester);
    expect(find.text(mapBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back')); // Genes, which it opens
    await settle(tester);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    s.controller.pause();
  });

  Future<void> drag(WidgetTester tester) => tester.dragFrom(const Offset(500, 80), const Offset(-60, 0));

  testWidgets('a drag that moves nothing, with the whole map in view, leaves its beat', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1}));
    await settle(tester);
    await drag(tester);
    await settle(tester);
    expect(find.text(mapBeat), findsOneWidget);
    s.controller.pause();
  });

  for (final (how, does) in <(String, Future<void> Function(WidgetTester, AppServices))>[
    (
      'dragging the map',
      (t, s) async {
        s.map.moveCamera(const ZoomIn());
        await settle(t);
        await drag(t);
      }
    ),
    ('the map view button', (t, _) => t.tap(find.byType(MapViewButton))),
    ('opening a region', (_, s) async => s.map.tap(const RegionId('glare_flats'))),
  ]) {
    testWidgets('$how ends the beat that explains it, and before it shows it never comes', (tester) async {
      for (final (seen, before) in [({1}, mapBeat), (const <int>{}, speciesBeat)]) {
        final (s, _) = await pumpGame(tester, settings: AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: seen));
        await settle(tester);
        expect(find.text(before), findsOneWidget);
        await does(tester, s);
        await settle(tester);
        expect(s.settings.value.tutorialSeen, {...seen, 7});
        if (before == speciesBeat) {
          s.map.tapSea();
          await settle(tester);
          expect(find.text(speciesBeat), findsOneWidget);
          await tester.tap(find.text('Next'));
          await settle(tester);
        }
        expect(find.text(genesBeat), findsOneWidget);
        expect(s.controller.clock.value.paused, isTrue);
        await tester.pumpWidget(const SizedBox());
      }
    });
  }

  testWidgets('Genes opened before its beat: it never comes, bought or not, and the others go on, also on Continue', (tester) async {
    for (final buys in [false, true]) {
      final (s, _) = await pumpGame(tester, settings: firstRun);
      await settle(tester);
      await tester.tap(find.text('Genes'));
      await settle(tester);
      if (buys) buyFirstGene(s.controller);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      expect(find.text(speciesBeat), findsOneWidget);
      expect(s.controller.clock.value.paused, isTrue);
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.text(mapBeat), findsOneWidget);

      // Closed there and continued, the map's beat is still to come.
      final kept = AppSettings.fromJson(s.settings.value.toJson());
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.byType(CoachMark), findsNothing);
      expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
      s.controller.pause();
      await tester.pumpWidget(const SizedBox());
      final (again, _) = await pumpGame(tester, settings: kept);
      await settle(tester);
      expect(find.text(mapBeat), findsOneWidget);
      again.controller.pause();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the Genes beat waits for the EP of a gene, and is over with one bought, not with a free mutation', (tester) async {
    const toGenes = AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 7});
    final (s, _) = await pumpGame(tester, settings: toGenes, beforeOpening: (c) => setEp(c, 0));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.settings.value.tutorialSeen, {1, 7});
    await tester.tap(find.text('1×'));
    setEp(s.controller, 100);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing, reason: 'it waits for the end of the epoch');
    toNextEpoch(s);
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.pumpWidget(const SizedBox());

    final (bought, _) = await pumpGame(tester, settings: toGenes, beforeOpening: buyFirstGene);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(bought.settings.value.tutorialSeen, {1, 7, 8});
    await tester.pumpWidget(const SizedBox());

    final (free, _) = await pumpGame(tester, settings: toGenes, beforeOpening: (c) {
      acceptFreeMutation(c);
      setEp(c, 50); // it makes the next gene dearer
    });
    await settle(tester);
    expect(free.controller.snapshot.value!.species.first.developing, isNotEmpty);
    expect(find.text(genesBeat), findsOneWidget);
  });

  testWidgets('the Genes beat never leads to a screen where nothing helps yet: it waits for a good pick', (tester) async {
    // Water where it lives well with what it has: no gene helps until it grows.
    final (s, _) = await pumpGame(tester, settings: firstRun.copyWith(tutorialSeen: {1, 7}), home: const RegionId('glare_flats'));
    await settle(tester);
    expect(s.controller.snapshot.value!.genes.any((g) => g.affordable), isTrue);
    expect(find.text(genesBeat), findsNothing);
    toNextEpoch(s);
    await settle(tester);
    expect(find.text(genesBeat), findsNothing);
    toNextEpoch(s);
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Good picks now'), findsOneWidget);
  });

  testWidgets('Play or a speed in each opening beat runs time at once, without Genes; the next useful one comes with the next epoch', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    final beats = [(speciesBeat, '2×', 2, {1}), (mapBeat, '4×', 4, {1, 7}), (genesBeat, '1×', 1, {1, 7, 8})];
    for (final (text, press, speed, seen) in beats) {
      expect(find.text(text), findsOneWidget);
      expect(s.controller.clock.value.paused, isTrue);
      await tester.tap(find.text(press));
      await settle(tester);
      expect(s.controller.clock.value, ClockState(paused: false, speed: speed), reason: text);
      expect(find.byType(CoachMark), findsNothing, reason: text);
      expect(find.byType(GameStrip), findsOneWidget, reason: 'Genes stays closed');
      expect(s.settings.value.tutorialSeen, seen);
      s.controller.advance(1); // the first tick of an era begins an epoch too
      await settle(tester);
      expect(find.byType(CoachMark), findsNothing, reason: text);
      toNextEpoch(s);
      await settle(tester);
    }
    expect(find.byType(CoachMark), findsNothing);
    expect(s.controller.clock.value.paused, isFalse);
    s.controller.pause();
  });

  testWidgets('a beat left for later comes only if still useful, and never over a card, a stage moment or a panel', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun.copyWith(pauseForDecisions: false));
    await settle(tester);
    await tester.tap(find.text('1×'));
    await settle(tester);

    // A stage reached as the epoch begins: Play during its moment doesn't end
    // a beat that never showed.
    final placed = s.controller.snapshot.value!;
    s.controller.advance(placed.ticksPerEpoch - placed.tick);
    s.controller.debugPublish([const EpochStarted(1), const StageReached(Stage.complexLife)]);
    await settle(tester);
    expect(s.controller.clock.value.paused, isFalse);
    await tester.tap(find.text('2×'));
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text(mapBeat), findsNothing);
    expect(s.settings.value.tutorialSeen, {1});
    await tester.tap(find.text('Next')); // the stage's beat
    await settle(tester);

    s.controller.debugPublish([RivalWarned(s.content.rivals.first.id, 9)]);
    await settle(tester);
    toNextEpoch(s);
    await settle(tester);
    expect(find.text('Got it'), findsOneWidget);
    expect(find.byType(CoachMark), findsNothing);
    s.controller.debugPublish([const StageReached(Stage.society)]);
    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.controller.clock.value.paused, isFalse, reason: 'nothing on screen would say why');
    await tester.tap(find.text('World'));
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text(mapBeat), findsNothing);
    expect(s.controller.clock.value.paused, isFalse);
    await tester.tap(find.text('Next')); // the stage's beat, beside the panel
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.text(mapBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);

    // Genes, left for later in its turn, is opened meanwhile.
    await tester.tap(find.text('1×'));
    await settle(tester);
    await tester.tap(find.text('Genes'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    toNextEpoch(s);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.controller.clock.value.paused, isFalse);
    s.controller.pause();
  });

  testWidgets('opening beats that come to a paused game leave it paused, unless Resume is tapped; to a running one, running', (tester) async {
    for (final (pauses, resumes) in [(true, false), (true, true), (false, false)]) {
      final (s, _) = await pumpGame(tester, settings: firstRun);
      await settle(tester);
      await tester.tap(find.text('1×'));
      await tester.tap(find.text('World'));
      toNextEpoch(s);
      await settle(tester);
      expect(s.controller.clock.value.paused, isFalse);
      if (pauses) await tester.tap(find.bySemanticsLabel('Pause'));
      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      expect(find.text(mapBeat), findsOneWidget);
      expect(s.controller.clock.value.paused, isTrue);
      if (resumes) {
        await tester.tap(find.byTooltip('Menu'));
        await settle(tester);
        await tester.tap(find.text('Resume'));
        await settle(tester);
      }
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(find.text(genesBeat), findsOneWidget);
      await tester.tap(find.text('Next'));
      await settle(tester);
      await tester.tap(find.byTooltip('Back')); // Genes, which it opens
      await settle(tester);
      expect(find.byType(CoachMark), findsNothing);
      expect(s.controller.clock.value.paused, pauses && !resumes, reason: 'paused: $pauses, resumed: $resumes');
      s.controller.pause();
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a stage moment tapped opens World, with no beat of the map holding the game under it', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.tap(find.text('1×'));
    await tester.tap(find.text('World'));
    toNextEpoch(s);
    s.controller.debugPublish([const StageReached(Stage.complexLife)]);
    await settle(tester);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    await tester.tap(find.byType(StageMoment));
    await settle(tester);
    expect(find.byType(WorldPanel), findsOneWidget);
    expect(find.text(complexLifeBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isFalse);
    s.controller.pause();
  });

  testWidgets('the migration beat says nothing of a bonus already collected', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    settleIn(s, const RegionId('glare_flats'));
    await settle(tester);
    expect(find.text(migrationBeat), findsOneWidget);
    s.controller.submit(CollectPickup(s.controller.snapshot.value!.pickups.single.id));
    await settle(tester);
    expect(find.text(migrationBeat), findsNothing);
    expect(find.text(migrationDone), findsOneWidget);
  });

  testWidgets('a player past the opening of the tutorial that had no map beat doesn\'t get it', (tester) async {
    for (final seen in [{1, 2}, {1, 2, 3, 4, 5, 6}]) {
      await tester.pumpWidget(const SizedBox());
      final (s, _) = await pumpGame(tester, settings: AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: seen));
      await settle(tester);
      expect(find.byType(CoachMark), findsNothing);
      s.controller.pause();
    }
  });

  testWidgets('tapping Genes during its beat is that beat\'s Next', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Genes'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.settings.value.tutorialSeen, {1, 7, 8});
    s.controller.pause();
  });

  testWidgets('Skip ends every remaining beat and the game runs', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.tap(find.text('Skip tutorial'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.settings.value.tutorialSeen, TutorialBeat.all);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    s.controller.pause();
    settleIn(s, const RegionId('glare_flats'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
  });

  testWidgets('beats 3, 4 and 6 follow the first migration, Complex life and Society, pointing where they belong',
      (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);

    // The placed population settling at home is not a migration.
    s.controller.debugPublish([const RegionSettled(RegionId('brimming_basin'), SpeciesId.player, firstTimeForPlayer: true)]);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);

    settleIn(s, const RegionId('glare_flats'));
    await settle(tester);
    expect(find.text(migrationBeat), findsOneWidget);
    expect(s.map.highlight.value, const MapHighlight(MapHighlightKind.regions, {RegionId('glare_flats')}, false));
    expect(s.controller.clock.value.paused, isTrue, reason: 'beat 3 does not change the clock');
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(s.map.highlight.value, MapHighlight.none);

    s.controller.debugPublish([const StageReached(Stage.complexLife)]);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing, reason: 'after the stage moment');
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text(complexLifeBeat), findsOneWidget);
    // It points up at the stage chip.
    final mark = tester.getRect(find.byType(CoachMark));
    expect(mark.top, greaterThan(tester.getRect(find.byType(StageChip)).bottom - 1));
    await tester.tap(find.text('Next'));
    await settle(tester);

    s.controller.debugPublish([const StageReached(Stage.society)]);
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text(societyBeat), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(s.settings.value.tutorialSeen, {1, 2, 3, 4, 5, 6});
  });

  testWidgets('a stage\'s beat left on screen is over once the next stage is reached', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    for (final (stage, beat) in [(Stage.complexLife, complexLifeBeat), (Stage.society, societyBeat)]) {
      setStage(s.controller, stage);
      s.controller.debugPublish([StageReached(stage)]);
      await tester.pump(AppMotion.stageMoment);
      await settle(tester);
      expect(find.text(beat), findsOneWidget);
    }
    expect(s.settings.value.tutorialSeen, {1, 2, 4, 5});
  });

  testWidgets('a region\'s beat points at its population from beside or above it, wherever it is', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    final lands = s.map.layout.value!.$2.entries.where((e) => e.key != const RegionId('brimming_basin')).toList();
    for (final land in lands) {
      await s.settings.update((v) => v.copyWith(tutorialSeen: {1, 2, 5}));
      settleIn(s, land.key);
      await settle(tester);
      final mark = tester.getRect(find.byType(CoachMark)), pointer = tester.getRect(find.byType(CoachMarkPointer));
      final life = s.map.standsOn!(land.key)!.life.center;
      expect(mark.contains(life), isFalse, reason: land.key.value);
      final above = tester.widget<CoachMarkPointer>(find.byType(CoachMarkPointer)).direction == AxisDirection.down;
      expect(above ? pointer.center.dx : pointer.center.dy, closeTo(above ? life.dx : life.dy, 1), reason: land.key.value);
      expect(mark.overlaps(s.map.standsOn!(land.key)!.name), isFalse, reason: land.key.value);
      // On a phone this small nothing fits beside Folded Ridges but over the
      // land next to it, where the species comes from.
      if (land.key != const RegionId('folded_ridges')) {
        expect(mark.overlaps(s.map.standsOn!(const RegionId('brimming_basin'))!.life), isFalse, reason: land.key.value);
      }
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(s.settings.value.tutorialSeen, contains(3));
    }
  });

  testWidgets('zoomed in, a region\'s beat brings its land into view, and then gives the view back', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    s.map.moveCamera(const ZoomIn()); // on Brimming Basin
    await settle(tester);
    const screen = Rect.fromLTWH(0, 48, 667, 327);
    Rect land() => s.map.layout.value!.$2[const RegionId('glare_flats')]!;
    final before = land();
    expect(screen.contains(before.center), isFalse, reason: 'off the screen');

    settleIn(s, const RegionId('glare_flats'));
    await settle(tester);
    expect(screen.contains(land().topLeft) && screen.contains(land().bottomRight), isTrue);
    expect(find.byType(CoachMarkPointer), findsOneWidget);
    // And off the bonus it tells to tap, and the species at home.
    final mark = tester.getRect(find.byType(CoachMark));
    expect(mark.overlaps(s.map.standsOn!(const RegionId('glare_flats'))!.bonus), isFalse);
    expect(mark.overlaps(s.map.standsOn!(const RegionId('brimming_basin'))!.life), isFalse);

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(land(), before);
  });

  testWidgets('a tip about the map waits while a panel is open, without its light; cards and the stage moment have only their own', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    const flats = RegionId('glare_flats');
    final lit = s.map.highlight;
    s.map.tap(const RegionId('folded_ridges'));
    await settle(tester);
    settleIn(s, flats);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(lit.value, MapHighlight.none);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.byType(CoachMark), findsOneWidget);
    expect(lit.value.regions, {flats});
    await tester.tap(find.text('World'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(lit.value, MapHighlight.none);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);

    s.controller.debugPublish([RivalWarned(s.content.rivals.first.id, 1)]);
    await settle(tester);
    expect(find.text('Got it'), findsOneWidget);
    expect(lit.value, MapHighlight.none, reason: 'a rival has no land yet');
    await tester.tap(find.text('Got it'));
    await settle(tester);
    expect(lit.value.regions, {flats});
    s.controller.debugPublish([const StageReached(Stage.complexLife)]);
    await settle(tester);
    expect(lit.value, MapHighlight.none);
  });

  testWidgets('a land lost while its tip waited is not spoken of; the next one settled is', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    const flats = RegionId('glare_flats'), ridges = RegionId('folded_ridges');
    await tester.tap(find.text('World'));
    await settle(tester);
    settleIn(s, flats);
    await settle(tester);
    debugStateOf(s.controller.simulation!).playerSpecies.populations.removeWhere((p) => p.region.id == flats);
    s.controller.submit(const DropGene(Traits.communication)); // republishes the snapshot
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.map.highlight.value, MapHighlight.none);
    expect(s.settings.value.tutorialSeen, isNot(contains(TutorialBeat.migration.id)));
    settleIn(s, ridges);
    await settle(tester);
    expect(find.byType(CoachMark), findsOneWidget);
    expect(s.map.highlight.value.regions, {ridges});
  });

  testWidgets('the end of the era puts out the tip and its light, also under a card', (tester) async {
    for (final card in [false, true]) {
      final (s, _) = await pumpGame(
        tester,
        settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}, pauseForDecisions: false),
      );
      await settle(tester);
      settleIn(s, const RegionId('glare_flats'));
      await settle(tester);
      expect(find.byType(CoachMark), findsOneWidget);
      if (card) {
        s.controller.debugPublish([RivalWarned(s.content.rivals.first.id, 2)]);
        await settle(tester);
        expect(find.text('Got it'), findsOneWidget);
      }
      debugStateOf(s.controller.simulation!).playerSpecies.populations.clear();
      s.controller.advance(1);
      await settle(tester);
      expect(s.controller.snapshot.value!.status, RunStatus.ended);
      expect(find.byType(CoachMark), findsNothing);
      expect(s.map.highlight.value, MapHighlight.none);
      await tester.pump(AppMotion.runEndPause);
      await settle(tester);
      expect(find.byType(SummaryScreen), findsOneWidget);
      expect(s.map.highlight.value, MapHighlight.none);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('under a panel, Resume brings back the beat that holds the game, and Play ends it; both close the panel, only if it hid the beat', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    s.map.tap(const RegionId('glare_flats'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    s.controller.pause();
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.tap(find.text('Resume'));
    await settle(tester);
    expect(find.byType(RegionPanel), findsNothing);
    expect(find.byType(CoachMark), findsOneWidget);
    s.map.tap(const RegionId('glare_flats'));
    await settle(tester);
    await tester.tap(find.text('2×'));
    await settle(tester);
    expect(find.byType(RegionPanel), findsNothing);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 2));
    s.controller.pause();
    await tester.pumpWidget(const SizedBox());

    // The Genes beat stands beside the panel: nothing to bring back.
    await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 7}));
    await settle(tester);
    await tester.tap(find.text('World'));
    await settle(tester);
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.tap(find.text('Resume'));
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    expect(find.byType(WorldPanel), findsOneWidget);
  });

  testWidgets('the menu\'s Resume comes back to the paused beat', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('Resume'));
    await settle(tester);
    expect(find.byType(CoachMark), findsOneWidget);
    expect(s.settings.value.tutorialSeen, isEmpty);
    expect(s.controller.clock.value.paused, isTrue);
  });

  testWidgets('a stage\'s beat is over once the player looks where it says', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    setStage(s.controller, Stage.complexLife);
    s.controller.debugPublish(const [StageReached(Stage.complexLife)]);
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text(complexLifeBeat), findsOneWidget);
    await tester.tap(find.text('World'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.settings.value.tutorialSeen, contains(4));
    // The beat to come is not.
    expect(s.settings.value.tutorialSeen, isNot(contains(6)));
  });

  testWidgets('a stage\'s beat the app closed on comes back on Continue, once', (tester) async {
    for (final (seen, shows) in [({1, 2}, findsOneWidget), ({1, 2, 4}, findsNothing)]) {
      final (s, _) = await pumpGame(tester,
          settings: AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: seen), beforeOpening: (c) => setStage(c, Stage.complexLife));
      await settle(tester);
      expect(find.byType(CoachMark), shows);
      expect(find.text(complexLifeBeat), shows);
      expect(s.controller.clock.value.paused, isTrue, reason: 'Continue waits for the player');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the tip about heat and cold genes rides on the first climate warning, once, not on a route\'s or the hail\'s', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2}));
    await settle(tester);
    const tip = "A gene against the cold, developed now, is ready in time. When it's over, you can drop it in Genes.";
    // Neither gene gets you ready for a land bridge or for burning hail.
    for (final other in [
      EventWarned(1, const EventId('land_bridge'), EventTargetRef.route(s.content.routes.first.id), 2),
      const EventWarned(3, EventId('burning_hail'), EventTargetRef.allRegions(), 2),
    ]) {
      s.controller.debugPublish([other]);
      await settle(tester);
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text(tip), findsNothing);
      expect(s.settings.value.tutorialSeen, isNot(contains(5)));
      await tester.tap(find.text('Got it'));
      await settle(tester);
    }

    scheduleEvent(s, 'long_winter', const EventTargetRef.world());
    s.controller.advance(1);
    await settle(tester);
    expect(find.text(tip), findsOneWidget);
    expect(s.settings.value.tutorialSeen, contains(5));
    await tester.tap(find.text('Got it'));
    await settle(tester);
    s.controller.debugPublish([const EventWarned(2, EventId('long_winter'), EventTargetRef.world(), 1)]);
    await settle(tester);
    expect(find.text('Got it'), findsOneWidget);
    expect(find.text(tip), findsNothing);
    await tester.tap(find.text('Got it'));
    await settle(tester);
  });

  testWidgets('the tutorial asked for again leaves the era being played to its own beats', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1}));
    await settle(tester);
    await s.settings.update((v) => v.copyWith(tutorialAgain: true));
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    // Closed there and continued, it goes on where it was.
    final kept = AppSettings.fromJson(s.settings.value.toJson());
    await tester.pumpWidget(const SizedBox());
    final (again, _) = await pumpGame(tester, settings: kept);
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    expect(again.settings.value.tutorialAgain, isTrue, reason: 'it waits for the next era');
  });

  testWidgets('Settings from the menu: back leads to the menu, and the menu to the game as it was', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.controller.play(2);
    await settle(tester);
    await tester.tap(find.byTooltip('Menu'));
    await settle(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Resume'), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Resume'), findsNothing);
    expect((s.controller.clock.value.paused, s.controller.clock.value.speed), (false, 2));
    s.controller.pause();
  });

  testWidgets('How to play from the menu: the goal first, and back to the menu of the paused game', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.controller.pause();
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('How to play'));
    await settle(tester);
    expect(find.byType(HowToPlayScreen), findsOneWidget);
    final goal = tester.getTopLeft(find.text('The goal')), last = tester.getTopLeft(find.text('Civilization'));
    expect(goal.dy, lessThan(last.dy));
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(find.byType(HowToPlayScreen), findsNothing);
    expect(find.text('Resume'), findsOneWidget, reason: 'the menu it was opened from');
    expect(s.controller.clock.value.paused, isTrue);
  });
}
