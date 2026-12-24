// Smooth shapes from a few points (08 §5): a uniform Catmull–Rom spline as
// cubic Béziers, and the plain geometry (inside, distance) the map's checks
// and taps need on its sampled outline.

import 'dart:math' as math;
import 'dart:ui';

/// Points sampled on each curve of a smooth line, for checks and taps.
const int samplesPerCurve = 12;

/// One cubic Bézier of a smooth line.
typedef Cubic = ({Offset from, Offset c1, Offset c2, Offset to});

/// The curves of the smooth line through [points]. A closed line wraps round;
/// an open one repeats its end points.
List<Cubic> smoothCurves(List<Offset> points, {required bool closed}) {
  final n = points.length;
  Offset at(int i) => closed ? points[(i + n) % n] : points[i.clamp(0, n - 1)];
  return [
    for (var i = 0; i < (closed ? n : n - 1); i++)
      (
        from: at(i),
        c1: at(i) + (at(i + 1) - at(i - 1)) / 6,
        c2: at(i + 1) - (at(i + 2) - at(i)) / 6,
        to: at(i + 1),
      ),
  ];
}

Path smoothPath(List<Offset> points, {required bool closed}) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final c in smoothCurves(points, closed: closed)) {
    path.cubicTo(c.c1.dx, c.c1.dy, c.c2.dx, c.c2.dy, c.to.dx, c.to.dy);
  }
  if (closed) path.close();
  return path;
}

/// Points along the smooth line, [samplesPerCurve] a curve; an open line also
/// ends with its last point.
List<Offset> sampleSmooth(List<Offset> points, {required bool closed}) => [
  for (final c in smoothCurves(points, closed: closed))
    for (var k = 0; k < samplesPerCurve; k++) _onCubic(c, k / samplesPerCurve),
  if (!closed) points.last,
];

Offset _onCubic(Cubic c, double t) {
  final u = 1 - t;
  return c.from * (u * u * u) + c.c1 * (3 * u * u * t) + c.c2 * (3 * u * t * t) + c.to * (t * t * t);
}

Rect boundsOf(List<Offset> points) {
  var r = Rect.fromPoints(points.first, points.first);
  for (final p in points.skip(1)) {
    r = r.expandToInclude(Rect.fromPoints(p, p));
  }
  return r;
}

/// Whether [p] is inside the closed [polygon] (even–odd).
bool insidePolygon(List<Offset> polygon, Offset p) {
  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[i], b = polygon[j];
    if ((a.dy > p.dy) != (b.dy > p.dy) && p.dx < (b.dx - a.dx) * (p.dy - a.dy) / (b.dy - a.dy) + a.dx) inside = !inside;
  }
  return inside;
}

/// The distance from [p] to the outline of the closed [polygon].
double distanceToOutline(List<Offset> polygon, Offset p) {
  var best = double.infinity;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final a = polygon[j], ab = polygon[i] - a;
    final l2 = ab.distanceSquared;
    final t = l2 == 0 ? 0.0 : (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / l2).clamp(0.0, 1.0);
    final d = (p - a - ab * t).distanceSquared;
    if (d < best) best = d;
  }
  return math.sqrt(best);
}

/// Whether two sides of the closed [polygon] that aren't neighbors cross.
bool crossesItself(List<Offset> polygon) {
  final n = polygon.length;
  for (var i = 0; i < n; i++) {
    for (var j = i + 2; j < n; j++) {
      if (i == 0 && j == n - 1) continue;
      if (_cross(polygon[i], polygon[i + 1], polygon[j], polygon[(j + 1) % n])) return true;
    }
  }
  return false;
}

bool _cross(Offset a, Offset b, Offset c, Offset d) {
  double side(Offset p, Offset q, Offset r) => (q.dx - p.dx) * (r.dy - p.dy) - (q.dy - p.dy) * (r.dx - p.dx);
  return side(a, b, c) * side(a, b, d) < 0 && side(c, d, a) * side(c, d, b) < 0;
}
