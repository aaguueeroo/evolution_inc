import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/play/region_panel.dart';
import 'package:evolution_inc/ui/play/world_panel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

/// The player's fingers on the map of the real game screen (08 §3): what opens
/// or moves over the map must not take what they meant.
void main() {
  const crown = RegionId('pale_crown');
  const frame = Duration(milliseconds: 16);

  for (final motion in [ReduceMotionSetting.off, ReduceMotionSetting.on]) {
    testWidgets('a double tap zooms to its point on every land, reduce motion ${motion.name}', (tester) async {
      final (s, _) = await pumpGame(tester, settings: played.copyWith(reduceMotion: motion));
      final map = s.map, game = gameOf(tester);
      // From the first finger's leaving to the second one's landing.
      for (final (wait, held) in [(60, 0), (150, 60), (280, 120)]) {
        for (final land in game.atlas.lands) {
          final reason = '${land.id.value}, $wait ms';
          final point = land.geometry.label, at = game.driver.camera.toScreen(point);
          await touchAt(tester, at);
          expect(map.selected.value, land.id, reason: reason);
          await tester.pump(frame);
          await tester.pump(Duration(milliseconds: wait - 16));
          await touchAt(tester, at, held: Duration(milliseconds: held));
          await settleFrames(tester);
          expect((map.zoom.value, map.selected.value), (2, land.id), reason: reason);
          expect(tester.widget<RegionPanel>(find.byType(RegionPanel)).region, land.id, reason: reason);
          expect(game.driver.frame!.free.contains(game.driver.camera.toScreen(point)), isTrue, reason: reason);
          map
            ..tapSea()
            ..moveCamera(const ShowWholeWorld());
          await settleFrames(tester);
        }
      }
    });
  }

  testWidgets('what opens under a finger takes its touches once a second tap can no longer come, and elsewhere at once', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final map = s.map, game = gameOf(tester);
    Offset place(String land) => game.driver.camera.toScreen(game.atlas.byId[RegionId(land)]!.geometry.label);
    // The panel's close button, far from the finger.
    await touchAt(tester, place('chill_drift'));
    await tester.pump(frame);
    await tester.tap(find.descendant(of: find.byType(RegionPanel), matching: find.byTooltip('Close')));
    expect(map.selected.value, isNull);
    await settleFrames(tester);
    // The place of the finger itself, later: the map under it hears nothing.
    final at = place('chill_drift');
    await touchAt(tester, at);
    await settleFrames(tester);
    final taps = map.taps.value;
    await touchAt(tester, at);
    await settleFrames(tester);
    expect((map.taps.value, map.zoom.value), (taps, 1));
  });

  testWidgets('two fingers down and up are no tap: not on the map, not on a bonus', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    await leaveBonus(tester, s, crown);
    await tester.tap(find.text('World'));
    await settleFrames(tester);
    final bonus = bonusAt(tester, crown);
    var pointer = 10;
    for (final (one, two) in [(const Offset(4, 70), const Offset(60, 70)), (bonus, bonus + const Offset(60, 0))]) {
      for (final firstLeavesFirst in [true, false]) {
        final a = await tester.startGesture(one, pointer: pointer++), b = await tester.startGesture(two, pointer: pointer++);
        await tester.pump(frame);
        await (firstLeavesFirst ? a : b).up();
        await (firstLeavesFirst ? b : a).up();
        await settleFrames(tester);
        expect(find.byType(WorldPanel), findsOneWidget);
        expect(s.map.selected.value, isNull);
        expect(s.controller.snapshot.value!.pickups, hasLength(1));
      }
    }
    // One finger still is one.
    await touchAt(tester, bonus);
    expect(s.controller.snapshot.value!.pickups, isEmpty);
  });

  testWidgets('a bonus that ends under the finger, or just before it, opens nothing', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    await leaveBonus(tester, s, crown);
    final at = bonusAt(tester, crown);
    while (c.snapshot.value!.pickups.first.ticksLeft > 1) {
      c.advance(1);
    }
    await tester.pump(frame);
    final finger = await tester.startGesture(at);
    c.advance(1);
    expect(c.snapshot.value!.pickups.where((p) => p.region == crown), isEmpty);
    await tester.pump(frame);
    await finger.up();
    expect(s.map.selected.value, isNull);
    await tester.pump(const Duration(milliseconds: 100));
    await touchAt(tester, at);
    expect(s.map.selected.value, isNull, reason: 'it still fades');
    await settleFrames(tester);
    await touchAt(tester, at);
    expect(s.map.selected.value, crown);
  });
}
