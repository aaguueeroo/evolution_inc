import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/play/coach_mark.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:evolution_inc/ui/play/world_panel.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:evolution_inc/ui/widgets/side_panel.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';
import 'test_app.dart';

void main() {
  const still = AppSettings(reduceMotion: ReduceMotionSetting.on);

  Future<AppServices> openOriginPick(WidgetTester tester, {AppSettings settings = still, ContentCatalog? content}) async {
    final s = testServices(settings: settings, content: content, map: true);
    onPhone(tester);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New era'));
    await tester.pumpAndSettle();
    return s;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    // An origin's card takes the tap for the texts over it.
    await tester.tap(find.text(text).last, warnIfMissed: false);
    await tester.pumpAndSettle();
  }

  testWidgets('the origin pick starts at Air; a tap on a card chooses it, and the bar follows', (tester) async {
    final handle = tester.ensureSemantics();
    await openOriginPick(tester);
    expect(find.text('Choose Air'), findsOneWidget);
    // The four are there to compare; what the ability does, only of the chosen one.
    for (final ability in ['Windseed', 'Heat Feeding', 'Rock Feeding', 'Fluid Shape']) {
      expect(find.text(ability), findsOneWidget);
    }
    expect(find.textContaining('Your migrants can cross closed routes'), findsOneWidget);
    await tap(tester, 'Fire');
    expect(find.text('Choose Fire'), findsOneWidget);
    expect(find.textContaining('heat covers 20% of the food you need'), findsOneWidget);
    expect(find.textContaining('Your migrants can cross closed routes'), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Fire, 2 of 4, selected, Heat resistance \\+1, Heat Feeding, Shines when: '))),
      isSemantics(isButton: true, isSelected: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('the last origin played is the one chosen', (tester) async {
    await openOriginPick(tester, settings: still.copyWith(lastOrigin: 'water'));
    expect(find.text('Choose Water'), findsOneWidget);
  });

  testWidgets('a first era is Gentle until another difficulty is picked, which the run gets and the next era keeps', (tester) async {
    final handle = tester.ensureSemantics();
    final s = await openOriginPick(tester);
    await tap(tester, 'Choose Air');
    expect(s.controller.snapshot.value!.difficulty, Difficulty.gentle);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Difficulty, Gentle'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('^Gentle, selected, ')), findsOneWidget);
    await tap(tester, 'Harsh');
    expect(find.bySemanticsLabel('Difficulty, Harsh'), findsOneWidget);
    expect(find.text('Gentle'), findsNothing); // the card closed
    await tap(tester, 'Choose Air');
    expect(s.controller.snapshot.value!.difficulty, Difficulty.harsh);
    // Leaving to the Title: the next era starts with it.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }
    await tap(tester, 'New era');
    expect(find.bySemanticsLabel('Difficulty, Harsh'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('placement: only a start region opens its panel; another one is refused; Place starts the era on the same map',
      (tester) async {
    final s = await openOriginPick(tester);
    await tap(tester, 'Fire');
    await tap(tester, 'Choose Fire');
    expect(s.settings.value.lastOrigin, 'fire');
    expect(find.text('Tap a bright region to see it.'), findsOneWidget);
    final starts = s.controller.snapshot.value!.startRegions.map((r) => r.region).toSet();
    expect(s.map.highlight.value, MapHighlight(MapHighlightKind.startRegions, starts));

    // Cinder Terraces (Hot) is a start region for Fire: the panel shows its fit.
    await tap(tester, 'Cinder Terraces');
    final view = s.controller.snapshot.value!.startRegions.firstWhere((r) => r.region == const RegionId('cinder_terraces'));
    expect(find.text('Your life fits well here.'), findsOneWidget); // it starts with Heat resistance 1
    expect(find.text('Rough ground: you reach ${(view.reach * 100).round()}% of the food.'), findsOneWidget);
    expect(find.text('Tap a bright region to see it.'), findsNothing);

    // Brimming Basin is Mild: the panel leaves, the land shakes, the strip says why.
    await tester.tap(find.text('Brimming Basin'));
    await tester.pump();
    expect(find.text('Fire life can\'t start there.'), findsOneWidget);
    expect(s.map.shake.value?.$1, const RegionId('brimming_basin'));
    await tester.pumpAndSettle();
    expect(find.text('Place life here'), findsNothing);
    // Then the hint comes back.
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Fire life can\'t start there.'), findsNothing);
    expect(find.text('Tap a bright region to see it.'), findsOneWidget);

    await tap(tester, 'Cinder Terraces');
    final map = tester.state(find.byType(WorldMapView));
    await tap(tester, 'Place life here');
    expect(find.byType(GameScreen), findsOneWidget);
    expect(tester.state(find.byType(WorldMapView)), same(map), reason: 'the world stays where it is');
    final snap = s.controller.snapshot.value!;
    expect(snap.status, RunStatus.running);
    expect(snap.regions.firstWhere((r) => r.id == const RegionId('cinder_terraces')).populations, hasLength(1));
    expect(s.controller.clock.value.paused, isTrue); // first run: paused for the tutorial
    // The tutorial's first beat lights the population just placed.
    expect(s.map.highlight.value, const MapHighlight(MapHighlightKind.regions, {RegionId('cinder_terraces')}, false));
    expect(find.text('This is your species. It grows and spreads on its own. The goal: a civilization before the era ends.'), findsOneWidget);
  });

  testWidgets('placement: the second of two quick taps on a land zooms, and never places life', (tester) async {
    final s = await openOriginPick(tester, settings: still);
    await tap(tester, 'Fire');
    await tap(tester, 'Choose Fire');
    final (_, lands) = s.map.layout.value!;
    for (final id in const [RegionId('cinder_terraces'), RegionId('furnace_spires')]) {
      final land = lands[id]!.shift(tester.getTopLeft(find.byType(WorldMapView)));
      for (final low in const [0.0, 0.3]) {
        final at = land.center + Offset(0, land.height * low);
        await touchAt(tester, at);
        await tester.pump(const Duration(milliseconds: 150));
        await touchAt(tester, at + const Offset(10, 6));
        await tester.pumpAndSettle();
        expect(s.map.zoom.value, 2, reason: '$id, $low');
        expect(find.byType(GameScreen), findsNothing);
        s.map.moveCamera(const ShowWholeWorld());
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
    }
  });

  testWidgets('the only start region opens by itself; back closes its panel, and the arrow leaves', (tester) async {
    final oneStart = ContentCatalog.fromFiles(mutated(shippedContentFiles(), 'origins.json', (j) {
      final water = ((j['origins']! as List).cast<Map<String, Object?>>()).firstWhere((o) => o['id'] == 'water');
      water['startRule'] = {'food': {'min': 5}};
    }));
    final s = await openOriginPick(tester, settings: still.copyWith(lastOrigin: 'water'), content: oneStart);
    await tap(tester, 'Choose Water');
    expect(s.controller.snapshot.value!.startRegions, hasLength(1));
    final panel = find.descendant(of: find.byType(SidePanelSlot), matching: find.text('Brimming Basin'));
    expect(panel, findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(panel, findsNothing);
    expect(find.text('Where does life begin?'), findsOneWidget);

    await tap(tester, 'Brimming Basin');
    expect(panel, findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Choose Water'), findsOneWidget);
    expect((await s.saves.read()), isNull, reason: 'nothing began');
  });

  testWidgets('a returning player starts running at 1×; the menu names the era, and leaving it leads to the Title', (tester) async {
    final handle = tester.ensureSemantics();
    final s = await openOriginPick(tester, settings: still.copyWith(tutorialSeen: {1, 2, 3, 4, 5, 6}, lastDifficulty: Difficulty.gentle));
    await tap(tester, 'Choose Air');
    final start = s.controller.snapshot.value!.startRegions.first.region;
    await tap(tester, s.content.regionById[start]!.name.en);
    await tester.tap(find.text('Place life here'));
    await tester.pump();
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    s.controller.pause();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Air · Gentle'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Air, Gentle')), findsOneWidget);
    await tap(tester, 'Save and quit');
    expect(find.text('Continue'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('double taps do each thing once, and never reach the next screen', (tester) async {
    final s = await openOriginPick(tester);
    final titleOnTop = find.text('New era').hitTestable();
    Future<void> back() async {
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
    }

    /// Both taps in one frame, or the second while the next screen comes in.
    Future<void> doubleTap(String text, {bool slow = false}) async {
      final at = tester.getCenter(find.text(text).last);
      await tester.tapAt(at);
      if (slow) {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
      }
      await tester.tapAt(at);
      await tester.pumpAndSettle();
    }

    await back();
    await s.settings.update((v) => v.copyWith(lastOrigin: 'fire'));
    await doubleTap('New era', slow: true); // Air's card comes under the finger
    expect(find.text('Choose Fire'), findsOneWidget);
    await back();
    await doubleTap('New era');
    await back();
    expect(titleOnTop, findsOneWidget);

    await tap(tester, 'New era');
    await doubleTap('Choose Fire');
    await back();
    expect(find.text('Choose Fire').hitTestable(), findsOneWidget);
    await tap(tester, 'Choose Fire');
    await tap(tester, 'Cinder Terraces');
    await doubleTap('Place life here');
    expect(find.byType(GameScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tap(tester, 'Save and quit');
    expect(titleOnTop, findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('a second tap on «Place life here» does not open what the panel uncovers', (tester) async {
    await openOriginPick(tester, settings: still.copyWith(tutorialSeen: {1, 2, 3, 4, 5, 6}));
    await tap(tester, 'Choose Air');
    await tap(tester, 'Glare Flats');
    final at = tester.getCenter(find.text('Place life here')) + const Offset(60, 0);
    await tester.tapAt(at);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    final world = tester.getRect(find.byType(CornerButton).last);
    expect(world.contains(at), isTrue, reason: 'World is right under the button');
    await tester.tapAt(at);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(WorldPanel), findsNothing);
    AppScope.read(tester.element(find.byType(GameScreen))).controller.pause();
    await tester.pumpAndSettle();
  });

  testWidgets('back from placement with a panel open, another origin can be chosen while the page leaves', (tester) async {
    final s = await openOriginPick(tester);
    await tap(tester, 'Choose Air');
    await tap(tester, 'Glare Flats');
    // With motion the map never settles, so from here time passes in steps.
    await s.settings.update((v) => v.copyWith(reduceMotion: ReduceMotionSetting.off));
    Future<void> after(int ms) async {
      await tester.pump();
      await tester.pump(Duration(milliseconds: ms));
    }

    await after(1000);
    await tester.tap(find.byTooltip('Back'));
    await after(50);
    expect(find.text('Place life here'), findsOneWidget, reason: 'the page is still leaving');
    await tester.tapAt(tester.getCenter(find.text('Choose Air')));
    await after(50);
    expect(tester.takeException(), isNull);
    await after(1000);
    expect(find.text('Tap a bright region to see it.'), findsOneWidget);
    expect(s.map.highlight.value.kind, MapHighlightKind.startRegions);
    await tester.tap(find.text('Glare Flats'), warnIfMissed: false);
    await after(1000);
    expect(find.text('Place life here'), findsOneWidget);
    await s.settings.update((v) => v.copyWith(reduceMotion: ReduceMotionSetting.on));
    await tester.pumpAndSettle();
  });

  testWidgets('a tutorial asked for again starts over with the new era, paused', (tester) async {
    final s = await openOriginPick(tester, settings: still.copyWith(lastOrigin: 'water', tutorialSeen: {1, 2, 3, 4, 5, 6, 7}, tutorialAgain: true));
    await tap(tester, 'Choose Water');
    expect(s.settings.value.tutorialAgain, isTrue, reason: 'no era has begun yet');
    await tap(tester, 'Brimming Basin');
    await tap(tester, 'Place life here');
    expect(find.byType(CoachMark), findsOneWidget);
    for (final land in s.map.layout.value!.$2.values) {
      expect(land.left >= 0 && land.right <= smallPhone.width, isTrue, reason: 'the whole world shows again, not beside the panel');
    }
    expect(s.controller.clock.value.paused, isTrue);
    expect((s.settings.value.tutorialSeen, s.settings.value.tutorialAgain), (const <int>{}, false));
  });
}
