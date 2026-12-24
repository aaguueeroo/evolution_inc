// Reads the content files from the asset bundle (architecture §12): the seven
// of the simulation, and the map's geometry.

import 'package:flutter/services.dart';

import '../sim/sim.dart';
import 'map_geometry.dart';
import 'map_geometry_validator.dart';

final class ContentLoad {
  const ContentLoad({this.catalog, this.problems = const []});

  final ContentCatalog? catalog;

  /// Parse errors and validation errors (V-01..V-19, M-01..M-07), in debug
  /// builds.
  final List<String> problems;
}

/// The simulation's catalog; the map's geometry stays in [bundle], ready for
/// the map to take with [loadMapGeometry].
Future<ContentLoad> loadContent(AssetBundle bundle, {required bool validate}) async {
  final files = {for (final name in ContentCatalog.fileNames) name: await bundle.loadString('assets/data/$name')};
  try {
    final catalog = ContentCatalog.fromFiles(files);
    final map = await loadMapGeometry(bundle);
    if (!validate) return ContentLoad(catalog: catalog);
    final errors = [
      for (final issue in [...ContentValidator.validate(catalog), ...MapGeometryValidator.validate(map, catalog)])
        if (issue.level == IssueLevel.error) issue.toString(),
    ];
    return ContentLoad(catalog: errors.isEmpty ? catalog : null, problems: errors);
  } on ContentFormatException catch (e) {
    return ContentLoad(problems: [e.toString()]);
  }
}
