import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/coach_mark.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/how_to_play.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

const firstRun = AppSettings(reduceMotion: ReduceMotionSetting.on);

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
    expect(find.text('This is your species. It grows and spreads on its own.'), findsOneWidget);
    expect(s.map.highlight.value.kind, MapHighlightKind.regions);
    expect(s.controller.clock.value.paused, isTrue);

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.text('You have EP for one gene. Genes help in some places and cost food everywhere.'), findsOneWidget);
    expect(s.map.highlight.value, MapHighlight.none);
    expect(s.controller.clock.value.paused, isTrue);

    // Its pointer is right above the Genes button.
    final pointer = tester.getRect(find.descendant(of: find.byType(CoachMark), matching: find.byType(CustomPaint)).last);
    final genes = tester.getCenter(find.byType(GenesButton));
    final painter = tester.widget<CustomPaint>(find.descendant(of: find.byType(CoachMark), matching: find.byType(CustomPaint)).last);
    expect(painter.painter, isNotNull);
    expect(pointer.left + (painter.painter as dynamic).x - genes.dx, closeTo(0, 1));

    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(find.text('Genes'), findsWidgets, reason: 'the Genes screen is open');
    expect(s.controller.clock.value.paused, isTrue, reason: 'time stops in Genes (LX-01)');
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    expect(s.settings.value.tutorialSeen, {1, 2});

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
    expect(find.text('You have EP for one gene. Genes help in some places and cost food everywhere.'), findsOneWidget);
    expect(s.controller.clock.value.paused, isTrue);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.byTooltip('Back')); // Genes, which it opens
    await settle(tester);
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    s.controller.pause();
  });

  testWidgets('tapping Genes during its beat is that beat\'s Next', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.tap(find.text('Next'));
    await settle(tester);
    await tester.tap(find.text('Genes'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.settings.value.tutorialSeen, {1, 2});
    s.controller.pause();
  });

  testWidgets('Skip ends every remaining beat and the game runs', (tester) async {
    final (s, _) = await pumpGame(tester, settings: firstRun);
    await settle(tester);
    await tester.tap(find.text('Skip tutorial'));
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    expect(s.settings.value.tutorialSeen, {1, 2, 3, 4, 5, 6});
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    s.controller.pause();
    s.controller.debugPublish([const RegionSettled(RegionId('glare_flats'), SpeciesId.player, firstTimeForPlayer: true)]);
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

    s.controller.debugPublish([const RegionSettled(RegionId('glare_flats'), SpeciesId.player, firstTimeForPlayer: true)]);
    await settle(tester);
    expect(find.text('Hunger and stress push life into new regions. A new region gives EP.'), findsOneWidget);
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
    expect(find.text('Complex life: new genes are open. Tap here to see what a society needs.'), findsOneWidget);
    // It points up at the stage chip.
    final mark = tester.getRect(find.byType(CoachMark));
    expect(mark.top, greaterThan(tester.getRect(find.byType(StageChip)).bottom - 1));
    await tester.tap(find.text('Next'));
    await settle(tester);

    s.controller.debugPublish([const StageReached(Stage.society)]);
    await tester.pump(AppMotion.stageMoment);
    await settle(tester);
    expect(find.text('Spreading costs cohesion. Knowledge only grows while your society holds together.'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(s.settings.value.tutorialSeen, {1, 2, 3, 4, 5, 6});
  });

  testWidgets('a region\'s beat sits on the other half of the map, off the land it speaks of', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}));
    await settle(tester);
    // The westernmost and the easternmost land, wherever the map draws them.
    final lands = s.map.layout.value!.$2.entries.where((e) => e.key != const RegionId('brimming_basin')).toList()
      ..sort((a, b) => a.value.center.dx.compareTo(b.value.center.dx));
    for (final (land, left) in [(lands.first, false), (lands.last, true)]) {
      await s.settings.update((v) => v.copyWith(tutorialSeen: {1, 2, 5}));
      s.controller.debugPublish([RegionSettled(land.key, SpeciesId.player, firstTimeForPlayer: true)]);
      await settle(tester);
      final mark = tester.getRect(find.byType(CoachMark));
      expect(left ? mark.right < smallPhone.width / 2 : mark.left > smallPhone.width / 2, isTrue, reason: land.key.value);
      await tester.tap(find.text('Next'));
      await settle(tester);
      expect(s.settings.value.tutorialSeen, contains(3));
    }
  });

  testWidgets('beat 5 rides on the first world-wide warning card, once, not on a route\'s', (tester) async {
    final (s, _) = await pumpGame(tester, settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2}));
    await settle(tester);
    const tip = "A gene you develop now is ready before this starts. Drop it when it's over.";
    // Not on a route's warning: no gene gets you ready for a land bridge.
    final route = s.content.routes.first.id;
    s.controller.debugPublish([EventWarned(1, const EventId('land_bridge'), EventTargetRef.route(route), 2)]);
    await settle(tester);
    expect(find.text('Got it'), findsOneWidget);
    expect(find.text(tip), findsNothing);
    expect(s.settings.value.tutorialSeen, isNot(contains(5)));
    await tester.tap(find.text('Got it'));
    await settle(tester);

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

  testWidgets('with the tutorial seen nothing shows; «Show the tutorial again» brings it back on the next run', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    await settle(tester);
    expect(find.byType(CoachMark), findsNothing);
    await s.settings.update((v) => v.copyWith(tutorialSeen: const {}));
    await tester.pumpWidget(const SizedBox()); // the next run starts fresh
    final (again, _) = await pumpGame(tester, settings: s.settings.value);
    await settle(tester);
    expect(again.settings.value.tutorialSeen, isEmpty);
    expect(find.text('This is your species. It grows and spreads on its own.'), findsOneWidget);
  });

  testWidgets('How to play: six sections from the pause menu, each with its bold lead-in', (tester) async {
    await pumpGame(tester, settings: played);
    await settle(tester);
    await tester.binding.handlePopRoute();
    await settle(tester);
    await tester.tap(find.text('How to play'));
    await settle(tester);
    expect(find.byType(HowToPlay), findsOneWidget);
    final first = leadIn('**Place life.** Your species starts as one population.');
    expect(first.children!.first.toPlainText(), 'Place life. ');
    expect(first.children!.first.style!.fontWeight, FontWeight.w600);
    expect(find.textContaining('Place life.', findRichText: true), findsOneWidget);
    expect(find.textContaining('Time.', findRichText: true), findsOneWidget);
  });
}
