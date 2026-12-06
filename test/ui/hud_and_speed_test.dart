import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/ui/play/banners.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:evolution_inc/ui/screens/pending_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';

void main() {
  testWidgets('the HUD shows epoch, stage, population and EP; the society row only from Society', (tester) async {
    final (s, _) = await pumpGame(tester);
    expect(find.text('Cells'), findsOneWidget);
    expect(find.text('Paused'), findsOneWidget);
    s.controller.play();
    await tester.pump();
    expect(find.textContaining('/24'), findsOneWidget);
    s.controller.pause();
    await tester.pump(const Duration(seconds: 1));
    final hud = find.byType(GameScreen);
    expect(hud, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Society:')), findsNothing);

    final handle = tester.ensureSemantics();
    final c = s.controller;
    debugStateOf(c.simulation!)
      ..stage = Stage.society
      ..society = SocietyState(status: SocietyStatus.active, cohesion: 0.6, knowledge: 100);
    c.submit(const DropGene(Traits.communication)); // republishes the snapshot
    await tester.pump();
    expect(find.text('Society'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Society: cohesion enough, knowledge 10%')), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('speeds change the clock; pause opens the menu and Resume plays at the same speed', (tester) async {
    final (s, ticks) = await pumpGame(tester);
    final c = s.controller;
    await tester.tap(find.text('2×'));
    await tester.pump();
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    expect(ticks.running, isTrue);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(c.clock.value.paused, isTrue);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump(const Duration(seconds: 1));
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    c.pause();
  });

  testWidgets('back opens the pause menu; End this era asks first, then ends and opens the summary', (tester) async {
    final (s, _) = await pumpGame(tester);
    final c = s.controller;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('End this era'), findsOneWidget);
    await tester.tap(find.text('End this era'));
    await tester.pumpAndSettle();
    expect(find.text('End this era?'), findsOneWidget);
    await tester.tap(find.text('Keep playing'));
    await tester.pumpAndSettle();
    expect(c.snapshot.value!.status, RunStatus.running);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('End this era'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End era'));
    await tester.pumpAndSettle();
    expect(c.snapshot.value!.status, RunStatus.ended);
    expect(find.byType(PendingScreen), findsOneWidget);
  });

  testWidgets('banners show one at a time, a newer one of a kind replaces a queued one, and they time out', (
    tester,
  ) async {
    final (s, _) = await pumpGame(tester);
    final c = s.controller;
    c.advance(1);
    await tester.pump();
    final queue = BannerQueue();
    queue
      ..add(const BannerItem(kind: 'a', text: 'first'))
      ..add(const BannerItem(kind: 'b', text: 'second'))
      ..add(const BannerItem(kind: 'b', text: 'third'));
    expect(queue.current!.text, 'first');
    queue.dismiss();
    expect(queue.current!.text, 'third');
    queue.dispose();

    // A real event: the gene the player develops is reported when ready.
    c.submit(const BuyGene(GeneId('frost_lattice')));
    c.advance(25);
    await tester.pump();
    // Banners queue: earlier ones (a settled region) show first, 4 s each.
    var seen = false;
    for (var i = 0; i < 4 && !seen; i++) {
      seen = find.text('Frost Lattice is ready.').evaluate().isNotEmpty;
      if (!seen) {
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }
    expect(seen, isTrue);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Frost Lattice is ready.'), findsNothing);
  });

  testWidgets('reaching Complex life shows the stage moment for 3 s; the stage sheet lists what Society needs', (
    tester,
  ) async {
    final (s, _) = await pumpGame(tester);
    final c = s.controller;
    final st = debugStateOf(c.simulation!);
    for (final r in ['folded_ridges', 'chill_drift']) {
      st.playerSpecies.addPopulation(c.content.regionById[RegionId(r)]!, 200).reportedSize = 200;
    }
    c.advance(1);
    await tester.pump();
    expect(find.text('Complex life'), findsWidgets);
    expect(find.text('Tier 3 genes are open. The path to a society begins.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Tier 3 genes are open. The path to a society begins.'), findsNothing);

    await tester.tap(find.text('Complex life'));
    await tester.pumpAndSettle();
    expect(find.text('Next: Society'), findsOneWidget);
    expect(find.text('Intelligence 3 · you have 0'), findsOneWidget);
    expect(find.text('Cooperation 1 · you have 0'), findsOneWidget);
    expect(find.text('Tier 4 genes are open. Keep it together and knowledge will grow.'), findsOneWidget);
  });
}
