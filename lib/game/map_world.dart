// The map's geometry ready to draw and touch: paths, sampled outlines and
// bounds, built once from map.json.

import 'dart:ui';

import '../app/map_geometry.dart';
import '../app/map_shapes.dart';
import '../sim/sim.dart';

final class Land {
  Land(this.geometry)
    : path = smoothPath(geometry.outline, closed: true),
      outline = sampleSmooth(geometry.outline, closed: true) {
    bounds = boundsOf(outline);
    nameRoom = _roomAt(geometry.label);
  }

  final LandGeometry geometry;
  final Path path;
  final List<Offset> outline;
  late final Rect bounds;

  /// The width the land leaves for a name centered on its label anchor.
  late final double nameRoom;

  RegionId get id => geometry.id;

  double _roomAt(Offset p) {
    var half = double.infinity;
    for (var i = 0, j = outline.length - 1; i < outline.length; j = i++) {
      final a = outline[i], b = outline[j];
      if ((a.dy > p.dy) == (b.dy > p.dy)) continue;
      final x = (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx;
      if ((x - p.dx).abs() < half) half = (x - p.dx).abs();
    }
    return 2 * half;
  }
}

final class RoutePath {
  RoutePath(this.geometry, this.def)
    : path = smoothPath(geometry.path, closed: false),
      seam = geometry.seam == null ? null : smoothPath(geometry.seam!, closed: false),
      bridge = geometry.bridge == null ? null : smoothPath(geometry.bridge!, closed: true),
      _points = sampleSmooth(geometry.path, closed: false) {
    for (var i = 0; i < _points.length; i++) {
      _reached.add(i == 0 ? 0 : _reached[i - 1] + (_points[i] - _points[i - 1]).distance);
    }
  }

  final RouteGeometry geometry;
  final RouteDef def;
  final Path path;
  final Path? seam;
  final Path? bridge;
  final List<Offset> _points;

  /// The way from the start to each point.
  final List<double> _reached = [];

  RouteId get id => geometry.id;
  double get length => _reached.last;
  Offset get middle => at(0.5);

  /// The point [t] (0..1) of the way from land a to land b.
  Offset at(double t) {
    final way = t.clamp(0.0, 1.0) * length;
    var i = 1;
    while (i < _points.length - 1 && _reached[i] < way) {
      i++;
    }
    return Offset.lerp(_points[i - 1], _points[i], (way - _reached[i - 1]) / (_reached[i] - _reached[i - 1]))!;
  }

  bool joins(RegionId x, RegionId y) => (def.a == x && def.b == y) || (def.a == y && def.b == x);
}

final class MapWorld {
  MapWorld(MapGeometry map, ContentCatalog content)
    : size = map.world,
      lands = [for (final l in map.lands) Land(l)],
      routes = [for (final r in map.routes) RoutePath(r, content.routeById[r.id]!)],
      islets = Path() {
    for (final i in map.islets) {
      islets.addPath(smoothPath(i, closed: true), Offset.zero);
    }
    coasts.addPath(islets, Offset.zero);
    for (final l in lands) {
      coasts.addPath(l.path, Offset.zero);
    }
  }

  final Size size;

  /// The lands and the sea between them: where the middle of the view stays.
  late final List<Offset> heartland = convexHull([for (final l in lands) ...l.outline]);

  /// In content order.
  final List<Land> lands;
  final List<RoutePath> routes;
  final Path islets;

  /// Every coast in one path: the shallows are one stroke under all lands, so
  /// no water shows along a shared border.
  final Path coasts = Path();

  late final Map<RegionId, Land> byId = {for (final l in lands) l.id: l};
  late final Map<RouteId, RoutePath> routeById = {for (final r in routes) r.id: r};

  /// The land at [point] (map units): the one it is in, or the nearest whose
  /// outline is within [margin].
  RegionId? landAt(Offset point, {double margin = 0}) {
    RegionId? nearest;
    var best = margin;
    for (final land in lands) {
      if (!land.bounds.inflate(margin).contains(point)) continue;
      if (insidePolygon(land.outline, point)) return land.id;
      final d = distanceToOutline(land.outline, point);
      if (d <= best) {
        best = d;
        nearest = land.id;
      }
    }
    return nearest;
  }

  RoutePath? routeBetween(RegionId a, RegionId b) {
    for (final r in routes) {
      if (r.joins(a, b)) return r;
    }
    return null;
  }

  /// The bounds of all of [regions].
  Rect? boundsOfAll(Iterable<RegionId> regions) {
    Rect? all;
    for (final id in regions) {
      final b = byId[id]?.bounds;
      if (b != null) all = all?.expandToInclude(b) ?? b;
    }
    return all;
  }
}
