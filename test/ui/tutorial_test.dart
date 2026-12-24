import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/app/tutorial.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/coach_mark.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:evolution_inc/ui/play/region_panel.dart';
import 'package:evolution_inc/ui/screens/how_to_play_screen.dart';
import 'package:evolution_inc/ui/screens/summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

const firstRun = AppSettings(reduceMotion: ReduceMotionSetting.on);

const mapBeat = 'Drag the map, and zoom with two fingers or this button. Tap a region to see what happens there.';
const genesBeat = 'You have EP for one gene. Choose it in Genes: it helps in some places and costs food in all.';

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
    expect(find.text('This is your species. It grows and spreads on its own. The goal: a civilization before the era ends.'), findsOneWidget);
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
    expect(s.settings.value.tutorialSeen, {1, 2, 7});

    // E1: New era to a first developed gene in under 60 s; the origin pick
    // and placement take about 25 s, so a first gene must be ready in 35.
    final snap = s.controller.snapshot.value!;
    final first = snap.genes.where((g) => g.affordable).toList();
    expect(first, isNotEmpty, reason: 'EP for one gene');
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

  for (final (how, move) in <(String, Future<void> Function(WidgetTester))>[
    ('dragging the map', (t) => t.dragFrom(const Offset(300, 120), const Offset(-80, 0))),
    ('the map view button', (t) => t.tap(find.byType(MapViewButton))),
  ]) {
    testWidgets('$how ends the beat that explains it; opening a region only hides it until its panel closes', (tester) async {
      final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1}));
      await settle(tester);
      s.map.tap(const RegionId('glare_flats'));
      await settle(tester);
      expect(find.byType(RegionPanel), findsOneWidget);
      expect(find.byType(CoachMark), findsNothing);
      s.map.tapSea();
      await settle(tester);
      expect(find.text(mapBeat), findsOneWidget);
      await move(tester);
      await settle(tester);
      expect(find.text(mapBeat), findsNothing);
      expect(find.text(genesBeat), findsOneWidget);
      expect(s.settings.value.tutorialSeen, {1, 7});
      expect(s.controller.clock.value.paused, isTrue);
    });
  }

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
    expect(s.settings.value.tutorialSeen, {1, 2, 7});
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
    expect(find.text('Hunger and stress push life into new regions. Each one leaves a bonus on the map: tap it.'), findsOneWidget);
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
    expect(find.text('Complex life. The way to a civilization is a society: see what it needs here or in World.'), findsOneWidget);
    // It points up at the stage chip.
    final mark = tester.getRect(find.byType(CoachMark));
    expect(mark.top, greaterThan(tester.getRect(find.byType(StageChip)).bottom - 1));
    await tester.tap(find.text('Next'));
    await settle(tester);

    s.controller.debugPublish([const StageReached(Stage.society)]);
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text('Fill the knowledge bar and you have a civilization. It only grows while cohesion holds.'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(s.settings.value.tutorialSeen, {1, 2, 3, 4, 5, 6});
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

  testWidgets('Resume and Play bring back from under a panel the beat that holds the game', (tester) async {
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
    expect(find.text(mapBeat), findsOneWidget, reason: 'Play was the Next of the one before');
    expect(s.controller.clock.value.paused, isTrue);
  });

  testWidgets('the menu\'s Resume comes back to the paused beat, and a speed or Play is its Next and stays', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('Resume'));
    await settle(tester);
    expect(find.byType(CoachMark), findsOneWidget);
    expect(s.settings.value.tutorialSeen, isEmpty);
    expect(s.controller.clock.value.paused, isTrue);

    await tester.tap(find.text('4×'));
    await settle(tester);
    expect(find.text(mapBeat), findsOneWidget);
    expect(s.controller.clock.value, const ClockState(paused: true, speed: 4));
    await tester.tap(find.bySemanticsLabel('Play'));
    await settle(tester);
    expect(find.text(genesBeat), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.tap(find.text('Skip tutorial'));
    await settle(tester);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 4));
    s.controller.pause();
  });

  testWidgets('a stage\'s beat the app closed on comes back on Continue, once', (tester) async {
    void complexLife(GameController c) {
      debugStateOf(c.simulation!).stage = Stage.complexLife;
      c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
    }

    for (final (seen, shows) in [({1, 2}, findsOneWidget), ({1, 2, 4}, findsNothing)]) {
      final (s, _) = await pumpGame(tester,
          settings: AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: seen), beforeOpening: complexLife);
      await settle(tester);
      expect(find.byType(CoachMark), shows);
      expect(find.textContaining('Complex life. The way'), shows);
      expect(s.controller.clock.value.paused, isTrue, reason: 'Continue waits for the player');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the tip about heat and cold genes rides on the first climate warning, once, not on a route\'s or the hail\'s', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2}));
    await settle(tester);
    const tip = "A heat or cold gene you develop now is ready before this starts. Drop it when it's over.";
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

    const warn = EventWarned(2, EventId('long_winter'), EventTargetRef.world(), 2);
    s.controller.debugPublish([warn]);
    await settle(tester);
    expect(find.text(tip), findsOneWidget);
    expect(s.settings.value.tutorialSeen, contains(5));
    await tester.tap(find.text('Got it'));
    await settle(tester);
    s.controller.debugPublish([warn]);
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
