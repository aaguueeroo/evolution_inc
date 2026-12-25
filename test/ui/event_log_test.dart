import 'dart:convert';

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/names.dart';
import 'package:evolution_inc/ui/play/log_tab.dart';
import 'package:evolution_inc/ui/play/map_chrome.dart';
import 'package:evolution_inc/ui/screens/game_screen.dart';
import 'package:flutter/widgets.dart' show Scrollable, Text;
import 'package:flutter_test/flutter_test.dart';

import 'game_harness.dart';

/// The region an event is about, if any.
RegionId? regionOf(SimEvent e) => switch (e) {
      LifePlaced(:final region) ||
      PopulationChanged(:final region) ||
      RegionSettled(:final region) ||
      RegionLost(:final region) ||
      RivalArrived(:final region) =>
        region,
      ConditionsChanged(:final region) => region,
      EventWarned(:final target) || EventStarted(:final target) || EventEnded(:final target) => target.region,
      _ => null,
    };

/// The World panel, on its Log tab.
Future<void> openLog(WidgetTester tester) async {
  await tester.tap(find.text('World'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Log'));
  await tester.pumpAndSettle();
}

void main() {
  /// Adds [events] to the run's log one tick after the newest line, and
  /// publishes a snapshot that has them.
  Future<void> addLines(WidgetTester tester, AppServices s, List<SimEvent> events) async {
    final st = debugStateOf(s.controller.simulation!);
    final tick = st.tick;
    st.log.addAll([for (final e in events) LogEntry(tick, e)]);
    s.controller.advance(1);
    await tester.pump();
  }

  List<SimEvent> regionalLines(AppServices s) {
    final r = [for (final r in s.content.regions) r.id];
    final rival = s.content.rivals.first.id;
    final rivalSpecies = SpeciesId(rival.value);
    const drought = EventId('drought');
    return [
      LifePlaced(r[0], 20),
      PopulationChanged(r[0], SpeciesId.player, 50, 80, const [Cause(CauseKind.births, 40), Cause(CauseKind.hunger, -10)]),
      RegionSettled(r[1], SpeciesId.player, firstTimeForPlayer: true),
      RegionSettled(r[2], SpeciesId.player, firstTimeForPlayer: false),
      RegionSettled(r[3], rivalSpecies, firstTimeForPlayer: false),
      RegionLost(r[1], SpeciesId.player, const [Cause(CauseKind.hunger, -5)]),
      RegionLost(r[3], rivalSpecies, const []),
      EventWarned(1, drought, EventTargetRef.region(r[2]), 3),
      EventStarted(1, drought, EventTargetRef.region(r[2])),
      EventEnded(1, drought, EventTargetRef.region(r[2])),
      RivalArrived(rival, r[4]),
      ConditionsChanged(r[5], Dial.temperature, 0, 1, const Cause(CauseKind.climateShift, 1)),
      ConditionsChanged(r[6], Dial.food, 3, 2, const Cause(CauseKind.climateShift, -1)),
    ];
  }

  testWidgets('every regional line names its region, and tapping it opens that region', (tester) async {
    final (s, _) = await pumpGame(tester);
    final lines = regionalLines(s);
    await addLines(tester, s, lines);
    final context = tester.element(find.byType(GameScreen));
    final names = Names(context);
    for (final e in lines) {
      final region = regionOf(e)!;
      final item = logItem(context, e);
      expect(item.text, contains(names.region(region)), reason: e.type);
      expect(item.region, region, reason: e.type);
    }
    final r0 = s.content.regions.first.id;
    expect(logItem(context, PopulationChanged(r0, SpeciesId.player, 80, 40, const [Cause(CauseKind.hunger, -40)])).warning, isTrue,
        reason: 'halved');
    expect(logItem(context, PopulationChanged(r0, SpeciesId.player, 80, 41, const [Cause(CauseKind.hunger, -39)])).warning, isFalse);

    // A fall names its losses, not the births that nearly made up for them.
    final fell = logItem(
      context,
      PopulationChanged(r0, SpeciesId.player, 100, 90, const [
        Cause(CauseKind.births, 700),
        Cause(CauseKind.hunger, -500),
        Cause(CauseKind.natural, -150),
        Cause(CauseKind.cold, -60),
      ]),
    );
    expect(fell.detail, startsWith('Hunger −'));
    expect(fell.detail, contains('Old age −'));
    expect(fell.detail, isNot(contains('Births')));

    // An event that kills is always one of them.
    final hail = logItem(
      context,
      PopulationChanged(r0, SpeciesId.player, 100, 60, const [
        Cause(CauseKind.hunger, -50),
        Cause(CauseKind.natural, -40),
        Cause(CauseKind.event, -30, 'burning_hail'),
      ]),
    );
    expect(hail.detail, allOf(startsWith('Hunger −'), contains('Burning Hail −'), isNot(contains('Old age'))));

    // A route's event names the route; a cause inside a sentence is lower case.
    final route = s.content.routes.first;
    final flood = logItem(context, EventWarned(2, const EventId('great_flood'), EventTargetRef.route(route.id), 4));
    expect(flood.text, contains('${names.region(route.a)}–${names.region(route.b)}'));
    expect(logItem(context, RegionLost(r0, SpeciesId.player, const [Cause(CauseKind.dwindled, -3)])).text, endsWith(': too few to last.'));

    await openLog(tester);
    expect(find.text('Epoch 1'), findsWidgets);
    final arrived = logItem(context, lines.whereType<RivalArrived>().single);
    final tile = find.text(arrived.text);
    await tester.scrollUntilVisible(tile, 100, scrollable: find.byType(Scrollable).last);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(find.text(arrived.text), findsNothing, reason: 'the Log closed');
    expect(s.map.selected.value, arrived.region);
    expect(find.text(names.region(arrived.region!)), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in played eras, every line about a region names it', (tester) async {
    await pumpGame(tester);
    final context = tester.element(find.byType(GameScreen));
    final content = AppScope.read(context).content;
    final names = Names(context);
    for (final origin in content.origins) {
      final sim = Simulation.newRun(content, NewRunParams(origin: origin.id, seed: 3));
      sim.submit(PlaceLife(sim.snapshot.startRegions.first.region));
      while (sim.snapshot.status == RunStatus.running) {
        sim.step();
      }
      final visible = visibleLog(sim.snapshot.log, content);
      expect(visible.length, greaterThan(20));
      for (final l in visible) {
        final region = regionOf(l.event);
        final item = logItem(context, l.event);
        expect(item.text, isNot(l.event.type), reason: 'every shown event has a line');
        if (region == null) continue;
        expect(item.text, contains(names.region(region)), reason: '${origin.id.value} ${l.event.type}');
        expect(item.region, region);
      }
    }
  });

  testWidgets('an event that happens at once and stays is not told to be over', (tester) async {
    final (s, _) = await pumpGame(tester, settings: played);
    final names = Names(tester.element(find.byType(GameScreen)));
    const all = EventTargetRef.world();
    for (final event in s.content.events) {
      final began = EventStarted(1, event.id, all), over = EventEnded(1, event.id, all);
      final lasts = event.durationEpochs > 0;
      expect(
        [for (final l in visibleLog([LogLine(9, began), LogLine(9, over)], s.content)) l.event],
        [began, if (lasts) over],
        reason: event.id.value,
      );
      s.controller.debugPublish([over]);
      await tester.pump();
      expect(find.text(names.eventEnded(event.id, '')), lasts ? findsOneWidget : findsNothing);
      await tester.pumpAndSettle(AppMotion.banner);
    }
  });

  testWidgets('after a resume, the log shows the same entries as before quitting', (tester) async {
    await pumpGame(tester);
    final context = tester.element(find.byType(GameScreen));
    final content = AppScope.read(context).content;
    final sim = Simulation.newRun(content, NewRunParams(origin: const OriginId('earth'), seed: 11));
    sim.submit(PlaceLife(sim.snapshot.startRegions.first.region));
    for (var t = 0; t < content.balance.ticksPerEpoch * 10; t++) {
      sim.step();
    }
    final save = jsonDecode(jsonEncode(sim.toSave())) as Map<String, Object?>;
    final resumed = Simulation.fromSave(content, save);
    List<(int, String)> entries(Simulation x) => [for (final l in x.snapshot.log) (l.tick, jsonEncode(l.event.toJson()))];
    List<String> texts(Simulation x) => [for (final l in visibleLog(x.snapshot.log, content)) logItem(context, l.event).text];
    expect(entries(resumed), entries(sim));
    expect(texts(resumed), texts(sim));
    expect(texts(sim), isNotEmpty);
  });

  testWidgets('World has a dot while a line is unseen, never a number; the reader hears how many', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, _) = await pumpGame(tester);
    final r = s.content.regions.first.id;
    void has({required bool dot}) {
      final world = find.widgetWithText(CornerButton, 'World');
      expect(tester.widget<CornerButton>(world).badge, dot ? '' : null);
      expect(find.descendant(of: world, matching: find.byType(Text)), findsOneWidget, reason: 'only its name');
    }

    await addLines(tester, s, [for (var i = 0; i < 3; i++) EventStarted(i, const EventId('drought'), EventTargetRef.region(r))]);
    final mark = LogMark.of(visibleLog(const [], s.content));
    final expected = mark.unseen(visibleLog(s.controller.snapshot.value!.log, s.content)) - 1; // LifePlaced was there on opening
    expect(expected, greaterThanOrEqualTo(3));
    has(dot: true);
    expect(find.bySemanticsLabel(RegExp('^World, $expected new log entries')), findsOneWidget);

    await addLines(tester, s, [for (var i = 0; i < 10; i++) EventEnded(i, const EventId('drought'), EventTargetRef.region(r))]);
    has(dot: true);

    // With something unseen, World opens on the Log.
    await tester.tap(find.text('World'));
    await tester.pumpAndSettle();
    expect(find.text('Epoch 1'), findsWidgets);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('World'), findsOneWidget);
    has(dot: false);
    expect(find.bySemanticsLabel(RegExp(r'^World, \d')), findsNothing);
    handle.dispose();
  });

  testWidgets('an empty log says so', (tester) async {
    final (s, _) = await pumpGame(tester);
    debugStateOf(s.controller.simulation!).log.clear();
    s.controller.submit(const BuyGene(GeneId('thought_web'))); // rejected: a new snapshot, no new line
    await tester.pump();
    await openLog(tester);
    expect(find.text('Nothing has happened yet.'), findsOneWidget);
  });
}
