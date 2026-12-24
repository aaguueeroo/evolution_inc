// Save schema migrations (architecture §11.2): one pure function per step,
// applied in order on load; old steps are never edited. New fields are added
// with defaults; nothing a released version wrote is renamed or removed.

import '../../sim/sim.dart';

/// One step: reads a save of schema [from] and returns it as schema
/// [from] + 1.
typedef SaveMigration = ({int from, Map<String, Object?> Function(Map<String, Object?> save) migrate});

/// The released steps, oldest first. Schema 1 is the first released shape.
const List<SaveMigration> saveMigrations = [
  (from: 1, migrate: _addPickups),
  (from: 2, migrate: _addDifficulty),
  (from: 3, migrate: _addDeclined),
];

/// CR-07: no pickups on the map; regions settled before were already paid.
/// The engine seeds the missing random stream.
Map<String, Object?> _addPickups(Map<String, Object?> save) => {
      ...save,
      'player': {...(save['player']! as Map).cast<String, Object?>(), 'pickups': <Object?>[], 'nextPickup': 1},
    };

/// CR-08: runs from before levels were played at the neutral values (DIFF-5).
Map<String, Object?> _addDifficulty(Map<String, Object?> save) => {...save, 'difficulty': Difficulty.gentle.id};

/// CR-10: which genes the player declined wasn't kept; none counts.
Map<String, Object?> _addDeclined(Map<String, Object?> save) => {
      ...save,
      'player': {...(save['player']! as Map).cast<String, Object?>(), 'declined': <String, Object?>{}},
    };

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
