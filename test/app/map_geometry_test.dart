import 'package:evolution_inc/app/map_geometry.dart';
import 'package:evolution_inc/app/map_geometry_validator.dart';
import 'package:evolution_inc/app/map_shapes.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';

void main() {
  final content = shippedContent();
  final file = shippedMapFile();
  List<ContentIssue> validate(Map<String, String> f) =>
      MapGeometryValidator.validate(MapGeometry.parse(f[mapFileName]!), content);
  Map<String, String> broken(void Function(Map<String, dynamic> json) edit) => mutated(file, mapFileName, edit);
  Map<String, dynamic> anchors(Map<String, dynamic> j, String land) => byId(j, 'regions', land)['anchors'] as Map<String, dynamic>;

  test('the shipped map passes every check', () {
    expect(validate(file), isEmpty);
  });

  // One failing fixture per check, as for the simulation's content.
  final fixtures = <String, Map<String, String>>{
    'M-01': broken((j) => j['routes'] = (j['routes'] as List).reversed.toList()),
    'M-02': broken((j) {
      final outline = byId(j, 'regions', 'glare_flats')['outline'] as List;
      final first = outline[2];
      outline[2] = outline[12];
      outline[12] = first;
    }),
    'M-03': broken((j) {
      // Furnace Spires moved right, over Cinder Terraces.
      for (final p in (byId(j, 'regions', 'furnace_spires')['outline'] as List).cast<List<dynamic>>()) {
        p[0] = (p[0] as num) + 80;
      }
    }),
    'M-04': broken((j) => (byId(j, 'routes', 'crown_drift')['path'] as List).last[0] = 545),
    'M-05': broken((j) => anchors(j, 'pale_crown')['pickup'] = [200, 20]),
    'M-06': broken((j) => byId(j, 'routes', 'basin_flats').remove('seam')),
    'M-07': broken((j) => anchors(j, 'cinder_terraces')['marks'] = [590, 415]),
    // Between the triangles, where they read as rivals.
    'M-08': broken((j) => anchors(j, 'cinder_terraces')['relief'] = [[642, 420]]),
  };
  for (final MapEntry(key: rule, value: f) in fixtures.entries) {
    test('$rule fires on its fixture', () => expect(validate(f).map((i) => i.rule), contains(rule)));
  }

  test('a bonus under the news line is an error too', () {
    expect(validate(broken((j) => anchors(j, 'cinder_terraces')['pickup'] = [534, 427])).map((i) => i.rule), ['M-07']);
  });

  test('a malformed map is reported with its path', () {
    expect(
      () => MapGeometry.parse(broken((j) => anchors(j, 'pale_crown')['label'] = [386])[mapFileName]!),
      throwsA(isA<ContentFormatException>().having((e) => e.path, 'path', 'map.json.regions[0].anchors.label')),
    );
  });

  test('a smooth line passes through its points; a closed one comes back to the first', () {
    const points = [Offset(0, 0), Offset(10, 0), Offset(10, 10), Offset(0, 10)];
    final closed = smoothCurves(points, closed: true);
    expect([for (final c in closed) c.from], points);
    expect(closed.last.to, points.first);
    // The control points of the spline (08 §5).
    expect(closed.first.c1, points[0] + (points[1] - points[3]) / 6);
    expect(closed.first.c2, points[1] - (points[2] - points[0]) / 6);
    final open = sampleSmooth(points, closed: false);
    expect((open.first, open.last), (points.first, points.last));
    expect(open, containsAll(points));
  });
}
