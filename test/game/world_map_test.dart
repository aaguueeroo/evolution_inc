import 'dart:io';

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/game/land_spots.dart';
import 'package:evolution_inc/game/map_camera.dart';
import 'package:evolution_inc/game/map_marks.dart';
import 'package:evolution_inc/game/map_scene.dart';
import 'package:evolution_inc/game/map_world.dart';
import 'package:evolution_inc/game/route_painter.dart';
import 'package:evolution_inc/game/start_tag.dart';
import 'package:evolution_inc/game/world_map_game.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/l10n/app_localizations.dart';
import 'package:evolution_inc/l10n/formats.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/theme/map_tokens.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter/services.dart';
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
        // Furnace Spires has them side by side: there they clear the name.
        final above = land.id.value == 'furnace_spires' ? spots.name.dy + lines * 7 * textScale : spots.chip.dy + chipHalf;
        expect(spots.marks.dy - MapSize.maxMarkRadius - MapSize.ringGap, greaterThanOrEqualTo(above - 1e-6), reason: land.id.value);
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

    test('a route about to change shows a clock, one that is closed a cross; a card\'s disc hides what is under it', () {
      add(1, 'land_bridge', const EventTargetRef.route(RouteId('drift_basin')), EventPhase.warned);
      final opens = route(scene(), 'drift_basin');
      final camera = MapCamera(0.65, Offset.zero), center = camera.toScreen(opens.path.middle);
      void Function(Canvas) disc(RouteScene r, {bool pointedAt = false}) => (canvas) => RoutePainter()
          .paintDisc(canvas, camera, r, RouteLook(touchesSelected: false, pointedAt: pointedAt, opacity: 1));
      final cross = paints
        ..line(p1: center + const Offset(-3, -3), p2: center + const Offset(3, 3))
        ..line(p1: center + const Offset(3, -3), p2: center + const Offset(-3, 3));
      expect(disc(opens), isNot(cross));
      expect(disc(opens), paints..circle(radius: MapSize.routeDisc)..circle()..circle(x: 12, y: 13, radius: 8));
      expect(disc(RouteScene(opens.path, open: false, change: RouteChange.none)), cross);
      expect(
        disc(opens, pointedAt: true),
        paints..circle(x: center.dx, y: center.dy, radius: MapSize.routePointer, color: AppColors.canvas, style: PaintingStyle.fill),
      );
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
      ..newRun(const OriginId('water'), Difficulty.gentle, seed: 11) // every dial at normal at epoch 10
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
    // The names are laid out for the map's size a frame after it has one.
    await tester.pump(const Duration(milliseconds: 100));
    return services;
  }

  WorldMapGame gameOf(WidgetTester tester) =>
      tester.widget<GameWidget<WorldMapGame>>(find.byWidgetPredicate((w) => w is GameWidget<WorldMapGame>)).game!;

  /// Puts [event] on the world, as if it had just started.
  Future<void> startWorldEvent(WidgetTester tester, AppServices services, String event) async {
    final c = services.controller;
    debugStateOf(c.simulation!).events.add(EventInstance(
      id: 99,
      def: content.eventById[EventId(event)]!,
      target: const EventTargetRef.world(),
      startEpoch: 0,
      phase: EventPhase.active,
    ));
    c.submit(const DropGene(Traits.communication)); // a rejected command republishes the snapshot
    await tester.pump();
  }

  // Measured with the letters of a phone: the test font's are twice as wide.
  setUpAll(() async {
    final fonts = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      loader.addFont(File('$fonts/Roboto-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  });

  for (final (lang, textScale) in [('en', 1.0), ('es', 1.0), ('en', 2.0), ('es', 2.0)]) {
    testWidgets('$lang at ${textScale * 100}% text: on every land the name, chip, marks, badge and pickup stand apart', (tester) async {
      final services = await pumpMap(tester, lang: lang, textScale: textScale);
      final game = gameOf(tester), formats = Formats(AppLocalizations.of(tester.element(find.byType(WorldMapView))));
      void check(String when) {
        for (final (i, land) in atlas.lands.indexed) {
          final spots = game.spotsOf(land), temperature = services.controller.snapshot.value!.regions[i].dials.temperature;
          final name = tester.getRect(find.text(content.regionById[land.id]!.name.inLanguage(lang)));
          final chip = find
              .ancestor(of: find.text(formats.temperature(temperature)), matching: find.byType(Container))
              .evaluate()
              .map((e) => tester.getRect(find.byElementPredicate((other) => other == e)))
              .firstWhere((r) => (r.center - spots.chip).distance < 1);
          expect(name.overlaps(chip), isFalse, reason: '$when, ${land.id.value}: name over chip');
          // Two and three species at their largest, the ring round the first.
          List<(Offset, double)> row(int count) {
            final scale = crowdScale(List.filled(count, 1)), radius = MapSize.maxMarkRadius * scale;
            final xs = markCenters(spots.marks.dx, List.filled(count, radius), gap: MapSize.markGap * scale);
            return [for (final (i, x) in xs.indexed) (Offset(x, spots.marks.dy), i == 0 ? radius + MapSize.ringGap : radius)];
          }

          final marks = [...row(2), ...row(3)];
          final ports = [
            for (final route in atlas.routes)
              for (final end in [route.geometry.path.first, route.geometry.path.last]) (game.driver.camera.toScreen(end), MapSize.port),
          ];
          final badge = [(spots.badge, MapSize.badge), (spots.badge + const Offset(10, -10), 6.5)];
          final pickup = [(game.pickupSpot(land.id), MapSize.pickupRing)];
          for (final (what, circles) in [('marks', marks), ('badge', badge), ('pickup', pickup)]) {
            for (final (c, r) in circles) {
              for (final (text, rect) in [('name', name), ('chip', chip)]) {
                final nearest = Offset(c.dx.clamp(rect.left, rect.right), c.dy.clamp(rect.top, rect.bottom));
                expect((c - nearest).distance, greaterThanOrEqualTo(r), reason: '$when, ${land.id.value}: $what over $text');
              }
            }
          }
          for (final (a, b) in [(marks, badge), (marks, pickup), (badge, pickup), (ports, badge), (ports, pickup)]) {
            for (final (ca, ra) in a) {
              for (final (cb, rb) in b) {
                expect((ca - cb).distance, greaterThanOrEqualTo(ra + rb), reason: '$when, ${land.id.value}');
              }
            }
          }
        }
      }

      check('normal');
      await startWorldEvent(tester, services, 'long_winter');
      check('Long Winter');
      debugStateOf(services.controller.simulation!).events.clear();
      await startWorldEvent(tester, services, 'warm_pulse');
      check('Warm Pulse');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('zoomed in, the map keeps drawing its numbers through a long run', (tester) async {
    final services = await pumpMap(tester);
    services.map.moveCamera(const ZoomIn());
    await tester.pumpAndSettle();
    for (var i = 0; i < 300; i++) {
      services.controller.advance(1);
      services.map.shakeRegion(flats); // awake
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull, reason: 'tick $i');
    }
  });

  testWidgets('a pinch that ends while moving leaves the map where the fingers left it; a drag carries on', (tester) async {
    final services = await pumpMap(tester);
    services.map.moveCamera(const ZoomIn());
    await tester.pumpAndSettle();
    final driver = gameOf(tester).driver;
    var ms = 0;
    Duration now() => Duration(milliseconds: ms += 8);
    final one = await tester.startGesture(const Offset(250, 200), pointer: 1);
    final two = await tester.startGesture(const Offset(400, 200), pointer: 2);
    for (var i = 0; i < 10; i++) {
      await one.moveBy(const Offset(-8, 0), timeStamp: now());
      await two.moveBy(const Offset(-8, 2), timeStamp: now());
      await tester.pump(const Duration(milliseconds: 16));
    }
    await one.up(timeStamp: now());
    await two.moveBy(const Offset(-8, 0), timeStamp: now());
    await two.moveBy(const Offset(-8, 0), timeStamp: now());
    await two.up(timeStamp: now());
    final left = driver.pose;
    await tester.pumpAndSettle();
    expect(driver.pose, left);

    await tester.flingFrom(const Offset(300, 200), const Offset(60, 0), 900);
    final let = driver.pose;
    await tester.pumpAndSettle();
    expect(driver.pose.center.dx, lessThan(let.center.dx - 10));
  });

  testWidgets('a shake called off leaves its land in place', (tester) async {
    final services = await pumpMap(tester);
    services.map.shakeRegion(flats);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 32));
    expect(gameOf(tester).shiftOf(flats), isNot(0));
    services.map.shake.value = null;
    await tester.pump(const Duration(milliseconds: 16));
    expect(gameOf(tester).shiftOf(flats), 0);
  });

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

  testWidgets('placing life, a tap on a start tag is a tap on its land, also where the tag goes over the coast', (tester) async {
    final services = await pumpMap(tester, textScale: 1.3);
    services.controller.newRun(const OriginId('fire'), Difficulty.gentle);
    const terraces = RegionId('cinder_terraces');
    services.map.highlight.value = MapHighlight.starts(
      {for (final start in services.controller.snapshot.value!.startRegions) start.region},
      best: terraces,
    );
    await tester.pump();
    expect(find.byType(StartTag), findsNWidgets(2));
    final tag = tester.getRect(find.ancestor(of: find.text('Good first start'), matching: find.byType(StartTag)));
    final past = tag.centerRight - const Offset(2, 0);
    expect(gameOf(tester).landAt(past), isNot(terraces), reason: 'the tag no longer goes over the coast: tap elsewhere');
    await touchAt(tester, past);
    expect(services.map.selected.value, terraces);
    services.map.highlight.value = MapHighlight.none;
    await tester.pump();
    expect(find.byType(StartTag), findsNothing);
  });

  testWidgets('placing life with the map zoomed in, a start land has one food bar: its tag\'s', (tester) async {
    final services = await pumpMap(tester);
    services.controller.newRun(const OriginId('earth'), Difficulty.gentle);
    services.map.moveCamera(const ZoomIn());
    await tester.pumpAndSettle();
    final plates = find.byType(MapMarks);
    expect(plates, paints..rrect(), reason: 'the food of the lands, zoomed in');
    services.map.highlight.value = MapHighlight.starts({for (final land in atlas.lands) land.id});
    await tester.pumpAndSettle();
    expect(find.byType(StartTag), findsWidgets);
    expect(plates, paintsExactlyCountTimes(#drawRRect, 0));
  });

  testWidgets('a Long Winter shows Glacial on Pale Crown', (tester) async {
    final services = await pumpMap(tester);
    await startWorldEvent(tester, services, 'long_winter');
    expect(find.text('Glacial'), findsOneWidget);
  });

  testWidgets('a tap selects at once, a tap on the sea clears, and two quick taps zoom', (tester) async {
    final services = await pumpMap(tester);
    final (_, lands) = services.map.layout.value!;
    final (at, sea) = (lands[flats]!.center, const Offset(20, 80));
    await touchAt(tester, at);
    expect(services.map.selected.value, flats);
    await tester.pump(const Duration(milliseconds: 400));
    await touchAt(tester, sea);
    expect(services.map.selected.value, isNull);
    await tester.pump(const Duration(milliseconds: 400));
    // Two lands in quick succession are two choices, not a double tap.
    await touchAt(tester, at);
    await touchAt(tester, lands[const RegionId('pale_crown')]!.center);
    expect(services.map.selected.value, const RegionId('pale_crown'));
    expect(services.map.zoom.value, 1);
    await tester.pump(const Duration(milliseconds: 400));
    await touchAt(tester, at);
    await touchAt(tester, at);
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
