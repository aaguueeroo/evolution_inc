import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

void main() {
  testWidgets('a tap opens the region panel; your own «Why?» is open, with causes that add up to the change', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    s.controller.advance(30);
    await tester.pump();
    await tester.tap(find.text('Brimming Basin'));
    await tester.pumpAndSettle();
    expect(s.map.selected.value, const RegionId('brimming_basin'));
    expect(find.text('Brimming Basin'), findsWidgets);
    expect(find.text('Food 5'), findsWidgets);
    final p = s.controller.snapshot.value!.regions
        .firstWhere((r) => r.id == const RegionId('brimming_basin'))
        .populations
        .firstWhere((x) => x.species == SpeciesId.player);
    final sum = p.lastTick.fold(0.0, (a, c) => a + c.amount);
    expect(sum, closeTo(p.size - p.sizeLastTick, 1e-9));
    expect(find.text('Births'), findsOneWidget);
    await scrollTo(tester, find.textContaining('of the food it needs'));
    expect(find.textContaining('Suits the climate: '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a region under a warned event shows the warning at the top; a route swaps the panel', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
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

    await scrollTo(tester, find.text('Cinder Terraces').last);
    await tester.tap(find.text('Cinder Terraces').last);
    await tester.pumpAndSettle();
    expect(s.map.selected.value, const RegionId('cinder_terraces'));
    expect(find.text('No life of yours here.'), findsOneWidget);
  });
}
