// Save schema migrations (architecture §11.2): one pure function per step,
// applied in order on load; old steps are never edited. New fields are added
// with defaults; nothing a released version wrote is renamed or removed.

import '../../sim/sim.dart';

/// One step: reads a save of schema [from] and returns it as schema
/// [from] + 1.
typedef SaveMigration = ({int from, Map<String, Object?> Function(Map<String, Object?> save) migrate});

/// The released steps, oldest first. Schema 1 is the first released shape.
const List<SaveMigration> saveMigrations = [];

/// Brings [save] up to [saveSchemaVersion] through [steps]. Throws
/// [FormatException] for a save from a newer app or with a missing step.
Map<String, Object?> migrateSave(Map<String, Object?> save, {List<SaveMigration> steps = saveMigrations}) {
  var current = save;
  var version = current['schemaVersion'];
  if (version is! int) throw const FormatException('save has no schema version');
  if (version > saveSchemaVersion) {
    throw FormatException('save schema $version is newer than this app ($saveSchemaVersion)');
  }
  while (version is int && version < saveSchemaVersion) {
    final v = version;
    final step = steps.where((s) => s.from == v).firstOrNull ?? (throw FormatException('no migration from schema $v'));
    current = {...step.migrate(current), 'schemaVersion': v + 1};
    version = current['schemaVersion'];
  }
  return current;
}
