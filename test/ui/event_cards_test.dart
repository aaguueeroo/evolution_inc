import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';
import 'game_harness.dart';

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
    expect(find.textContaining('Expires in'), findsOneWidget);
    expect(c.clock.value.paused, isTrue);
    await tester.ensureVisible(find.text('Decline'));
    await tester.tap(find.text('Decline'));
    await settleFrames(tester);
    expect(c.snapshot.value!.offer, isNull);
    expect(c.clock.value.paused, isFalse);
    c.pause();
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
}
