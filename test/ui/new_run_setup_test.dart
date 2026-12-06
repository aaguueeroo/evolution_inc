import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  AppServices services({AppSettings settings = const AppSettings(reduceMotion: ReduceMotionSetting.on)}) {
    final base = testServices(settings: settings);
    return AppServices(
      content: base.content,
      controller: base.controller,
      settings: base.settings,
      saves: base.saves,
      leaderboard: base.leaderboard,
      clock: base.clock,
      mapBuilder: (context) => WorldMapView(services: AppScope.of(context)),
    );
  }

  Future<void> openOriginPick(WidgetTester tester, AppServices s) async {
    tester.view.physicalSize = const Size(375 * 3, 812 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(EvolutionIncApp(services: s));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New era'));
    await tester.pumpAndSettle();
  }

  testWidgets('the origin pick starts at Air, the button follows the card, and dots change it', (tester) async {
    final s = services();
    await openOriginPick(tester, s);
    expect(find.text('Choose your origin'), findsOneWidget);
    expect(find.text('Choose Air'), findsOneWidget);
    expect(find.text('Windseed'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Choose Fire'), findsOneWidget);
    expect(find.text('Starts with Heat resistance +1'), findsOneWidget);
    expect(find.text('It\'s hot: heat feeds it, and the Warm Pulse helps.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the last origin played shows first', (tester) async {
    final s = services(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, lastOrigin: 'water'));
    await openOriginPick(tester, s);
    expect(find.text('Choose Water'), findsOneWidget);
  });

  testWidgets('placement: only start regions open the sheet; the fit lines come from the snapshot; Place starts the game', (tester) async {
    final s = services();
    await openOriginPick(tester, s);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose Fire'));
    await tester.pumpAndSettle();
    expect(s.settings.value.lastOrigin, 'fire');
    expect(find.text('Where does life begin?'), findsOneWidget);
    expect(find.text('Tap a bright region to see it.'), findsOneWidget);
    final starts = s.controller.snapshot.value!.startRegions.map((r) => r.region).toSet();
    expect(s.map.highlight.value, MapHighlight(MapHighlightKind.startRegions, starts));

    // Brimming Basin is Mild: not a start region for Fire.
    await tester.tap(find.text('Brimming Basin'));
    await tester.pump();
    expect(find.text('Fire life can\'t start there.'), findsOneWidget);
    expect(s.map.shake.value?.$1, const RegionId('brimming_basin'));
    expect(find.textContaining('Place life in'), findsNothing);

    // Cinder Terraces (Hot) is: the sheet shows its fit.
    await tester.tap(find.text('Cinder Terraces'));
    await tester.pump();
    final view = s.controller.snapshot.value!.startRegions.firstWhere((r) => r.region == const RegionId('cinder_terraces'));
    expect(view.stressHeat, 0); // Fire starts with Heat resistance 1
    expect(find.text('Rough ground: you reach ${(view.reach * 100).round()}% of the food.'), findsOneWidget);
    await tester.tap(find.text('Place life in Cinder Terraces'));
    await tester.pumpAndSettle();
    expect(find.byType(GameScreen), findsOneWidget);
    final snap = s.controller.snapshot.value!;
    expect(snap.status, RunStatus.running);
    expect(snap.species.first.total, greaterThan(0));
    expect(s.controller.clock.value.paused, isTrue); // first run: paused for the tutorial
    // The tutorial's first beat outlines the population just placed.
    expect(s.map.highlight.value, const MapHighlight(MapHighlightKind.regions, {RegionId('cinder_terraces')}));
    expect(find.text('This is your species. It grows and spreads on its own.'), findsOneWidget);
  });

  testWidgets('a returning player starts running at 1×', (tester) async {
    final s = services(settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3, 4, 5, 6}));
    await openOriginPick(tester, s);
    await tester.tap(find.text('Choose Air'));
    await tester.pumpAndSettle();
    final start = s.controller.snapshot.value!.startRegions.first.region;
    await tester.tap(find.text(s.content.regionById[start]!.name.en));
    await tester.pump();
    await tester.tap(find.textContaining('Place life in'));
    await tester.pump();
    expect(s.controller.clock.value, const ClockState(paused: false, speed: 1));
    s.controller.pause();
  });
}
