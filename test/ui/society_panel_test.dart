import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/ui/play/game_strip.dart';
import 'package:evolution_inc/ui/play/society_tab.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';
import 'test_app.dart';

void main() {
  Future<SocietyView> society(WidgetTester tester, AppServices s, {required double cohesion, int spreadRegions = 0}) async {
    final c = s.controller;
    final st = debugStateOf(c.simulation!);
    st.playerSpecies.owned.addAll(const [
      GeneId('spark_nodes'),
      GeneId('echo_loops'),
      GeneId('thought_web'),
      GeneId('kin_bonds'),
      GeneId('signal_glow'),
    ]);
    for (final r in s.content.regions.take(spreadRegions)) {
      if (st.playerSpecies.populationIn(r.id) == null) {
        st.playerSpecies.addPopulation(r, 50)
          ..reportedSize = 50
          ..settled = true;
      }
    }
    st
      ..stage = Stage.society
      ..society = SocietyState(status: SocietyStatus.active, cohesion: cohesion, knowledge: 200);
    c.advance(1);
    await tester.pump();
    await tester.tap(find.byType(StageChip));
    await tester.pumpAndSettle();
    return c.snapshot.value!.society!;
  }

  testWidgets('the terms add up to the target, and the tip names the largest loss', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester);
    final v = await society(tester, s, cohesion: 0.7, spreadRegions: 7);
    final sum = v.cohesionTerms.fold(0.0, (a, t) => a + t.value);
    expect(v.cohesionTarget, closeTo(sum.clamp(0, 1), 1e-12));
    expect(find.text('Holding together'), findsOneWidget);
    expect(find.text('Base'), findsOneWidget);
    expect(find.textContaining('Spread over'), findsOneWidget);
    final loss = largestLoss(v);
    expect(loss, isNotNull);
    await scrollTo(tester, find.textContaining('the most cohesion'));
    expect(
      find.text(loss == CohesionTermKind.spread
          ? 'Living in so many regions costs the most cohesion. Cooperation and Communication make up for it.'
          : 'Hunger costs the most cohesion now. Efficiency or Cooperation eases it.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  test('a cause that rounds to 0.00 has no line, and hunger no advice unless it lowers cohesion (QA 6)', () {
    SocietyView view(double hunger) => SocietyView(
          status: SocietyStatus.active,
          cohesion: 0.6,
          cohesionTarget: 0.6,
          cohesionNeeded: 0.5,
          cohesionTerms: [
            const CohesionTerm(CohesionTermKind.base, 0.6),
            CohesionTerm(CohesionTermKind.hunger, hunger),
            const CohesionTerm(CohesionTermKind.spread, 0, 2),
          ],
          knowledge: 0,
          knowledgePerTick: 1,
          knowledgeMax: 1000,
        );
    expect([for (final t in visibleTerms(view(-0.004))) t.kind], [CohesionTermKind.base]);
    expect(largestLoss(view(-0.004)), isNull);
    expect([for (final t in visibleTerms(view(-0.06))) t.kind], [CohesionTermKind.base, CohesionTermKind.hunger]);
    expect(largestLoss(view(-0.06)), CohesionTermKind.hunger);
  });

  testWidgets('below C_MIN the society is falling apart and knowledge shows Stopped', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester);
    final v = await society(tester, s, cohesion: 0.1);
    expect(v.cohesion, lessThan(v.cohesionNeeded));
    expect(find.text('Falling apart'), findsOneWidget);
    expect(find.text('Stopped: cohesion is too low'), findsOneWidget);
    handle.dispose();
  });
}
