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
          ..player.ep = 1042
          ..society = SocietyState(status: SocietyStatus.active, cohesion: 0.4, knowledge: 300);
        warn(s, 'long_winter', const EventTargetRef.world(), phase: EventPhase.active);
        warn(s, 'drought', const EventTargetRef.region(RegionId('brimming_basin')));
        await tester.pumpAndSettle();
        void fits(String what) => expect(tester.takeException(), isNull, reason: what);
        fits('the strip and the corners');
        // Numbers are never scaled down or cut.
        final strip = tester.getSize(find.byType(GameStrip));
        expect(strip.width, size.width);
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
          const EventWarned(90, EventId('great_flood'), EventTargetRef.route(RouteId('basin_flats')), 1),
          const EventWarned(91, EventId('burning_hail'), EventTargetRef.allRegions(), 1),
          RivalWarned(s.content.rivals.first.id, 1),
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
    await tester.tap(find.text('Society'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('See what it needs'));
    await tester.pumpAndSettle();
    expect(find.text('Next: Complex life'), findsOneWidget);
  });

  testWidgets('cards, coach marks and news show one at a time (QA 4)', (tester) async {
    final (s, _) = await pumpGame(
      tester,
      settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 5}),
    );
    s.controller.debugPublish([const RegionSettled(RegionId('glare_flats'), SpeciesId.player, firstTimeForPlayer: true)]);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CoachMark), findsOneWidget);
    expect(find.byType(NewsLine), findsOneWidget);
    final news = tester.widget<NewsLine>(find.byType(NewsLine)).item.text;

    s.controller.debugPublish([
      RivalWarned(s.content.rivals.first.id, 1),
      const EventWarned(90, EventId('long_winter'), EventTargetRef.world(), 1),
      const StageReached(Stage.complexLife),
      const EventStarted(91, EventId('drought'), EventTargetRef.region(RegionId('glare_flats'))),
    ]);
    // However long the cards take, nothing else shows with them.
    for (var i = 0; i < 2; i++) {
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(PointingCard), findsOneWidget);
      expect(find.byType(CoachMark), findsNothing);
      expect(find.byType(NewsLine), findsNothing);
      expect(find.byType(StageMoment), findsNothing);
      await tester.tap(find.text('Got it'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(PointingCard), findsNothing);
    expect(find.byType(CoachMark), findsOneWidget);
    expect(s.map.highlight.value.regions, {const RegionId('glare_flats')});
    expect(tester.widget<NewsLine>(find.byType(NewsLine)).item.text, news, reason: 'the interrupted one starts over');
    expect(find.byType(StageMoment), findsOneWidget);
    await tester.pump(const Duration(seconds: 3)); // the stage moment ends
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Next'));
    await tester.pump();
    expect(find.textContaining('Tap here to see what a society needs'), findsOneWidget, reason: "the stage's beat follows");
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
        c.submit(const DropGene(Traits.communication));
      },
    );
    await tester.pumpAndSettle();
    expect(find.text('Great Flood'), findsOneWidget);
    expect(again.map.highlight.value.kind, MapHighlightKind.regions);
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
      seen = find.text("Your era couldn't be saved.").evaluate().isNotEmpty;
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
    await tester.tap(find.text('Quit anyway'));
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
