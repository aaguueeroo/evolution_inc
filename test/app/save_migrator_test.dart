import 'dart:convert';

import 'package:evolution_inc/app/persistence/save_migrator.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';
import '../sim/helpers/runs.dart';

void main() {
  final content = shippedContent();

  Map<String, Object?> currentSave() {
    final sim = newRun(content)..submit(const PlaceLife(RegionId('brimming_basin')));
    for (var i = 0; i < 90; i++) {
      sim.step();
    }
    return (jsonDecode(jsonEncode(sim.toSave())) as Map).cast<String, Object?>();
  }

  test('a save from an older schema loads through its migration steps, in order', () {
    // A made-up schema 0 that called the seed «runSeed» and had no deck.
    final old = currentSave()
      ..['schemaVersion'] = 0
      ..['runSeed'] = currentSave()['seed']
      ..remove('seed')
      ..remove('deck');
    final steps = <SaveMigration>[
      (from: 0, migrate: (s) => {...s, 'seed': s['runSeed'], 'deck': <Object>[]}..remove('runSeed')),
    ];
    final migrated = migrateSave(old, steps: steps);
    expect(migrated['schemaVersion'], saveSchemaVersion);
    final sim = Simulation.fromSave(content, migrated);
    expect(sim.snapshot.tick, 90);
    sim.step();
  });

  test('a current save passes through; a newer one or a gap in the steps is refused', () {
    final save = currentSave();
    expect(migrateSave(save), same(save));
    expect(() => migrateSave({...save, 'schemaVersion': saveSchemaVersion + 1}), throwsFormatException);
    expect(() => migrateSave({...save, 'schemaVersion': 0}), throwsFormatException);
  });
}
