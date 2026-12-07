// A whole short run through the app (plan phase 6): Title → New era →
// origin → placement → a whole era on the real engine and map → summary →
// Best eras → Title.

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/run_store.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:evolution_inc/ui/screens/best_eras_screen.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:evolution_inc/ui/screens/summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_app.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  /// Answers whatever card is up, so the era goes on.
  Future<void> closeCards(WidgetTester tester) async {
    for (final label in ['Got it', 'Decline', 'Keep going', 'Close']) {
      final button = find.text(label).hitTestable();
      if (button.evaluate().isNotEmpty) {
        await tester.tap(button.first);
        await settle(tester);
      }
    }
  }

  for (final (name, open) in [
    ('nothing open', false),
    ('the Genes sheet open', true),
  ]) {
    testWidgets('a whole era from the Title to the summary and Best eras, ending with $name', (tester) async {
      final base = testServices(
        settings: const AppSettings(reduceMotion: ReduceMotionSetting.on, tutorialSeen: {1, 2, 3, 4, 5, 6}),
      );
      final s = AppServices(
        content: base.content,
        controller: base.controller,
        settings: base.settings,
        saves: base.saves,
        leaderboard: base.leaderboard,
        clock: base.clock,
        mapBuilder: (context) => WorldMapView(services: AppScope.of(context)),
      );
      tester.view.physicalSize = const Size(375 * 3, 812 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(EvolutionIncApp(services: s));
      await settle(tester);

      await tester.tap(find.text('New era'));
      await settle(tester);
      await tester.tap(find.text('Choose Air'));
      await settle(tester);
      final start = s.controller.snapshot.value!.startRegions.first.region;
      await tester.tap(find.text(s.content.regionById[start]!.name.en));
      await settle(tester);
      await tester.tap(find.textContaining('Place life in'));
      await settle(tester);
      expect(find.byType(GameScreen), findsOneWidget);
      s.controller.pause();

      // The era, an epoch at a time, answering cards and buying what's affordable.
      final b = s.content.balance;
      for (var e = 0; e < b.epochsPerEra && s.controller.snapshot.value!.status == RunStatus.running; e++) {
        final affordable = s.controller.snapshot.value!.genes.where((g) => g.affordable).firstOrNull;
        if (affordable != null) s.controller.submit(BuyGene(affordable.id));
        if (open && e == b.epochsPerEra - 1) {
          await tester.tap(find.text('Genes'));
          await settle(tester);
        }
        s.controller.advance(b.ticksPerEpoch);
        await settle(tester);
        if (!(open && e == b.epochsPerEra - 1)) await closeCards(tester);
      }
      await tester.pump(AppMotion.runEndPause);
      await settle(tester);

      final snap = s.controller.snapshot.value!;
      expect(snap.status, RunStatus.ended);
      expect(find.byType(SummaryView), findsOneWidget);
      expect(find.byType(GameScreen, skipOffstage: false), findsNothing, reason: 'the summary replaced the game');
      expect(find.text('Your best era yet.'), findsOneWidget);
      expect(find.text('Score'), findsOneWidget);
      expect(s.runs.saved.value, isA<NoSave>());

      await tester.ensureVisible(find.text('Best eras'));
      await tester.tap(find.text('Best eras'));
      await settle(tester);
      expect(find.byType(LeaderboardRow), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
      await tester.ensureVisible(find.text('Back to title'));
      await tester.tap(find.text('Back to title'));
      await settle(tester);
      expect(find.text('Seed a world. Guide its genes. Let nature decide.'), findsOneWidget);
      expect(find.text('Continue'), findsNothing);
    });
  }
}
