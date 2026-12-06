// Reads the seven content files from the asset bundle (architecture §12).

import 'package:flutter/services.dart';

import '../sim/sim.dart';

final class ContentLoad {
  const ContentLoad({this.catalog, this.problems = const []});

  final ContentCatalog? catalog;

  /// Parse errors and validation errors (V-01..V-19), in debug builds.
  final List<String> problems;
}

Future<ContentLoad> loadContent(AssetBundle bundle, {required bool validate}) async {
  final files = {for (final name in ContentCatalog.fileNames) name: await bundle.loadString('assets/data/$name')};
  try {
    final catalog = ContentCatalog.fromFiles(files);
    if (!validate) return ContentLoad(catalog: catalog);
    final errors = [
      for (final issue in ContentValidator.validate(catalog))
        if (issue.level == IssueLevel.error) issue.toString(),
    ];
    return ContentLoad(catalog: errors.isEmpty ? catalog : null, problems: errors);
  } on ContentFormatException catch (e) {
    return ContentLoad(problems: [e.toString()]);
  }
}
