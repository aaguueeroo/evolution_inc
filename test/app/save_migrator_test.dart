import 'dart:convert';
import 'dart:io';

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

  /// A real save written by an earlier version (Water, seed 7): schema 1 at
  /// tick 500 with every region settled, schema 2 at tick 200 with both kinds
  /// of pickup on the map, schema 3 (Normal, content 0.5.0) at tick 481 with an
  /// offer pending and another declined before.
  Map<String, Object?> released(int schema) =>
      (jsonDecode(File('test/fixtures/saves/schema_$schema.json').readAsStringSync()) as Map).cast<String, Object?>();

  test('a schema 1 save, from before pickups, plays on to the end of its era', () {
    final old = released(1);
    final sim = Simulation.fromSave(content, migrateSave(old));
    expect(sim.snapshot.tick, 500);
    expect(sim.snapshot.pickups, isEmpty);
    expect(sim.snapshot.difficulty, Difficulty.gentle);
    final rng = (sim.toSave()['rng']! as Map)['pickups'];
    expect(rng, (newRun(content, seed: old['seed']! as int).toSave()['rng']! as Map)['pickups'], reason: 'seeded as at run start');
    expect(sim.snapshot.log.map((l) => l.event).whereType<EpBonus>().where((e) => e.reason == EpBonusReason.colony), isNotEmpty);

    final appeared = <PickupKind>{};
    while (sim.snapshot.status == RunStatus.running) {
      appeared.addAll(sim.step().events.whereType<PickupAppeared>().map((e) => e.kind));
    }
    expect(appeared, {PickupKind.naturalSelection}, reason: 'regions settled before were already paid');
  });

  test('a schema 2 save, from before difficulty levels, plays on as Gentle with its pickups', () {
    final old = released(2);
    final migrated = migrateSave(old);
    final sim = Simulation.fromSave(content, migrated);
    expect(sim.snapshot.difficulty, Difficulty.gentle);
    expect(sim.snapshot.pickups, hasLength(((old['player']! as Map)['pickups'] as List).length));
    expect(sim.snapshot.pickups.map((p) => p.kind).toSet(), PickupKind.values.toSet());
    expect((migrated['rng']! as Map)['pickups'], (old['rng']! as Map)['pickups']);
    while (sim.snapshot.status == RunStatus.running) {
      sim.step();
    }
    expect(sim.snapshot.outcome!.difficulty, Difficulty.gentle);
  });

  test('a schema 3 save, from before declined genes were kept, still has its offer and remembers the next no', () {
    final old = released(3);
    final sim = Simulation.fromSave(content, migrateSave(old));
    expect(sim.snapshot.difficulty, Difficulty.normal);
    final gene = sim.snapshot.offer!.gene;
    sim.submit(const AnswerOffer(accept: false));
    expect(((sim.toSave()['player']! as Map)['declined'] as Map).keys, [gene.value]);
    while (sim.snapshot.status == RunStatus.running) {
      sim.step();
    }
  });

  test('a current save passes through; a newer one or a gap in the steps is refused', () {
    final save = currentSave();
    expect(migrateSave(save), same(save));
    expect(() => migrateSave({...save, 'schemaVersion': saveSchemaVersion + 1}), throwsFormatException);
    expect(() => migrateSave({...save, 'schemaVersion': 0}), throwsFormatException);
  });
}
