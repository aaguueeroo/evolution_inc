// A species that collapses: the news, and what can be done about it.

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/species_panel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';

void main() {
  testWidgets('a famine is news, and its tap leads to a gene that answers it', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller, perEpoch = s.content.balance.ticksPerEpoch;
    c.advance(perEpoch * 2);
    await tester.pumpAndSettle();
    expect(find.textContaining('shrinking'), findsNothing);
    // Far more than the land can feed.
    debugStateOf(c.simulation!).playerSpecies.populations.first.size *= 40;
    c
      ..submit(const DropGene(Traits.communication)) // a rejected command republishes the snapshot
      ..advance(perEpoch + 1);
    // After the new stage's moment and the news before it.
    for (var i = 0; i < 30 && find.textContaining('shrinking').evaluate().isEmpty; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Your species is shrinking, mostly from hunger'), findsOneWidget);

    await tester.tap(find.text('Your species is shrinking, mostly from hunger'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byType(SpeciesPanel), matching: find.text('What hurts it')), findsOneWidget);
    expect(find.textContaining(RegExp(r'^[\d.]+[kM]? fewer than an epoch ago, mostly from hunger\.$')), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(DeclineHelp), matching: find.text('Slow Burn')));
    await tester.pumpAndSettle();
    expect(tester.widget<GenePane>(find.byType(GenePane)).id, const GeneId('slow_burn'));
  });
}
