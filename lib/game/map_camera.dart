// The camera's math (08 §3), with no state and no time: where the world sits
// in the map's box for a zoom and a center, its limits, and the views that
// bring lands into the free area.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show EdgeInsets, Offset, Rect, Size;

import '../app/map_shapes.dart';
import '../theme/map_tokens.dart';

/// What the camera looks at: a zoom (1 = the whole world) and the map point
/// at the center of the frame. It stays true when the box or the chrome
/// change size.
@immutable
final class MapPose {
  const MapPose(this.zoom, this.center);

  final double zoom;
  final Offset center;

  @override
  bool operator ==(Object other) => other is MapPose && other.zoom == zoom && other.center == center;

  @override
  int get hashCode => Object.hash(zoom, center);

  @override
  String toString() => 'MapPose(${zoom.toStringAsFixed(3)}, $center)';
}

/// A pose placed in a box: map units to pt and back.
@immutable
final class MapCamera {
  const MapCamera(this.scale, this.offset);

  /// pt per map unit.
  final double scale;

  /// Where the world's origin is, in pt.
  final Offset offset;

  Offset toScreen(Offset world) => world * scale + offset;
  Offset toWorld(Offset screen) => (screen - offset) / scale;
  Rect rectToScreen(Rect world) => Rect.fromPoints(toScreen(world.topLeft), toScreen(world.bottomRight));
  Rect rectToWorld(Rect screen) => Rect.fromPoints(toWorld(screen.topLeft), toWorld(screen.bottomRight));
}

/// The map's box, what the screen covers of it, and the world to frame.
final class MapFrame {
  MapFrame({required this.box, required this.cover, required this.world, this.heartland = const []})
    : base = _inside(box, _withoutPanel(cover)),
      free = _inside(box, cover) {
    fitScale = math.min(
      math.min(base.width / world.width, base.height / world.height),
      MapCameraSize.maxFitScale,
    );
  }

  final Size box;
  final EdgeInsets cover;
  final Size world;

  /// The lands and the sea between them, a convex shape in map units; empty:
  /// the camera only keeps to the world's own box.
  final List<Offset> heartland;

  /// The free area while no panel is open: zoom 1 fits the world here, so
  /// opening a panel never changes the zoom.
  final Rect base;

  /// The free area now.
  final Rect free;

  /// pt per map unit at zoom 1.
  late final double fitScale;

  /// The side insets are the same on both sides (08 §2), so whatever one side
  /// covers beyond the other is a panel.
  static EdgeInsets _withoutPanel(EdgeInsets cover) {
    final side = math.min(cover.left, cover.right);
    return EdgeInsets.fromLTRB(side, cover.top, side, cover.bottom);
  }

  static Rect _inside(Size box, EdgeInsets cover) => Rect.fromLTWH(
    cover.left,
    cover.top,
    math.max(1, box.width - cover.horizontal),
    math.max(1, box.height - cover.vertical),
  );

  bool get panelOpen => free != base;

  Rect get _worldRect => Offset.zero & world;

  /// The whole world, centered.
  MapPose get home => MapPose(1, _worldRect.center);

  double scaleOf(MapPose pose) => fitScale * pose.zoom;

  MapCamera camera(MapPose pose) {
    final scale = scaleOf(pose);
    return MapCamera(scale, base.center - pose.center * scale);
  }

  MapPose panBy(MapPose pose, Offset pt) => MapPose(pose.zoom, pose.center - pt / scaleOf(pose));

  /// [zoom], with the map point under [focus] (in pt) staying there.
  MapPose zoomAround(MapPose pose, Offset focus, double zoom) => _put(camera(pose).toWorld(focus), focus, zoom);

  /// The pose that shows [point] at [at].
  MapPose _put(Offset point, Offset at, double zoom) => MapPose(zoom, point - (at - base.center) / (fitScale * zoom));

  /// How free the camera is to pan: not at all at zoom 1 (the world sits
  /// centered), wholly from a little above it or with a panel open.
  double _freedom(double zoom) => panelOpen ? 1 : ((zoom - 1) / (MapCameraSize.wholeWorldUpTo - 1)).clamp(0.0, 1.0);

  /// The nearest pose within the limits: at least half of the free area shows
  /// the world's own box, with no more than a margin of sea past its edge, and
  /// its middle is among the lands, so there is always land in view.
  MapPose clamp(MapPose pose) {
    final scale = scaleOf(pose), freedom = _freedom(pose.zoom), home = this.home.center;
    // Where the middle of the free area may be, along one side.
    (double, double) side(double world, double view, double home) {
      final sea = math.min(MapCameraSize.seaMargin, view * MapCameraSize.seaShare);
      var low = view / 2 - sea, high = world + sea - view / 2;
      if (low > high) low = high = (low + high) / 2;
      return (lerpDouble(home, low, freedom)!, lerpDouble(home, high, freedom)!);
    }

    final toFree = (free.center - base.center) / scale, at = pose.center + toFree;
    final (left, right) = side(world.width, free.width / scale, home.dx);
    final (top, bottom) = side(world.height, free.height / scale, home.dy);
    final kept = clipConvex(heartland, Rect.fromLTRB(left, top, right, bottom));
    final middle = kept.isEmpty ? Offset(at.dx.clamp(left, right), at.dy.clamp(top, bottom)) : nearestIn(kept, at);
    return MapPose(pose.zoom, middle - toFree);
  }

  /// Within the limits, and never smaller than the whole world.
  MapPose rest(MapPose pose) => pose.zoom < 1 ? home : clamp(pose);

  /// Where a finger's pull to [pose] shows the map: past the limits the world
  /// gives a little at zoom 1, and nothing when zoomed in.
  MapPose pulled(MapPose pose) {
    final limit = clamp(pose), give = MapCameraSize.give * (1 - _freedom(pose.zoom));
    if (give == 0) return limit;
    final over = (pose.center - limit.center) * scaleOf(pose), d = over.distance;
    if (d == 0) return limit;
    return MapPose(pose.zoom, limit.center + over / d * (give * (1 - math.exp(-d / (2 * give)))) / scaleOf(pose));
  }

  /// [area] with room round it, without asking for more than the world has.
  Rect _roomFor(Rect area, double scale) =>
      area.inflate(MapCameraSize.landMargin / scale).intersect(_worldRect.expandToInclude(area));

  /// Pans just enough to show [area] (a land's bounds) in the free area. On a
  /// side where it doesn't fit, [label] goes to the center.
  MapPose intoView(MapPose pose, Rect area, {Offset? label}) {
    final scale = scaleOf(pose), view = camera(pose).rectToWorld(free), need = _roomFor(area, scale);
    final center = label ?? area.center;
    double shift(double low, double high, double viewLow, double viewHigh, double center) {
      if (high - low > viewHigh - viewLow) return center - (viewLow + viewHigh) / 2;
      if (low < viewLow) return low - viewLow;
      if (high > viewHigh) return high - viewHigh;
      return 0;
    }

    return MapPose(
      pose.zoom,
      pose.center +
          Offset(
            shift(need.left, need.right, view.left, view.right, center.dx),
            shift(need.top, need.bottom, view.top, view.bottom, center.dy),
          ),
    );
  }

  /// Shows all of [area]: pans, and zooms out (as far as [minZoom]) only when
  /// it doesn't fit at the pose's zoom.
  MapPose framing(MapPose pose, Rect area, {required double minZoom}) {
    bool fits(double zoom) {
      final scale = fitScale * zoom, need = _roomFor(area, scale).size * scale;
      return need.width <= free.width && need.height <= free.height;
    }

    var zoom = pose.zoom;
    if (!fits(zoom) && zoom > minZoom) {
      const room = 2 * MapCameraSize.landMargin;
      final fitting = math.min((free.width - room) / area.width, (free.height - room) / area.height) / fitScale;
      zoom = fitting.clamp(minZoom, zoom);
    }
    return intoView(MapPose(zoom, pose.center), area);
  }

  /// Zoomed in with [point] where [pose] shows it, or at the nearest place of
  /// the free area.
  MapPose closeUp(MapPose pose, Offset point) {
    final at = camera(pose).toScreen(point);
    final room = free.deflate(math.min(MapCameraSize.landMargin, free.shortestSide / 2));
    final inFree = Offset(at.dx.clamp(room.left, room.right), at.dy.clamp(room.top, room.bottom));
    return clamp(_put(point, inFree, MapCameraSize.closeZoom));
  }

  /// [zoom] with [point] in the middle of the free area, within the limits.
  MapPose centeredOn(Offset point, double zoom) => clamp(_put(point, free.center, zoom));

  /// Between two poses, every point of the map moves in a straight line (so a
  /// zoom round a point keeps it still).
  MapPose lerp(MapPose a, MapPose b, double t) {
    final zoom = lerpDouble(a.zoom, b.zoom, t)!;
    return MapPose(zoom, Offset.lerp(a.center * a.zoom, b.center * b.zoom, t)! / zoom);
  }
}
