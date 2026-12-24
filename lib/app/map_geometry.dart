// The world map's geometry (08 §5): the lands' outlines, where things go
// inside them, the routes' paths and the islets, in map units. Display only:
// no rule of the simulation reads it. The numbers live in
// assets/data/map.json; its checks are in map_geometry_validator.dart.

import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart' show SynchronousFuture;
import 'package:flutter/services.dart' show AssetBundle;

import '../sim/sim.dart';

const String mapFileName = 'map.json';

/// The map's geometry from [bundle]. The bundle keeps what it parsed: the app
/// loads it once at start (content_loader.dart), and from then on this
/// completes at once, so the map draws from its first frame.
Future<MapGeometry> loadMapGeometry(AssetBundle bundle) => bundle.loadStructuredData(
  'assets/data/$mapFileName',
  (text) => SynchronousFuture(MapGeometry.parse(text)),
);

/// How two lands are joined, which says how the route looks.
enum RouteKind {
  /// The lands touch along a shared border; closed, the border floods.
  border,

  /// Narrow water; a land bridge can rise in it.
  strait,

  /// A sea lane.
  crossing,
}

final class LandGeometry {
  const LandGeometry({
    required this.id,
    required this.outline,
    required this.label,
    required this.chip,
    required this.marks,
    required this.food,
    required this.badge,
    required this.pickup,
    required this.relief,
  });

  factory LandGeometry.fromJson(JsonReader j) {
    final a = j['anchors'];
    return LandGeometry(
      id: RegionId(j['id'].asString),
      outline: _points(j['outline'], min: 3),
      label: _point(a['label']),
      chip: _point(a['chip']),
      marks: _point(a['marks']),
      food: _point(a['food']),
      badge: _point(a['badge']),
      pickup: _point(a['pickup']),
      relief: _points(a['relief'], min: 1, max: 4),
    );
  }

  final RegionId id;

  /// Clockwise points of a closed smooth shape.
  final List<Offset> outline;

  /// Centers: the name, the dial chips, the row of populations, the food bar,
  /// the event badge, a pickup.
  final Offset label, chip, marks, food, badge, pickup;

  /// Spots for the terrain's peaks.
  final List<Offset> relief;

  Map<String, Offset> get anchors => {
    'label': label,
    'chip': chip,
    'marks': marks,
    'food': food,
    'badge': badge,
    'pickup': pickup,
    for (final (i, r) in relief.indexed) 'relief[$i]': r,
  };
}

final class RouteGeometry {
  const RouteGeometry({required this.id, required this.kind, required this.path, this.seam, this.bridge});

  factory RouteGeometry.fromJson(JsonReader j) {
    final kind = j['kind'].asString;
    final seam = j.optional('seam'), bridge = j.optional('bridge');
    return RouteGeometry(
      id: RouteId(j['id'].asString),
      kind: RouteKind.values.asNameMap()[kind] ?? j['kind'].fail('unknown route kind "$kind"'),
      path: _points(j['path'], min: 2, max: 3),
      seam: seam == null ? null : _points(seam, min: 2),
      bridge: bridge == null ? null : _points(bridge, min: 3),
    );
  }

  final RouteId id;
  final RouteKind kind;

  /// From land `a` to land `b`; the ends are the ports.
  final List<Offset> path;

  /// The shared border of a [RouteKind.border].
  final List<Offset>? seam;

  /// The closed shape that rises when a land bridge opens the route.
  final List<Offset>? bridge;
}

final class MapGeometry {
  MapGeometry({required this.schemaVersion, required this.world, required this.lands, required this.routes, required this.islets});

  /// Throws [ContentFormatException] when the file isn't shaped as its schema
  /// (docs/design/schemas/map.schema.json) says.
  factory MapGeometry.parse(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException catch (e) {
      throw ContentFormatException(mapFileName, 'not valid JSON: ${e.message}');
    }
    final j = JsonReader(json, mapFileName);
    return MapGeometry(
      schemaVersion: j['schemaVersion'].asInt(),
      world: Size(j['world']['width'].asDouble(above: 0), j['world']['height'].asDouble(above: 0)),
      lands: [for (final r in j['regions'].items) LandGeometry.fromJson(r)],
      routes: [for (final r in j['routes'].items) RouteGeometry.fromJson(r)],
      islets: [for (final i in j['islets'].items) _points(i['outline'], min: 3)],
    );
  }

  final int schemaVersion;

  /// The world rectangle, in map units; origin top left, y down.
  final Size world;

  /// In the order of world.json, like [routes].
  final List<LandGeometry> lands;
  final List<RouteGeometry> routes;

  /// Small shapes with no name and no tap.
  final List<List<Offset>> islets;
}

Offset _point(JsonReader j) {
  final [x, y] = j.asDoubles(length: 2);
  return Offset(x, y);
}

List<Offset> _points(JsonReader j, {required int min, int? max}) {
  final points = [for (final p in j.items) _point(p)];
  if (points.length < min) j.fail('needs at least $min points, has ${points.length}');
  if (max != null && points.length > max) j.fail('needs at most $max points, has ${points.length}');
  return points;
}
