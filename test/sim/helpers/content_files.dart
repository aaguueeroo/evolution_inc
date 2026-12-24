import 'dart:convert';
import 'dart:io';

import 'package:evolution_inc/app/map_geometry.dart';
import 'package:evolution_inc/sim/sim.dart';

/// The shipped content files, read from assets/data (tests only: lib/sim
/// never does I/O).
Map<String, String> shippedContentFiles() => {
      for (final name in ContentCatalog.fileNames) name: File('assets/data/$name').readAsStringSync(),
    };

ContentCatalog shippedContent() => ContentCatalog.fromFiles(shippedContentFiles());

/// The shipped geometry of the world map.
Map<String, String> shippedMapFile() => {mapFileName: File('assets/data/$mapFileName').readAsStringSync()};

MapGeometry shippedMap() => MapGeometry.parse(shippedMapFile()[mapFileName]!);

/// A copy of [files] where [file]'s decoded JSON was changed by [edit].
Map<String, String> mutated(Map<String, String> files, String file, void Function(Map<String, dynamic> json) edit) {
  final json = jsonDecode(files[file]!) as Map<String, dynamic>;
  edit(json);
  return {...files, file: jsonEncode(json)};
}

/// The record with [id] inside the list [key] of [json].
Map<String, dynamic> byId(Map<String, dynamic> json, String key, String id) =>
    (json[key] as List).cast<Map<String, dynamic>>().firstWhere((m) => m['id'] == id);
