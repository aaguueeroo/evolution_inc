// A species that collapses: the news, and what can be done about it.

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/news.dart';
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

  test('it goes before the rest of the news, and is gone once it is not so', () {
    var falls = true;
    NewsItem item(String kind) => NewsItem(kind: kind, text: kind);
    final decline = NewsItem(kind: 'decline', text: 'decline', rank: NewsRank.urgent, stands: () => falls);
    final queue = NewsQueue()..held = true;
    addTearDown(queue.dispose);
    queue
      ..add(item('a'))
      ..add(item('b'))
      ..add(decline)
      ..held = false;
    expect(queue.current!.kind, 'decline');
    falls = false;
    queue.refresh();
    expect(queue.current!.kind, 'a');
    queue
      ..add(decline)
      ..dismiss();
    expect(queue.current!.kind, 'b');
    falls = true;
    queue
      ..add(item('c'))
      ..add(decline);
    expect(queue.current!.kind, 'decline', reason: 'before the one showing');
    queue.dismiss();
    expect(queue.current!.kind, 'b');
    queue.dismiss();
    expect(queue.current!.kind, 'c');
    queue.dismiss();
    expect(queue.current, isNull);
  });

  testWidgets('a fall that ends takes its news along', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller, perEpoch = s.content.balance.ticksPerEpoch;
    c.advance(perEpoch * 2);
    final life = debugStateOf(c.simulation!).playerSpecies.populations.first;
    life.size *= 40;
    c
      ..submit(const DropGene(Traits.communication))
      ..advance(perEpoch + 1);
    expect(c.decline.current, isNotNull);
    final queue = tester.widget<NewsArea>(find.byType(NewsArea)).queue..held = true;
    c.advance(perEpoch - 1);
    life.size *= 100; // it recovers, just before the epoch ends
    c
      ..submit(const DropGene(Traits.communication))
      ..advance(1);
    await tester.pump();
    expect(c.decline.current, isNull);
    queue.held = false;
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('shrinking'), findsNothing);
    }
  });
}
