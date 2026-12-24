import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/game/land_spots.dart';
import 'package:evolution_inc/game/map_camera.dart';
import 'package:evolution_inc/game/map_scene.dart';
import 'package:evolution_inc/game/map_world.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/theme/map_tokens.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';
import '../ui/test_app.dart';

void main() {
  final content = testContent;

  final atlas = MapWorld(shippedMap(), content);
  const flats = RegionId('glare_flats');

  test('marks grow with the log of the population, up to a limit, and a row never overlaps', () {
    expect(markRadius(0, 1), 4);
    expect(markRadius(10, 1), lessThan(markRadius(100, 1)));
    expect(markRadius(1e6, 1), MapSize.maxMarkRadius);
    expect(markRadius(1e6, 2), MapSize.maxMarkRadius * MapSize.markZoomed);
    final xs = markCenters(100, [13, 8, 13]);
    expect(xs[0] + 13, lessThan(xs[1] - 8));
    expect(xs[1] + 8, lessThan(xs[2] - 13));
    expect(xs.first - 13 + xs.last + 13, 200);
  });

  test('at zoom 1 on the smallest phone, name, chips and marks stand apart, also with two lines at 130%', () {
    final frame = MapFrame(box: const Size(667, 375), cover: const EdgeInsets.fromLTRB(8, 52, 8, 8), world: atlas.size);
    for (final land in atlas.lands) {
      for (final (lines, textScale) in [(1, 1.0), (2, 1.3)]) {
        final spots = LandSpots(land.geometry, frame.camera(frame.home), nameLines: lines, textScale: textScale);
        final chipHalf = MapSize.chipHeight * textScale / 2;
        expect(spots.chip.dy - chipHalf, greaterThanOrEqualTo(spots.name.dy + lines * 7 * textScale), reason: land.id.value);
        if (spots.marks.dx == spots.chip.dx) {
          expect(spots.marks.dy - MapSize.maxMarkRadius - MapSize.ringGap, greaterThanOrEqualTo(spots.chip.dy + chipHalf));
        }
      }
    }
  });

  group('scene', () {
    final sim = Simulation.newRun(content, const NewRunParams(origin: OriginId('water'), seed: 7))
      ..submit(const PlaceLife(RegionId('brimming_basin')));
    final events = debugStateOf(sim).events;
    void add(int id, String event, EventTargetRef target, EventPhase phase) =>
        events.add(EventInstance(id: id, def: content.eventById[EventId(event)]!, target: target, startEpoch: 0, phase: phase));
    MapScene scene() {
      sim.submit(const DropGene(Traits.communication)); // rejected: only a new snapshot
      return MapScene.of(sim.snapshot, atlas, content);
    }

    setUp(events.clear);

    LandScene flatsOf(MapScene s) => s.lands.firstWhere((l) => l.id == flats);
    RouteScene route(MapScene s, String id) => s.routes.firstWhere((r) => r.path.id.value == id);

    test('a badge shows the newest event of its land; a world event has no badge', () {
      add(1, 'long_winter', const EventTargetRef.world(), EventPhase.active);
      expect(flatsOf(scene()).badge, isNull);
      add(2, 'drought', const EventTargetRef.region(flats), EventPhase.active);
      final one = flatsOf(scene());
      expect((one.badge!.event.value, one.badge!.warned, one.badge!.count), ('drought', false, 1));
      expect(one.effects, {LandEffect.drought});
      add(3, 'burning_hail', const EventTargetRef.allRegions(), EventPhase.warned);
      final two = flatsOf(scene());
      expect((two.badge!.event.value, two.badge!.warned, two.badge!.count), ('burning_hail', true, 2));
    });

    test('a warned event says whether its route opens or closes next epoch', () {
      expect(route(scene(), 'basin_flats').change, RouteChange.none);
      add(1, 'great_flood', const EventTargetRef.route(RouteId('basin_flats')), EventPhase.warned);
      add(2, 'land_bridge', const EventTargetRef.route(RouteId('drift_basin')), EventPhase.warned);
      final s = scene();
      expect((route(s, 'basin_flats').open, route(s, 'basin_flats').change), (true, RouteChange.closes));
      expect((route(s, 'drift_basin').open, route(s, 'drift_basin').change), (false, RouteChange.opens));
    });

    test('populations ease from the size shown, one that is gone fades out, and migration follows its route', () {
      final first = scene();
      MapScene? last = first;
      FlowScene? flow;
      for (var i = 0; i < 400 && flow == null; i++) {
        final s = MapScene.of(sim.step().snapshot, atlas, content, before: last, progress: 0.5);
        final now = s.lands[3].marks.single, before = last!.lands[3].marks.single;
        expect(now.from, before.size(0.5));
        flow = s.flows.firstOrNull;
        last = s;
      }
      expect(flow, isNotNull, reason: 'life spreads from the Basin');
      final from = flow!.forward ? flow.path.def.a : flow.path.def.b;
      expect(from, const RegionId('brimming_basin'));

      final empty = MapScene.of(
        Simulation.newRun(content, const NewRunParams(origin: OriginId('water'), seed: 7)).snapshot,
        atlas,
        content,
        before: first,
      );
      final gone = empty.lands[3].marks.single;
      expect(gone.size(0), greaterThan(0));
      expect(gone.size(1), 0);
    });
  });

  Future<AppServices> pumpMap(WidgetTester tester, {String lang = 'en', double textScale = 1, Size size = const Size(667, 375)}) async {
    final services = testServices();
    services.controller
      ..newRun(const OriginId('water'), Difficulty.gentle)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(600);
    services.map.cover.value = const EdgeInsets.fromLTRB(8, 52, 8, 8);
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      locale: Locale(lang),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: MediaQuery(
        data: MediaQueryData(size: size, textScaler: TextScaler.linear(textScale)),
        child: AppScope(services: services, child: Scaffold(body: WorldMapView(services: services))),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 100));
    return services;
  }

  for (final lang in ['en', 'es']) {
    testWidgets('$lang: every region shows its name and chips without overflow, even at 200% text (capped at 130%)', (tester) async {
      await pumpMap(tester, lang: lang, textScale: 2);
      for (final r in content.regions) {
        expect(find.text(r.name.inLanguage(lang)), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('each region is a button with its screen-reader label, and a tap selects it', (tester) async {
    final handle = tester.ensureSemantics();
    final services = await pumpMap(tester);
    final basin = find.bySemanticsLabel(RegExp(r'^Brimming Basin, Mild, Open, food 5 of 5, your population'));
    expect(basin, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'^Map, 7 regions')), findsOneWidget);
    await tester.tap(find.text('Glare Flats'));
    expect(services.map.selected.value, const RegionId('glare_flats'));
    expect(services.map.taps.value, 1);
    handle.dispose();
  });

  testWidgets('start placement lights the start regions with «Start here»', (tester) async {
    final services = await pumpMap(tester);
    services.map.highlight.value = const MapHighlight(MapHighlightKind.startRegions, {RegionId('brimming_basin'), RegionId('folded_ridges')});
    await tester.pump();
    expect(find.text('Start here'), findsNWidgets(2));
    services.map.highlight.value = MapHighlight.none;
    await tester.pump();
    expect(find.text('Start here'), findsNothing);
  });

  testWidgets('a Long Winter shows Glacial on Pale Crown', (tester) async {
    final services = await pumpMap(tester);
    final c = services.controller;
    debugStateOf(c.simulation!).events.add(EventInstance(
      id: 99,
      def: content.eventById[const EventId('long_winter')]!,
      target: const EventTargetRef.world(),
      startEpoch: 0,
      phase: EventPhase.active,
    ));
    c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
    await tester.pump();
    expect(find.text('Glacial'), findsOneWidget);
  });

  testWidgets('a tap selects at once, a tap on the sea clears, and two quick taps zoom', (tester) async {
    final services = await pumpMap(tester);
    final (_, lands) = services.map.layout.value!;
    final (at, sea) = (lands[flats]!.center, const Offset(20, 80));
    await tester.tapAt(at);
    expect(services.map.selected.value, flats);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(sea);
    expect(services.map.selected.value, isNull);
    await tester.pump(const Duration(milliseconds: 400));
    // Two lands in quick succession are two choices, not a double tap.
    await tester.tapAt(at);
    await tester.tapAt(lands[const RegionId('pale_crown')]!.center);
    expect(services.map.selected.value, const RegionId('pale_crown'));
    expect(services.map.zoom.value, 1);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(at);
    await tester.tapAt(at);
    await tester.pumpAndSettle();
    expect(services.map.zoom.value, 2);
    expect(services.map.selected.value, flats);
  });

  testWidgets('numbers show from zoom 1.5: the Terrain chip joins the temperature', (tester) async {
    final services = await pumpMap(tester);
    final terrain = '${content.regionById[const RegionId('brimming_basin')]!.terrain}';
    expect(find.text(terrain), findsNothing);
    services.map.moveCamera(const ZoomIn());
    await tester.pumpAndSettle();
    expect(find.text(terrain), findsWidgets);
    services.map.moveCamera(const ShowWholeWorld());
    await tester.pumpAndSettle();
    expect(find.text(terrain), findsNothing);
  });

  testWidgets('dragging pans the map and mouse wheel zooms round the pointer', (tester) async {
    final services = await pumpMap(tester);
    final pointer = TestPointer(1, PointerDeviceKind.mouse)..hover(const Offset(300, 200));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, -300)));
    await tester.pumpAndSettle();
    expect(services.map.zoom.value, greaterThan(1.5));
    expect(services.map.selected.value, isNull);
    final before = services.map.layout.value!.$2[flats]!;
    await tester.dragFrom(const Offset(300, 200), const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(services.map.layout.value!.$2[flats]!.left, lessThan(before.left - 20));
    expect(services.map.selected.value, isNull);
  });

  testWidgets('zoomed in, a land out of sight is still a button, and choosing it brings it into view', (tester) async {
    final handle = tester.ensureSemantics();
    final services = await pumpMap(tester);
    services.map
      ..tap(const RegionId('folded_ridges'))
      ..moveCamera(const ZoomIn());
    await tester.pumpAndSettle();
    const screen = Rect.fromLTWH(0, 0, 667, 375);
    expect(services.map.layout.value!.$2[flats]!.overlaps(screen), isFalse);
    final button = find.semantics.byLabel(RegExp('^Glare Flats, '));
    expect(button, findsOne);
    tester.semantics.tap(button);
    await tester.pumpAndSettle();
    expect(services.map.selected.value, flats);
    expect(services.map.layout.value!.$2[flats]!.overlaps(screen), isTrue);
    handle.dispose();
  });
}
