import 'dart:ui' show Tristate;

import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/region_panel.dart';
import 'package:evolution_inc/ui/screens/genes_screen.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';

/// A screen reader's double tap reaches every control (08 §7.3).
void main() {
  Future<void> activate(WidgetTester tester, Pattern label) async {
    tester.semantics.tap(find.semantics.byLabel(label).first);
    await settleFrames(tester);
  }

  /// Everything announced as a button that can be used now does something.
  void everyButtonActs(WidgetTester tester, String where) {
    final idle = <String>[];
    bool visit(SemanticsNode node) {
      final data = node.getSemanticsData();
      final flags = data.flagsCollection;
      if (flags.isButton && flags.isEnabled != Tristate.isFalse && !data.hasAction(SemanticsAction.tap)) idle.add(data.label);
      node.visitChildren(visit);
      return true;
    }

    visit(tester.binding.rootPipelineOwner.semanticsOwner?.rootSemanticsNode ??
        tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!);
    expect(idle, isEmpty, reason: where);
  }

  testWidgets('every control of the game screen, its panels and Genes answers a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester, settings: played);
    final c = s.controller;
    c.advance(3);
    debugStateOf(c.simulation!).events.add(EventInstance(
          id: 900,
          def: s.content.eventById[const EventId('long_winter')]!,
          target: const EventTargetRef.world(),
          startEpoch: 0,
          phase: EventPhase.active,
        ));
    c.submit(const DropGene(Traits.communication)); // rejected: only a new snapshot
    await tester.pump();
    everyButtonActs(tester, 'the game screen');

    await activate(tester, RegExp(r'^Speed, 2×'));
    expect(c.clock.value, const ClockState(paused: false, speed: 2));
    await activate(tester, 'Pause');
    expect(c.clock.value.paused, isTrue);

    await activate(tester, RegExp('^Brimming Basin, '));
    everyButtonActs(tester, 'the region panel');
    await activate(tester, RegExp('^Route from Brimming Basin to '));
    expect(s.map.selected.value, isNot(const RegionId('brimming_basin')));
    expect(find.byType(RegionPanel), findsOneWidget);

    await activate(tester, 'Stage, Cells');
    for (final tab in ['Society', 'Log', 'Stage']) {
      await activate(tester, RegExp('^$tab(,|\$)'));
      everyButtonActs(tester, tab);
    }
    await activate(tester, RegExp('Evolution Points, plus'));
    everyButtonActs(tester, 'the species panel');

    await activate(tester, RegExp('^Genes'));
    expect(find.byType(GenesScreen), findsOneWidget);
    await activate(tester, RegExp('^Frost Lattice, '));
    expect(find.descendant(of: find.byType(GenePane), matching: find.text('Frost Lattice')), findsOneWidget);
    everyButtonActs(tester, 'Genes');
    await activate(tester, 'Mind');
    expect(find.text('Spark Nodes'), findsOneWidget);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
