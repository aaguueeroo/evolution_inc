import 'dart:math' as math;

import 'package:evolution_inc/app/map_controller.dart';
import 'package:evolution_inc/game/map_camera.dart';
import 'package:evolution_inc/game/map_camera_driver.dart';
import 'package:evolution_inc/game/map_world.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/map_tokens.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';

/// The chrome of 08 §2 on 667 × 375, without and with the side panel.
const _box = Size(667, 375);
const _chrome = EdgeInsets.fromLTRB(8, 52, 8, 8);
const _withPanel = EdgeInsets.fromLTRB(8, 52, 300, 8);

const _basin = RegionId('brimming_basin'), _flats = RegionId('glare_flats'), _crown = RegionId('pale_crown');

Matcher _near(MapPose pose) => predicate<MapPose>(
  (p) => (p.zoom - pose.zoom).abs() < 1e-6 && (p.center - pose.center).distance < 1e-6,
  'near $pose',
);

void main() {
  final atlas = MapWorld(shippedMap(), shippedContent());

  group('frame', () {
    test('zoom 1 fits the world, centered, in the free map area of every phone', () {
      for (final (box, cover, scale) in [
        (_box, _chrome, 0.65),
        (const Size(844, 390), const EdgeInsets.fromLTRB(47, 52, 47, 29), 0.66),
        (const Size(932, 430), const EdgeInsets.fromLTRB(59, 52, 59, 29), 0.74),
      ]) {
        final frame = MapFrame(box: box, cover: cover, world: atlas.size);
        expect(frame.fitScale, closeTo(scale, 0.01));
        final shown = frame.camera(frame.home).rectToScreen(Offset.zero & atlas.size);
        expect(shown.center.dx, closeTo(frame.free.center.dx, 1e-6));
        expect(shown.center.dy, closeTo(frame.free.center.dy, 1e-6));
        expect(frame.free.inflate(1e-6).expandToInclude(shown), frame.free.inflate(1e-6));
      }
      final tablet = MapFrame(box: const Size(2000, 1400), cover: EdgeInsets.zero, world: atlas.size);
      expect(tablet.fitScale, MapCameraSize.maxFitScale);
    });

    test('opening a panel changes neither the scale nor where the world is', () {
      final closed = MapFrame(box: _box, cover: _chrome, world: atlas.size);
      final open = MapFrame(box: _box, cover: _withPanel, world: atlas.size);
      expect(open.fitScale, closed.fitScale);
      expect(open.camera(open.home).offset, closed.camera(closed.home).offset);
      expect(open.free.width, lessThan(closed.free.width));
    });

    test('however far it is pushed, half of the free area shows the world, and land is in view; no jump on the way', () {
      for (final (box, cover) in [
        (_box, _chrome),
        (_box, _withPanel),
        (const Size(932, 430), const EdgeInsets.fromLTRB(59, 52, 379, 29)),
      ]) {
        final frame = MapFrame(box: box, cover: cover, world: atlas.size, heartland: atlas.heartland), free = frame.free;
        for (final zoom in [1.2, 1.5, 2.0, 3.0]) {
          for (var a = 0; a < 24; a++) {
            const step = 10.0;
            final push = Offset.fromDirection(a * math.pi / 12, step);
            var pose = frame.clamp(MapPose(zoom, frame.home.center));
            for (var i = 0; i < 250; i++) {
              final next = frame.pulled(frame.panBy(pose, push));
              expect((frame.camera(next).offset - frame.camera(pose).offset).distance, lessThan(step + 1e-6));
              pose = next;
            }
            final camera = frame.camera(pose), reason = '$box, zoom $zoom, pushed to $push';
            final world = camera.rectToScreen(Offset.zero & atlas.size).intersect(free);
            expect(world.width * world.height / (free.width * free.height), greaterThanOrEqualTo(0.5), reason: reason);
            // Of a grid over the free area, how much is land.
            var land = 0;
            for (var x = 0; x < 20; x++) {
              for (var y = 0; y < 20; y++) {
                final at = free.topLeft + Offset(free.width * (x + 0.5) / 20, free.height * (y + 0.5) / 20);
                if (atlas.landAt(camera.toWorld(at)) != null) land++;
              }
            }
            expect(land / 400, greaterThan(0.15), reason: reason);
          }
        }
      }
    });

    test('no jump near an edge either, dragging or zooming, on tablets and beside a panel', () {
      const chrome = EdgeInsets.fromLTRB(16, 52, 16, 16), step = 10.0;
      for (final (box, cover) in [
        (const Size(1366, 1024), chrome),
        (const Size(1024, 768), chrome),
        (const Size(1180, 820), chrome),
        (_box, _chrome),
        (_box, _withPanel),
        (const Size(844, 390), const EdgeInsets.fromLTRB(47, 52, 339, 29)),
        (const Size(932, 430), const EdgeInsets.fromLTRB(59, 52, 379, 29)),
      ]) {
        final frame = MapFrame(box: box, cover: cover, world: atlas.size, heartland: atlas.heartland);
        for (var a = 0; a < 24; a++) {
          final way = Offset.fromDirection(a * math.pi / 12);
          Offset? last;
          for (var i = 0; i <= 200; i++) {
            final zoom = 1 + i * 0.002, reason = '$box, zoom $zoom, way ${a * 15}°';
            // The same far point, zooming.
            final edge = frame.camera(frame.clamp(MapPose(zoom, frame.home.center + way * 2000))).offset;
            if (last != null) expect((edge - last).distance, lessThan(12), reason: reason);
            last = edge;
            if (i % 10 != 0) continue;
            var pose = frame.clamp(MapPose(zoom, frame.home.center));
            for (var j = 0; j < 100; j++) {
              final next = frame.pulled(frame.panBy(pose, way * step));
              expect((frame.camera(next).offset - frame.camera(pose).offset).distance, lessThan(step + 1e-6), reason: reason);
              pose = next;
            }
          }
        }
      }
    });

    test('zooming round a point keeps it under the fingers, all the way there', () {
      final frame = MapFrame(box: _box, cover: _chrome, world: atlas.size);
      const focus = Offset(500, 120);
      final from = frame.home, to = frame.zoomAround(from, focus, 2.4), point = frame.camera(from).toWorld(focus);
      for (final t in [0.0, 0.3, 0.7, 1.0]) {
        expect((frame.camera(frame.lerp(from, to, t)).toScreen(point) - focus).distance, lessThan(1e-6));
      }
    });
  });

  group('driver', () {
    late MapController map;
    late MapCameraDriver driver;
    var still = false;

    void settle() {
      for (var i = 0; i < 200 && driver.update(1 / 60); i++) {}
    }

    setUp(() {
      still = false;
      map = MapController()..cover.value = _chrome;
      driver = MapCameraDriver(map: map, world: atlas, reduceMotion: () => still, mainRegion: () => _basin, wake: () {})..resize(_box);
      settle();
    });
    tearDown(() => driver.dispose());

    Rect onScreen(RegionId region) => driver.camera.rectToScreen(atlas.byId[region]!.bounds);
    bool inFree(RegionId region) {
      final free = driver.frame!.free.inflate(1e-6);
      return free.expandToInclude(onScreen(region)) == free;
    }

    void drag(Offset by, {double spread = 1}) {
      driver
        ..hold()
        ..pull(_box.center(Offset.zero), by, spread)
        ..release(Offset.zero);
      settle();
    }

    test('a panel over the selected land pans it into view, and closing goes back', () {
      final home = driver.frame!.home;
      map.tap(_flats);
      settle();
      expect(driver.pose, _near(home), reason: 'everything is in view without a panel');
      map.cover.value = _withPanel;
      settle();
      expect(inFree(_flats), isTrue);
      expect(driver.pose.zoom, 1);
      expect(driver.pose.center.dy, closeTo(home.center.dy, 1e-6), reason: 'sideways only');
      map.selected.value = _crown; // In view already? Then the map stays.
      settle();
      expect(inFree(_crown), isTrue);
      map
        ..tapSea()
        ..cover.value = _chrome;
      settle();
      expect(driver.pose, _near(home));
      expect(map.zoom.value, 1);
    });

    test('a land wider than what is left puts its name in the middle', () {
      map
        ..moveCamera(const ZoomIn())
        ..tap(_basin)
        ..cover.value = _withPanel;
      settle();
      expect(driver.pose.zoom, 2);
      expect(driver.camera.toScreen(atlas.byId[_basin]!.geometry.label).dx, closeTo(driver.frame!.free.center.dx, 1e-6));
    });

    test('if the player moved the map meanwhile, closing a panel leaves it there', () {
      map.moveCamera(const ZoomIn());
      settle();
      map
        ..tap(_flats)
        ..cover.value = _withPanel;
      settle();
      drag(const Offset(30, 10));
      final moved = driver.pose;
      map
        ..tapSea()
        ..cover.value = _chrome;
      settle();
      expect(driver.pose, _near(driver.frame!.rest(moved)));
      expect(inFree(_flats), isTrue, reason: 'where the player left it, not back over the Basin');
    });

    test('a card frames its lands beside it, zooming out only if it must, and gives the camera back', () {
      map.moveCamera(const ZoomIn());
      settle();
      final before = driver.pose;
      map
        ..cover.value = _withPanel
        ..moveCamera(const FrameRegions({_basin, _flats}, minZoom: 0.8, restore: true));
      settle();
      expect(inFree(_basin) && inFree(_flats), isTrue);
      expect(driver.pose.zoom, inInclusiveRange(0.8, 1));
      map
        ..moveCamera(const ReleaseFrame())
        ..cover.value = _chrome;
      settle();
      expect(driver.pose, _near(before));
    });

    test('a card with a panel open and nothing selected gives the camera back, moving all the way', () {
      map
        ..cover.value = _withPanel
        ..moveCamera(const FrameRegions({_basin, _flats}, minZoom: 0.8, restore: true));
      settle();
      expect(driver.pose.zoom, lessThan(1));
      final framed = driver.pose;
      map.moveCamera(const ReleaseFrame());
      driver.update(1 / 600);
      expect(driver.pose, isNot(_near(driver.frame!.home)), reason: 'it moves, not jumps');
      expect((driver.pose.center - framed.center).distance, lessThan(20));
      settle();
      expect(driver.pose, _near(driver.frame!.home));
    });

    test('a card that closes while the camera is still on its way turns it back from there', () {
      map.moveCamera(const ZoomIn());
      settle();
      final before = driver.pose;
      map.moveCamera(const FrameRegions({_flats}, restore: true));
      for (var i = 0; i < 5; i++) {
        driver.update(1 / 60);
      }
      final midway = driver.pose;
      expect(midway, isNot(_near(before)));
      map.moveCamera(const ReleaseFrame());
      driver.update(1 / 600);
      expect((driver.pose.center - midway.center).distance, lessThan(5));
      settle();
      expect(driver.pose, _near(before));
    });

    test('a card gives back the view the player chose with a panel open, and only that', () {
      map
        ..moveCamera(const ZoomIn())
        ..tap(_basin)
        ..cover.value = _withPanel;
      settle();
      drag(const Offset(40, 20));
      final chosen = driver.pose;
      const card = FrameRegions({_crown}, minZoom: 0.8, restore: true);
      map
        ..tapSea()
        ..moveCamera(card);
      settle();
      expect(driver.pose, isNot(_near(chosen)));
      map.moveCamera(const ReleaseFrame());
      settle();
      expect(driver.pose, _near(chosen));
      // Moved during the card: the player's again.
      map.moveCamera(card);
      settle();
      drag(const Offset(-50, 0));
      final moved = driver.pose;
      map.moveCamera(const ReleaseFrame());
      settle();
      expect(driver.pose, _near(moved));
    });

    test('a card that opens during a drag gets its lands in view', () {
      map.moveCamera(const ZoomIn());
      settle();
      driver
        ..hold()
        ..pull(_box.center(Offset.zero), const Offset(-60, 0), 1);
      map
        ..cover.value = _withPanel
        ..moveCamera(const FrameRegions({_crown}, minZoom: 0.8, restore: true));
      driver
        ..pull(_box.center(Offset.zero), const Offset(-60, 0), 1)
        ..update(1 / 60)
        ..release(const Offset(-900, 0));
      settle();
      expect(inFree(_crown), isTrue);
    });

    test('a request made before the map has a size is carried out when it has one', () {
      driver.dispose();
      driver = MapCameraDriver(map: map, world: atlas, reduceMotion: () => still, mainRegion: () => _basin, wake: () {});
      map.moveCamera(const ZoomIn());
      driver.resize(_box);
      settle();
      expect(map.zoom.value, 2);
    });

    test('a reset takes a live camera home at once, and forgets its card', () {
      map
        ..moveCamera(const ZoomIn())
        ..moveCamera(const FrameRegions({_crown}, restore: true));
      settle();
      map.reset();
      driver.update(1 / 60);
      expect(driver.pose, _near(driver.frame!.home));
      map
        ..moveCamera(const ReleaseFrame())
        ..cover.value = _chrome;
      settle();
      expect(driver.pose, _near(driver.frame!.home));
    });

    test('a frame without restore stays, and never goes under its zoom', () {
      map.moveCamera(const ZoomIn());
      settle();
      map.moveCamera(const FrameRegions({_crown}));
      settle();
      expect(inFree(_crown), isTrue);
      expect(driver.pose.zoom, 2, reason: 'Pale Crown fits at 2');
      map.moveCamera(FrameRegions({for (final l in atlas.lands) l.id}));
      settle();
      expect(driver.pose, _near(driver.frame!.home));
    });

    test('at zoom 1 the world gives up to 24 pt and springs back', () {
      driver
        ..hold()
        ..pull(Offset.zero, const Offset(400, 0), 1);
      final given = driver.camera.offset.dx - driver.frame!.camera(driver.frame!.home).offset.dx;
      expect(given, inInclusiveRange(15, 24));
      driver.release(const Offset(900, 0));
      settle();
      expect(driver.pose, _near(driver.frame!.home));
    });

    test('a pinch stays between 1 and 3; a flick carries on and stops', () {
      drag(Offset.zero, spread: 9);
      expect(map.zoom.value, 3);
      driver
        ..hold()
        ..release(const Offset(-600, 0));
      final from = driver.pose.center.dx;
      settle();
      expect(driver.pose.center.dx, greaterThan(from));
      expect(driver.update(1 / 60), isFalse);
      drag(Offset.zero, spread: 0.01);
      expect(driver.pose, _near(driver.frame!.home));
    });

    test('a double tap zooms to 2 at the point, and back to 1; the wheel zooms round the pointer', () {
      const at = Offset(250, 200);
      final point = driver.camera.toWorld(at);
      driver.doubleTap(point);
      settle();
      expect(driver.pose.zoom, 2);
      expect((driver.camera.toScreen(point) - at).distance, lessThan(1e-6));
      driver.doubleTap(point);
      settle();
      expect(driver.pose, _near(driver.frame!.home));

      driver
        ..wheel(at, -200)
        ..wheel(at, -200);
      settle();
      expect(driver.pose.zoom, greaterThan(2));
      expect((driver.camera.toScreen(point) - at).distance, lessThan(1e-6));
      driver.wheel(at, 5000);
      settle();
      expect(driver.pose, _near(driver.frame!.home));
    });

    test('with reduce motion the camera jumps', () {
      still = true;
      map.moveCamera(const ZoomIn());
      driver.update(1 / 60);
      expect(map.zoom.value, 2);
    });

    test('turning or resizing the screen keeps what the player looks at', () {
      map.moveCamera(const ZoomIn());
      settle();
      final center = driver.pose.center;
      driver.resize(const Size(932, 430));
      settle();
      expect(driver.pose.zoom, 2);
      expect((driver.pose.center - center).distance, lessThan(40));
      expect(map.layout.value!.$1, const Size(932, 430));
    });

    test('nothing is notified while a screen only asks', () {
      var told = 0;
      map.zoom.addListener(() => told++);
      map.layout.addListener(() => told++);
      map
        ..cover.value = _withPanel
        ..moveCamera(const ZoomIn());
      expect(told, 0);
      settle();
      expect(told, greaterThan(0));
      expect(map.layout.value!.$2[_basin], onScreen(_basin));
    });
  });
}
