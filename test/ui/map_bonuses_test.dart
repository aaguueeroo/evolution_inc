import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/game/world_map_game.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/ui/play/world_panel.dart';
import 'package:flame/game.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';

/// The bonuses on the map (08 §4.8), from the tap to the points.
void main() {
  const basin = RegionId('brimming_basin'), crown = RegionId('pale_crown');

  /// Leaves a bonus on [region], as the simulation does.
  Future<void> leaveBonus(WidgetTester tester, AppServices s, RegionId region, {double ep = 5, PickupKind kind = PickupKind.naturalSelection}) async {
    final c = s.controller, sim = c.simulation!;
    debugStateOf(sim).player.addPickup(kind, region, ep, tick: sim.snapshot.tick, ttlTicks: sim.content.balance.pickupTtlTicks);
    c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
    await tester.pump(const Duration(milliseconds: 16));
  }

  WorldMapGame gameOf(WidgetTester tester) =>
      tester.widget<GameWidget<WorldMapGame>>(find.byWidgetPredicate((w) => w is GameWidget<WorldMapGame>)).game!;
  Offset at(WidgetTester tester, RegionId region) => gameOf(tester).pickupSpot(region);

  testWidgets('a tap takes a bonus, paused too, and nothing else: not its land, not a zoom, not the open panel', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller, map = s.map;
    await leaveBonus(tester, s, crown);
    await tester.tap(find.text('World'));
    await settleFrames(tester);
    expect(find.byType(WorldPanel), findsOneWidget);
    final ep = c.snapshot.value!.ep;

    // The edge of its touch area: the land is under it.
    final spot = at(tester, crown) + const Offset(20, 20);
    expect(gameOf(tester).landAt(spot), crown);
    // A drag that starts on it moves the map and takes nothing.
    await tester.dragFrom(spot, const Offset(15, 40));
    await settleFrames(tester);
    expect(c.snapshot.value!.pickups, hasLength(1));

    final events = <SimEvent>[];
    addTearDown(c.events.listen(events.add).cancel);
    for (var i = 0; i < 3; i++) {
      await tester.tapAt(at(tester, crown));
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(events, [isA<PickupCollected>()], reason: 'taken once, and nothing refused');
    expect(c.snapshot.value!.ep, ep + 5);
    expect(c.clock.value.paused, isTrue);
    expect(find.text('+5'), findsOneWidget, reason: 'the strip says so');
    expect((map.selected.value, map.zoom.value), (null, 1));
    expect(find.byType(WorldPanel), findsOneWidget);

    // Gone, the same place is its land again.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(at(tester, crown));
    await settleFrames(tester);
    expect(map.selected.value, crown);
    expect(find.byType(WorldPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bonus under the news can be taken; the rest of the line still dismisses it', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    const terraces = RegionId('cinder_terraces');
    await leaveBonus(tester, s, terraces);
    s.controller.debugPublish(const [RegionSettled(crown, SpeciesId.player, firstTimeForPlayer: true)]);
    await settleFrames(tester);
    final news = find.byType(NewsLine);
    expect(tester.getRect(news).contains(at(tester, terraces)), isTrue);
    await tester.tapAt(at(tester, terraces));
    await settleFrames(tester);
    expect(s.controller.snapshot.value!.pickups, isEmpty);
    expect(news, findsOneWidget);
    await tester.tap(news);
    await settleFrames(tester);
    expect(news, findsNothing);
  });

  testWidgets('the first bonus ever shows its tip until it is gone, and no other does', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    String? tip() => gameOf(tester).look.pickups.tip;
    await leaveBonus(tester, s, crown);
    expect(tip(), 'Tap to collect');
    await tester.tapAt(at(tester, crown));
    await tester.pump();
    expect(tip(), isNull);
    await settleFrames(tester);
    expect(s.settings.value.hintsSeen, isNotEmpty, reason: 'kept for the next eras');
  });

  testWidgets('with motion, a bonus comes, fades or pays itself, and then the paused map rests', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played.copyWith(reduceMotion: ReduceMotionSetting.off));
    final c = s.controller;
    await leaveBonus(tester, s, crown);
    await leaveBonus(tester, s, basin, kind: PickupKind.newRegion);
    for (var i = 0; i < c.content.balance.pickupTtlTicks + 1; i++) {
      c.advance(1);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(c.snapshot.value!.pickups.where((p) => p.region == crown), isEmpty);
    expect(find.textContaining(RegExp(r'^\+\d')), findsOneWidget, reason: 'the new region paid');
    for (var i = 0; i < 3; i++) {
      await settleFrames(tester);
    }
    expect(gameOf(tester).paused, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears a bonus once, finds it after its land, takes it and hears what it gave', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester, settings: played);
    await leaveBonus(tester, s, crown);
    await leaveBonus(tester, s, basin, ep: 1, kind: PickupKind.newRegion);
    final bonus = find.bySemanticsLabel('Bonus in Pale Crown, 5 Evolution Points');
    expect(find.bySemanticsLabel('New region bonus in Brimming Basin, 1 Evolution Point'), findsOneWidget);
    expect(tester.getSemantics(bonus), isSemantics(isButton: true, isLiveRegion: true, hasTapAction: true));
    double order(Finder f) => (tester.getSemantics(f).sortKey! as OrdinalSortKey).order;
    final land = order(find.bySemanticsLabel(RegExp('^Pale Crown, '))), next = order(find.bySemanticsLabel(RegExp('^Chill Drift, ')));
    expect(order(bonus), allOf(greaterThan(land), lessThan(next)));

    tester.semantics.tap(find.semantics.byLabel('Bonus in Pale Crown, 5 Evolution Points'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(bonus, findsNothing);
    expect(tester.getSemantics(find.bySemanticsLabel('5 Evolution Points collected')), isSemantics(isLiveRegion: true));
    await settleFrames(tester);
    expect(find.bySemanticsLabel('5 Evolution Points collected'), findsNothing);
    handle.dispose();
  });
}
