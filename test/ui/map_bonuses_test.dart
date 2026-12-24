import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/theme/map_tokens.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:evolution_inc/ui/play/world_panel.dart';
import 'package:evolution_inc/ui/screens/genes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

/// The bonuses on the map (08 §4.8), from the tap to the points.
void main() {
  const basin = RegionId('brimming_basin'), crown = RegionId('pale_crown'), terraces = RegionId('cinder_terraces');

  testWidgets('a game opened again with a bonus on its map', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    await leaveBonus(tester, s, const RegionId('brimming_basin'));
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('open'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await settleFrames(tester);
    expect(find.bySemanticsLabel(RegExp('Brimming Basin')), findsWidgets);
  });

  testWidgets('a tap takes a bonus, paused too, and nothing else: not its land, not a zoom, not the open panel', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller, map = s.map;
    await leaveBonus(tester, s, crown);
    await tester.tap(find.text('World'));
    await settleFrames(tester);
    expect(find.byType(WorldPanel), findsOneWidget);
    final ep = c.snapshot.value!.ep;

    // The edge of its touch area: the land is under it.
    final spot = bonusAt(tester, crown) + const Offset(20, 20);
    expect(gameOf(tester).landAt(spot), crown);
    // A drag that starts on it moves the map and takes nothing.
    await tester.dragFrom(spot, const Offset(15, 40));
    await settleFrames(tester);
    expect(c.snapshot.value!.pickups, hasLength(1));

    final events = <SimEvent>[];
    addTearDown(c.events.listen(events.add).cancel);
    for (var i = 0; i < 3; i++) {
      await touchAt(tester, bonusAt(tester, crown));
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
    await touchAt(tester, bonusAt(tester, crown));
    await settleFrames(tester);
    expect(map.selected.value, crown);
    expect(find.byType(WorldPanel), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a bonus under the news can be taken; the rest of the line still dismisses it', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    await leaveBonus(tester, s, terraces);
    // At zoom 1 none is there; closer in, the map can be dragged under it.
    s.map.moveCamera(const ZoomIn());
    await settleFrames(tester);
    gameOf(tester).driver
      ..hold()
      ..pull(const Offset(300, 150), const Offset(333, 345) - bonusAt(tester, terraces), 1)
      ..release(Offset.zero);
    await settleFrames(tester);
    s.controller.debugPublish(const [RegionSettled(crown, SpeciesId.player, firstTimeForPlayer: true)]);
    await settleFrames(tester);
    final news = find.byType(NewsLine);
    expect(tester.getRect(news).contains(bonusAt(tester, terraces)), isTrue);
    await touchAt(tester, bonusAt(tester, terraces));
    await settleFrames(tester);
    expect(s.controller.snapshot.value!.pickups, isEmpty);
    expect(news, findsOneWidget);
    await tester.tap(news);
    await settleFrames(tester);
    expect(news, findsNothing);
  });

  for (final (size, insets) in [
    (smallPhone, EdgeInsets.zero),
    (const Size(844, 390), const EdgeInsets.only(left: 47, bottom: 21)),
    (largePhone, const EdgeInsets.only(left: 59, bottom: 21)),
  ]) {
    for (final (language, scale) in [('en', 1.0), ('es', 1.0), ('en', 1.3), ('es', 1.3)]) {
      testWidgets('no land\'s bonus is under the longest news, ${size.width.round()}×${size.height.round()}, $language at ${(scale * 100).round()}%',
          (tester) async {
        final (s, _) = await pumpGame(tester, settings: played, size: size, insets: insets, language: language, textScale: scale);
        s.controller.debugPublish([
          scale == 1
              ? const CommandRejected(DropGene(Traits.communication), RejectionReason.requiredBy, 'quiet_metabolism')
              : const RegionLost(terraces, SpeciesId.player, [Cause(CauseKind.predation, -1, 'cinder_stalkers')]),
        ]);
        await settleFrames(tester);
        final line = tester.getRect(find.descendant(of: find.byType(NewsLine), matching: find.byType(Container)));
        expect(line.height, greaterThan(40), reason: 'two lines');
        for (final land in gameOf(tester).atlas.lands) {
          final ring = Rect.fromCircle(center: bonusAt(tester, land.id), radius: MapSize.pickupRing);
          expect(ring.overlaps(line), isFalse, reason: '${land.id.value}: $ring under $line');
        }
      });
    }
  }

  testWidgets('the first bonus ever shows its tip until it is gone, and no other does', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    String? tip() => gameOf(tester).look.pickups.tip;
    await leaveBonus(tester, s, crown);
    expect(tip(), 'Tap to collect');
    await touchAt(tester, bonusAt(tester, crown));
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
    List<String> heard() => [for (final a in tester.takeAnnouncements()) a.message];
    expect(heard(), ['Bonus in Pale Crown, 5 Evolution Points', 'New region bonus in Brimming Basin, 1 Evolution Point']);
    // Back from a full-screen page the bonuses are still there, and not news.
    await tester.tap(find.byType(GenesButton));
    await settleFrames(tester);
    expect(find.byType(GenesScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settleFrames(tester);
    expect(find.byType(GenesScreen), findsNothing);
    expect(heard(), isEmpty);
    final bonus = find.bySemanticsLabel('Bonus in Pale Crown, 5 Evolution Points');
    expect(find.bySemanticsLabel('New region bonus in Brimming Basin, 1 Evolution Point'), findsOneWidget);
    expect(tester.getSemantics(bonus), isSemantics(isButton: true, isLiveRegion: false, hasTapAction: true));
    double order(Finder f) => (tester.getSemantics(f).sortKey! as OrdinalSortKey).order;
    final land = order(find.bySemanticsLabel(RegExp('^Pale Crown, '))), next = order(find.bySemanticsLabel(RegExp('^Chill Drift, ')));
    expect(order(bonus), allOf(greaterThan(land), lessThan(next)));

    tester.semantics.tap(find.semantics.byLabel('Bonus in Pale Crown, 5 Evolution Points'));
    await tester.pump(const Duration(milliseconds: 16));
    expect(bonus, findsNothing);
    expect(heard(), ['5 Evolution Points collected']);
    handle.dispose();
  });

  testWidgets('where the platform takes no announcements (Android), a note says a bonus came, and goes', (tester) async {
    final handle = tester.ensureSemantics();
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(supportsAnnounce: false);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (s, _) = await pumpGame(tester, settings: played);
    await leaveBonus(tester, s, crown);
    final notes = find.semantics.byPredicate((n) => n.flagsCollection.isLiveRegion && n.label.startsWith('Bonus in Pale Crown'));
    expect(notes, findsOne);
    await settleFrames(tester);
    expect(notes, findsNothing);
    expect(tester.takeAnnouncements(), isEmpty);
    handle.dispose();
  });
}
