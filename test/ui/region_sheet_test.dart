import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';

void main() {
  testWidgets('a tap opens the region sheet; «Why?» shows causes that add up to the change', (tester) async {
    final (s, _) = await pumpGame(tester);
    s.controller.advance(30);
    await tester.pump();
    await tester.tap(find.text('Brimming Basin'));
    await tester.pumpAndSettle();
    expect(s.map.selected.value, const RegionId('brimming_basin'));
    expect(find.text('Brimming Basin'), findsWidgets);
    expect(find.text('Food 5'), findsWidgets);

    // Open to full, then the player's «Why?».
    await tester.drag(find.text('Who lives here'), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Why?').first);
    await tester.pumpAndSettle();
    final p = s.controller.snapshot.value!.regions
        .firstWhere((r) => r.id == const RegionId('brimming_basin'))
        .populations
        .firstWhere((x) => x.species == SpeciesId.player);
    final sum = p.lastTick.fold(0.0, (a, c) => a + c.amount);
    expect(sum, closeTo(p.size - p.sizeLastTick, 1e-9));
    expect(find.text('Births'), findsOneWidget);
    expect(find.textContaining('Fit '), findsOneWidget);
    expect(find.textContaining('Food received:'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a region under a warned event shows the warning at the top; routes move the sheet', (tester) async {
    final (s, _) = await pumpGame(tester);
    final c = s.controller;
    debugStateOf(c.simulation!).events.add(EventInstance(
      id: 50,
      def: c.content.eventById[const EventId('drought')]!,
      target: const EventTargetRef.region(RegionId('glare_flats')),
      startEpoch: 1,
      phase: EventPhase.warned,
    ));
    c.submit(const DropGene(Traits.communication)); // republish
    await tester.pump();
    await tester.tap(find.text('Glare Flats'));
    await tester.pumpAndSettle();
    expect(find.text('Drought next epoch'), findsWidgets);

    await tester.drag(find.text('Drought next epoch').first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cinder Terraces').last);
    await tester.pumpAndSettle();
    expect(s.map.selected.value, const RegionId('cinder_terraces'));
    expect(find.text('No life of yours here.'), findsOneWidget);
  });
}
