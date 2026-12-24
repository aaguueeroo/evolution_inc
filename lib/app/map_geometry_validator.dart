// The checks of assets/data/map.json (08 §5, docs/design/schemas/README.md
// M-01..M-08), on its outlines sampled at [samplesPerCurve] points a curve.

import 'dart:ui';

import '../sim/sim.dart';
import 'map_geometry.dart';
import 'map_shapes.dart';

final class MapGeometryValidator {
  MapGeometryValidator._(this.map, this.content);

  final MapGeometry map;
  final ContentCatalog content;
  final List<ContentIssue> _issues = [];

  /// Schema versions this loader reads (M-01).
  static const supportedSchemaVersions = {1};

  /// Water between two lands is at least this wide, in map units (M-03).
  static const minGap = 3.0;

  /// The corner buttons' places and the news line, in map units (M-07). A
  /// bonus stands above the news even when it takes two lines of large text,
  /// on the lowest phone.
  static const _cornersBelow = 385.0, _leftCorner = 205.0, _rightCorner = 800.0, _newsBelow = 410.0, _bonusBelow = 363.0;

  /// Half the width and height round `marks` where no terrain peaks may stand
  /// (M-08): among the populations a grey peak reads as one more triangle. It
  /// is the row of three on the lowest phone and three peaks beside it, in map
  /// units; below, 12 more, for the row that a longer or larger text pushes
  /// down.
  static const _rowHalfWidth = 88.0, _rowAbove = 35.0, _rowBelow = 47.0;

  static List<ContentIssue> validate(MapGeometry map, ContentCatalog content) =>
      MapGeometryValidator._(map, content)._run();

  void _error(String rule, String message) => _issues.add(ContentIssue(rule, IssueLevel.error, message));

  List<ContentIssue> _run() {
    if (!supportedSchemaVersions.contains(map.schemaVersion)) _error('M-01', 'schemaVersion ${map.schemaVersion} is not supported');
    _sameIds('regions', [for (final l in map.lands) l.id.value], [for (final r in content.regions) r.id.value]);
    _sameIds('routes', [for (final r in map.routes) r.id.value], [for (final r in content.routes) r.id.value]);
    if (_issues.isNotEmpty) return _issues; // The rest looks lands up by id.

    final outlines = {for (final l in map.lands) l.id: sampleSmooth(l.outline, closed: true)};
    for (final land in map.lands) {
      _land(land, outlines[land.id]!);
    }
    for (var i = 0; i < map.lands.length; i++) {
      for (var j = i + 1; j < map.lands.length; j++) {
        _apart(map.lands[i].id, map.lands[j].id, outlines);
      }
    }
    for (final (i, route) in map.routes.indexed) {
      final def = content.routes[i];
      if (!insidePolygon(outlines[def.a]!, route.path.first)) _error('M-04', '${route.id.value} does not start inside ${def.a.value}');
      if (!insidePolygon(outlines[def.b]!, route.path.last)) _error('M-04', '${route.id.value} does not end inside ${def.b.value}');
      if (route.kind == RouteKind.border && route.seam == null) _error('M-06', '${route.id.value} is a border without a seam');
    }
    return _issues;
  }

  void _sameIds(String what, List<String> mine, List<String> world) {
    if (mine.join(',') != world.join(',')) _error('M-01', '$what differ from world.json: $mine, expected $world');
  }

  void _land(LandGeometry land, List<Offset> outline) {
    final id = land.id.value;
    if (crossesItself(outline)) _error('M-02', '$id: the outline crosses itself');
    for (final MapEntry(key: name, value: at) in land.anchors.entries) {
      if (!insidePolygon(outline, at)) _error('M-05', '$id: $name is outside the land');
    }
    if (outline.any((p) => p.dy > _cornersBelow && (p.dx < _leftCorner || p.dx > _rightCorner))) {
      _error('M-07', '$id is under a corner button');
    }
    if ([land.label, land.chip, land.marks].any((p) => p.dy > _newsBelow)) _error('M-07', '$id has a label under the news line');
    for (final peaks in land.relief) {
      final from = peaks - land.marks;
      if (from.dx.abs() >= _rowHalfWidth || from.dy <= -_rowAbove || from.dy >= _rowBelow) continue;
      _error('M-08', '$id has peaks at ${peaks.dx}, ${peaks.dy}, among its populations');
    }
    if (land.pickup.dy > _bonusBelow) _error('M-07', '$id has its bonus under the news line');
  }

  void _apart(RegionId a, RegionId b, Map<RegionId, List<Offset>> outlines) {
    if (!boundsOf(outlines[a]!).inflate(minGap).overlaps(boundsOf(outlines[b]!))) return;
    bool tooNear(List<Offset> from, List<Offset> to) {
      final near = boundsOf(to).inflate(minGap);
      return from.any((p) => near.contains(p) && (insidePolygon(to, p) || distanceToOutline(to, p) < minGap));
    }

    if (tooNear(outlines[a]!, outlines[b]!) || tooNear(outlines[b]!, outlines[a]!)) {
      _error('M-03', '${a.value} and ${b.value} are less than $minGap units apart');
    }
  }
}
