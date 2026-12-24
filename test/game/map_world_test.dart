import 'dart:math' as math;

import 'package:evolution_inc/app/map_shapes.dart';
import 'package:evolution_inc/game/map_world.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';

void main() {
  final atlas = MapWorld(shippedMap(), shippedContent());
  const basin = RegionId('brimming_basin'), flats = RegionId('glare_flats'), ridges = RegionId('folded_ridges');

  test('a tap inside a land is that land, right up to its coast', () {
    for (final land in atlas.lands) {
      for (final anchor in land.geometry.anchors.values) {
        expect(atlas.landAt(anchor), land.id);
      }
      for (var i = 0; i < land.outline.length; i += 5) {
        final edge = land.outline[i], inward = land.bounds.center - edge;
        final just = edge + inward / inward.distance * 0.5;
        if (insidePolygon(land.outline, just)) expect(atlas.landAt(just, margin: 12), land.id);
      }
    }
  });

  test('a tap near a coast is the nearest land; farther out it is the sea', () {
    final west = atlas.byId[ridges]!.outline.reduce((a, b) => a.dx < b.dx ? a : b);
    expect(atlas.landAt(west - const Offset(10, 0), margin: 12), ridges);
    expect(atlas.landAt(west - const Offset(14, 0), margin: 12), isNull);
    // An islet is only drawn.
    expect(atlas.landAt(const Offset(925, 105), margin: 12), isNull);
    // In the narrow water between two lands, the nearer outline wins.
    for (final p in atlas.routeBetween(basin, flats)!.geometry.seam!) {
      final a = distanceToOutline(atlas.byId[basin]!.outline, p), b = distanceToOutline(atlas.byId[flats]!.outline, p);
      final hit = atlas.landAt(p, margin: 12);
      if (hit != null && (a - b).abs() > 0.5 && !insidePolygon(atlas.byId[hit]!.outline, p)) {
        expect(hit, a < b ? basin : flats);
      }
    }
  });

  test('every land is at least 64 × 64 pt at zoom 1 on the smallest phone', () {
    final scale = math.min(651 / atlas.size.width, 315 / atlas.size.height);
    for (final land in atlas.lands) {
      expect(land.bounds.size.shortestSide * scale, greaterThanOrEqualTo(64), reason: land.id.value);
    }
  });

  test('the way along a route runs evenly from port to port', () {
    for (final route in atlas.routes) {
      expect(route.at(0), route.geometry.path.first);
      expect(route.at(1), route.geometry.path.last);
      final steps = [for (var i = 0; i < 10; i++) (route.at((i + 1) / 10) - route.at(i / 10)).distance];
      expect(steps.reduce(math.max) - steps.reduce(math.min), lessThan(route.length * 0.02));
    }
  });
}
