import 'dart:math' as math;

// The landscape frame (08): what surrounds the map, on the two phones, in
// both languages and with large text; one thing at a time; what waits after
// Continue; and saves that fail.

import 'dart:io';

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/coach_mark.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/ui/play/region_panel.dart';
import 'package:evolution_inc/ui/play/species_panel.dart';
import 'package:evolution_inc/ui/play/world_panel.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:evolution_inc/ui/widgets/pointing_card.dart';
import 'package:evolution_inc/ui/widgets/side_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';
import 'game_harness.dart';
import 'test_app.dart';

final alwaysOffers = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'balance.json', (j) => j['kFree'] = 1.0));

/// Saves that can be made to fail, as on a full phone.
final class FullDisk implements SaveRepository {
  final _slot = MemorySaveRepository();
  var full = false;

  @override
  Future<Map<String, Object?>?> read() => _slot.read();

  @override
  Future<void> write(Map<String, Object?> save) =>
      full ? Future.error(const FileSystemException('no space left')) : _slot.write(save);

  @override
  Future<void> clear() => _slot.clear();
}

void warn(AppServices s, String event, EventTargetRef target, {EventPhase phase = EventPhase.warned}) {
  final st = debugStateOf(s.controller.simulation!);
  st.events.add(EventInstance(
    id: st.nextEventInstance++,
    def: s.content.eventById[EventId(event)]!,
    target: target,
    startEpoch: phase == EventPhase.warned ? 1 : 0,
    phase: phase,
  ));
  s.controller.submit(const DropGene(Traits.communication)); // rejected: only a new snapshot
}

void main() {
  for (final (size, insets) in [(smallPhone, EdgeInsets.zero), (largePhone, const EdgeInsets.only(left: 59, bottom: 21))]) {
    for (final (language, scale) in [('en', 1.0), ('es', 1.0), ('es', 1.3), ('es', 2.0)]) {
      testWidgets('every panel and card fits ${size.width.round()}×${size.height.round()}, $language at ${(scale * 100).round()}%',
          (tester) async {
        final (s, _) = await pumpGame(
          tester,
          settings: played,
          size: size,
          insets: insets,
          language: language,
          textScale: scale,
          content: alwaysOffers,
        );
        final c = s.controller;
        // The widest strip: Society, with five live numbers.
        debugStateOf(c.simulation!)
          ..stage = Stage.society
          ..tick = 20 * testContent.balance.ticksPerEpoch + 5
          ..player.ep = 1042
          ..species.first.populations.first.size = 888
          ..society = SocietyState(status: SocietyStatus.active, cohesion: 0.4, knowledge: 300);
        warn(s, 'long_winter', const EventTargetRef.world(), phase: EventPhase.active);
        warn(s, 'drought', const EventTargetRef.region(RegionId('brimming_basin')));
        await tester.pumpAndSettle();
        void fits(String what) => expect(tester.takeException(), isNull, reason: what);
        fits('the strip and the corners');
        expect(tester.getSize(find.byType(GameStrip)).width, size.width);
        expect(find.textContaining(language == 'en' ? '888k' : '888 mil'.replaceAll(' ', '\u00a0')), findsWidgets);
        // Numbers are never scaled down or cut (08 §2.1).
        for (final number in find.descendant(of: find.byType(GameStrip), matching: find.byType(RichText)).evaluate()) {
          final box = number.renderObject! as RenderBox;
          expect(box.getTransformTo(null).getMaxScaleOnAxis(), moreOrLessEquals(1, epsilon: 0.001), reason: '$number');
        }
        // Paused: its chip is where the news comes, clear of the corners.
        void pausedFits() {
          final paused = tester.getRect(find.byType(PausedChip));
          expect(paused.left, greaterThan(tester.getRect(find.byType(GenesButton)).right));
          expect(paused.right, lessThan(tester.getRect(find.byType(MapViewButton)).left));
          expect(paused.bottom, lessThanOrEqualTo(size.height - insets.bottom));
        }

        pausedFits();
        expect(tester.getRect(find.byTooltip(language == 'en' ? 'Menu' : 'Menú')).right, lessThanOrEqualTo(size.width - insets.left));
        for (final t in [find.byType(StageChip), find.byType(GenesButton), find.byType(MapViewButton), find.byType(WorldConditionChip)]) {
          expect(tester.getSize(t).height, greaterThanOrEqualTo(48));
          expect(tester.getRect(t).left, greaterThanOrEqualTo(insets.left));
        }

        // Panels: beside the map, content clear of the notch's inset.
        s.map.tap(const RegionId('brimming_basin'));
        await tester.pumpAndSettle();
        expect(find.byType(RegionPanel), findsOneWidget);
        expect(tester.getRect(find.byType(SidePanelSlot)).top, 51);
        expect(s.map.cover.value.right, tester.getSize(find.byType(SidePanelSlot)).width);
        expect(find.byType(CornerButton), findsOneWidget, reason: 'only Genes stays beside a panel');
        await tester.drag(find.byType(RegionPanel), const Offset(0, -300));
        await tester.pumpAndSettle();
        fits('the region panel');
        pausedFits();
        await tester.tap(find.byType(StageChip));
        await tester.pumpAndSettle();
        expect(find.byType(RegionPanel), findsNothing);
        for (final tab in language == 'en' ? ['Stage', 'Society', 'Log'] : ['Etapa', 'Sociedad', 'Registro']) {
          await tester.tap(find.descendant(of: find.byType(WorldPanel), matching: find.text(tab)).first);
          await tester.pumpAndSettle();
          fits(tab);
        }

        // Cards.
        warn(s, 'great_flood', const EventTargetRef.route(RouteId('basin_flats')));
        c.debugPublish([
          const EventWarned(90, EventId('great_flood'), EventTargetRef.route(RouteId('basin_flats')), 21),
          const EventWarned(91, EventId('burning_hail'), EventTargetRef.allRegions(), 21),
          RivalWarned(s.content.rivals.first.id, 21),
          const CivilizationReached(0),
        ]);
        await tester.pumpAndSettle();
        for (var i = 0; i < 4; i++) {
          final card = tester.getRect(find.descendant(of: find.byType(PointingCard), matching: find.byType(Material)).first);
          expect(card.top, greaterThanOrEqualTo(51));
          expect(card.bottom, lessThanOrEqualTo(size.height - insets.bottom));
          fits('card $i');
          await tester.tap(find.descendant(of: find.byType(PointingCard), matching: find.byType(FilledButton)));
          await tester.pumpAndSettle();
        }
        c.advance(61);
        await tester.pumpAndSettle();
        while (find.byType(PointingCard).evaluate().isNotEmpty) {
          fits('the offer');
          await tester.tap(find.descendant(of: find.byType(PointingCard), matching: find.byType(FilledButton)));
          await tester.pumpAndSettle();
        }

        // The menu, and its confirmation.
        await tester.tap(find.byTooltip(language == 'en' ? 'Menu' : 'Menú'));
        await tester.pumpAndSettle();
        fits('the menu');
        final end = find.text(language == 'en' ? 'End this era' : 'Terminar esta era');
        await tester.ensureVisible(end);
        await tester.tap(end);
        await tester.pumpAndSettle();
        fits('End this era?');
      });
    }
  }

  for (final (size, insets) in [
    (smallPhone, EdgeInsets.zero),
    (const Size(844, 390), const EdgeInsets.only(left: 47, bottom: 21)),
    (largePhone, const EdgeInsets.only(left: 59, bottom: 21)),
  ]) {
    for (final language in ['en', 'es']) {
      testWidgets('coach marks and the stage moment fit ${size.width.round()}×${size.height.round()}, $language at 200%, after an open panel',
          (tester) async {
        final (s, _) = await pumpGame(
          tester,
          settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {5}),
          size: size,
          insets: insets,
          language: language,
          textScale: 2,
        );
        final next = language == 'en' ? 'Next' : 'Siguiente', skip = language == 'en' ? 'Skip tutorial' : 'Saltar tutorial';
        Future<void> frames() => settleFrames(tester);
        void inPlace(Rect r, String what) {
          expect(tester.takeException(), isNull, reason: what);
          expect(r.top, greaterThanOrEqualTo(51), reason: what);
          expect(r.bottom, lessThanOrEqualTo(size.height - insets.bottom), reason: what);
          expect(r.left, greaterThanOrEqualTo(0), reason: what);
          expect(r.right, lessThanOrEqualTo(size.width), reason: what);
        }

        void markInPlace(String what) {
          inPlace(tester.getRect(find.byType(CoachMark)), what);
          for (final button in [next, skip]) {
            final f = find.descendant(of: find.byType(CoachMark), matching: find.text(button));
            inPlace(tester.getRect(f), '$what: $button');
            expect(f.hitTestable(), findsOneWidget, reason: '$what: $button');
          }
          // At least two lines of its text to read, or all of it.
          final view = find.descendant(of: find.byType(CoachMark), matching: find.byType(SingleChildScrollView));
          final text = tester.getSize(find.descendant(of: view, matching: find.byType(Text))).height;
          final twoLines = 2 * 2 * AppType.body.fontSize! * AppType.body.height!;
          expect(tester.getSize(view).height, greaterThanOrEqualTo(math.min(text, twoLines)), reason: '$what: its text');
          for (final corner in find.byType(CornerButton).evaluate()) {
            final buttons = tester.getRect(find.byWidget(corner.widget));
            final card = tester.getRect(find.byType(CoachMark));
            expect(card.overlaps(buttons), isFalse, reason: '$what covers a corner button');
          }
        }

        await frames(); // the map draws its lands
        markInPlace('beat 1');
        expect(
          tester.getRect(find.byType(CoachMark)).contains(s.map.standsOn!(const RegionId('brimming_basin'))!.life.center),
          isFalse,
          reason: 'the first beat covers the species it speaks of',
        );
        await tester.tap(find.text(next));
        await frames();
        markInPlace('the map\'s beat');
        final view = tester.getRect(find.byType(MapViewButton));
        expect(tester.getRect(find.byType(CoachMark)).overlaps(view), isFalse);
        expect(tester.getCenter(find.byType(CoachMarkPointer)).dy, closeTo(view.center.dy, 1));
        s.map.tap(const RegionId('glare_flats'));
        await frames();
        expect(find.byType(CoachMark), findsNothing, reason: 'it waits for the panel');
        s.map.tapSea();
        await frames();
        markInPlace('the map\'s beat after a panel');
        await tester.tap(find.text(next));
        await frames();
        markInPlace('the Genes beat');
        await tester.tap(find.text(next));
        await frames();
        await tester.binding.handlePopRoute(); // Genes, which it opens
        await frames();
        s.controller.pause();
        for (final (region, panel) in [('folded_ridges', false), ('glare_flats', false), ('glare_flats', true)]) {
          await s.settings.update((v) => v.copyWith(tutorialSeen: {1, 2, 5}));
          if (panel) s.map.tap(RegionId(region));
          s.controller.debugPublish([RegionSettled(RegionId(region), SpeciesId.player, firstTimeForPlayer: true)]);
          await frames();
          if (panel) {
            expect(find.byType(CoachMark), findsNothing, reason: 'it waits for the panel');
            s.map.tapSea();
            await frames();
          }
          markInPlace('beat 3 for $region${panel ? ' after a panel' : ''}');
          await tester.tap(find.text(next));
          await frames();
        }
        for (final stage in [Stage.complexLife, Stage.society]) {
          s.controller.debugPublish([StageReached(stage)]);
          await tester.pump();
          await tester.pump();
          inPlace(tester.getRect(find.byType(StageMoment)), '$stage');
          await tester.pump(const Duration(seconds: 3));
          await frames();
          markInPlace('the beat of $stage');
          await tester.tap(find.text(next));
          await frames();
        }
      });
    }
  }

  testWidgets('a card that needs an answer closes only with its buttons; a warning closes with back', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played, content: alwaysOffers, beforeOpening: (c) => c.advance(61));
    await tester.pumpAndSettle();
    Future<void> tryToLeave() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      if (find.byType(PointingCard).evaluate().isNotEmpty) await tester.tapAt(const Offset(20, 200));
      await tester.pumpAndSettle();
    }

    while (find.text('Got it').evaluate().isNotEmpty) {
      await tryToLeave();
    }
    await tryToLeave();
    expect(find.text('A free mutation'), findsOneWidget);
    expect(s.controller.snapshot.value!.offer, isNotNull);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(find.byType(PointingCard), findsNothing);

    s.controller.debugPublish([const EventWarned(90, EventId('long_winter'), EventTargetRef.world(), 2)]);
    await tester.pumpAndSettle();
    expect(find.text('Long Winter'), findsWidgets);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(PointingCard), findsNothing);

    s.controller.debugPublish([const CivilizationReached(0)]);
    await tester.pumpAndSettle();
    await tryToLeave();
    expect(find.text('Keep going'), findsOneWidget);
    await tester.tap(find.text('Keep going'));
    await tester.pumpAndSettle();
    expect(find.byType(PointingCard), findsNothing);
  });

  testWidgets('pinching the map leaves World open, whichever finger lifts last; a tap closes it', (tester) async {
    await pumpGame(tester, settings: played);
    await tester.tap(find.text('World'));
    await tester.pumpAndSettle();
    // The still finger goes down last: alone it would be a tap.
    for (final stillLiftsLast in [true, false]) {
      final moving = await tester.startGesture(const Offset(220, 200), pointer: stillLiftsLast ? 11 : 21);
      final still = await tester.startGesture(const Offset(150, 200), pointer: stillLiftsLast ? 12 : 22);
      await moving.moveBy(const Offset(60, 0));
      await (stillLiftsLast ? moving : still).up();
      await (stillLiftsLast ? still : moving).up();
      await tester.pumpAndSettle();
      expect(find.byType(WorldPanel), findsOneWidget);
    }
    await tester.tapAt(const Offset(4, 70));
    await tester.pumpAndSettle();
    expect(find.byType(WorldPanel), findsNothing);
  });

  testWidgets('one panel at a time; back closes it, then opens the menu; a tap on the map closes World', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.map.tap(const RegionId('glare_flats'));
    await tester.pumpAndSettle();
    expect(find.byType(RegionPanel), findsOneWidget);
    await tester.tap(find.bySemanticsLabel(RegExp('^Your species:')));
    await tester.pumpAndSettle();
    expect(find.byType(RegionPanel), findsNothing);
    expect(find.byType(SpeciesPanel), findsOneWidget);
    expect(s.map.selected.value, isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SpeciesPanel), findsNothing);
    expect(find.text('Resume'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Resume'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.text('World'));
    await tester.pumpAndSettle();
    expect(find.byType(WorldPanel), findsOneWidget);
    await tester.tapAt(const Offset(4, 70)); // sea
    await tester.pumpAndSettle();
    expect(find.byType(WorldPanel), findsNothing);

    // Before Society its tab says so, and leads to what it takes.
    await tester.tap(find.text('World'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Society').first); // the tab; the Stage tab names the stage too
    await tester.pumpAndSettle();
    await tester.tap(find.text('See what\'s missing'));
    await tester.pumpAndSettle();
    expect(find.text('Next: Complex life'), findsOneWidget);
  });

  testWidgets('the World button coming back leaves the panel beside it as it is: it slides out', (tester) async {
    await pumpGame(tester, settings: played.copyWith(reduceMotion: ReduceMotionSetting.off));
    final world = find.byType(CornerButton).last, panel = find.byType(WorldPanel);
    await tester.tap(world);
    await settleFrames(tester);
    final open = tester.getTopLeft(panel).dx;
    expect(find.byType(CornerButton), findsOneWidget, reason: 'the panel is in its place');
    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(find.byType(CornerButton), findsNWidgets(2));
    expect(tester.getTopLeft(panel).dx, greaterThan(open), reason: 'on its way out');
    await settleFrames(tester);
    expect(panel, findsNothing);
  });

  testWidgets('cards, coach marks and news show one at a time (QA 4)', (tester) async {
    final (s, _) = await pumpGame(
      tester,
      settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}),
    );
    /// The only one of the four on screen.
    void only(Type type) {
      for (final t in [PointingCard, CoachMark, NewsLine, StageMoment]) {
        expect(find.byType(t), t == type ? findsOneWidget : findsNothing, reason: '$t while only $type may show');
      }
    }

    Future<void> after(Duration d) async {
      await tester.pump(d);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    s.controller.debugPublish([const RegionSettled(RegionId('glare_flats'), SpeciesId.player, firstTimeForPlayer: true)]);
    await after(Duration.zero);
    only(CoachMark);

    // The stage moment takes the coach mark's place, and gives it back.
    s.controller.debugPublish([const StageReached(Stage.complexLife)]);
    await after(Duration.zero);
    only(StageMoment);
    await after(AppMotion.stageMoment);
    only(CoachMark);

    s.controller.debugPublish([
      RivalWarned(s.content.rivals.first.id, 1),
      const EventWarned(90, EventId('long_winter'), EventTargetRef.world(), 1),
      const EventStarted(91, EventId('drought'), EventTargetRef.region(RegionId('glare_flats'))),
    ]);
    // However long the cards take, nothing else shows with them.
    for (var i = 0; i < 2; i++) {
      await after(const Duration(seconds: 5));
      only(PointingCard);
      await tester.tap(find.text('Got it'));
      await tester.pump();
    }
    await after(Duration.zero);
    only(CoachMark);
    expect(s.map.highlight.value.regions, {const RegionId('glare_flats')});
    await tester.tap(find.text('Next'));
    await after(Duration.zero);
    only(CoachMark);
    expect(find.textContaining('The way to a civilization is a society'), findsOneWidget, reason: "the stage's beat follows");
    await tester.tap(find.text('Next'));
    await after(Duration.zero);
    only(NewsLine);
    expect(find.text('New region: Glare Flats'), findsOneWidget, reason: 'the news waited, in order');
    await tester.pumpAndSettle();
  });

  testWidgets('news waits for the stage moment', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    Future<void> after(Duration d) async {
      await tester.pump(d);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
    }

    s.controller.debugPublish([const RegionSettled(RegionId('glare_flats'), SpeciesId.player, firstTimeForPlayer: true)]);
    await after(Duration.zero);
    expect(find.byType(NewsLine), findsOneWidget);
    s.controller.debugPublish([
      const StageReached(Stage.complexLife),
      const EventStarted(91, EventId('drought'), EventTargetRef.region(RegionId('glare_flats'))),
    ]);
    await after(Duration.zero);
    expect(find.byType(StageMoment), findsOneWidget);
    expect(find.byType(NewsLine), findsNothing);
    await after(AppMotion.stageMoment);
    expect(find.byType(StageMoment), findsNothing);
    expect(find.byType(NewsLine), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('after Continue, the free mutation still on offer and the warnings show their cards again (QA 1)', (tester) async {
    final (s, _) = await pumpGame(
      tester,
      settings: played,
      content: alwaysOffers,
      beforeOpening: (c) => c.advance(61), // no screen yet: the offer waits
    );
    await tester.pumpAndSettle();
    expect(s.controller.snapshot.value!.offer, isNotNull);
    while (find.text('Got it').evaluate().isNotEmpty) {
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
    }
    expect(find.text('A free mutation'), findsOneWidget);
    await tester.tap(find.text('Decline'));
    await tester.pumpAndSettle();
    expect(s.controller.snapshot.value!.offer, isNull);
    expect(s.controller.clock.value.paused, isTrue, reason: 'Continue opens paused');

    await tester.pumpWidget(const SizedBox());
    final (again, _) = await pumpGame(
      tester,
      settings: played,
      beforeOpening: (c) {
        debugStateOf(c.simulation!).events.add(EventInstance(
          id: 70,
          def: c.content.eventById[const EventId('great_flood')]!,
          target: const EventTargetRef.route(RouteId('basin_flats')),
          startEpoch: 1,
          phase: EventPhase.warned,
        ));
        debugStateOf(c.simulation!).log.add(LogEntry(0, RivalWarned(c.content.rivals.first.id, 1)));
        c.submit(const DropGene(Traits.communication));
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('Great Flood'), findsOneWidget);
    expect(again.map.highlight.value.kind, MapHighlightKind.regions);
    await tester.tap(find.text('Got it'));
    await tester.pumpAndSettle();
    expect(find.text(again.content.rivals.first.name.en), findsOneWidget, reason: 'the rival on its way, after it');
  });

  testWidgets('a failed autosave is news; Save and quit that fails asks, and quitting is still possible', (tester) async {
    final disk = FullDisk();
    final (s, _) = await pumpGame(tester, settings: played, saves: disk);
    disk.full = true;
    s.controller.advance(61);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    var seen = false;
    for (var i = 0; i < 6 && !seen; i++) {
      seen = find.text("Your era couldn't be saved. The game will try again.").evaluate().isNotEmpty;
      if (!seen) await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(seen, isTrue);
    while (find.byType(PointingCard).evaluate().isNotEmpty) {
      await tester.tap(find.byType(FilledButton).last);
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save and quit'));
    await tester.pumpAndSettle();
    expect(find.text("Your era isn't saved"), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text("Your era isn't saved"), findsOneWidget, reason: 'still full');
    expect(s.controller.simulation, isNotNull);
    await tester.tap(find.text('Quit without saving'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsNothing);
    expect(s.controller.simulation, isNull);
  });

  testWidgets('EP that arrive in one go show beside the EP for a moment', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.controller.debugPublish([const EpBonus(25, EpBonusReason.stage, 'complex_life')]);
    await tester.pump();
    expect(find.text('+25'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1700));
    expect(find.text('+25'), findsNothing);
  });
}
