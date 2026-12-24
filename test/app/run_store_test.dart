import 'dart:convert';
import 'dart:io';

import 'package:evolution_inc/app/app_limits.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/run_store.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';

/// A save slot in memory that counts its writes, and can fail them.
final class CountingSaves implements SaveRepository {
  final _slot = MemorySaveRepository();
  var writes = 0;
  var full = false;

  /// The slot can't be emptied.
  var stuck = false;

  Map<String, Object?>? get saved => _slot.saved;
  set saved(Map<String, Object?>? v) => _slot.saved = v;

  @override
  Future<Map<String, Object?>?> read() => _slot.read();

  @override
  Future<void> write(Map<String, Object?> save) {
    writes++;
    if (full) return Future.error(const FileSystemException('no space left'));
    return _slot.write(save);
  }

  @override
  Future<void> clear() => stuck ? Future.error(const FileSystemException('in use')) : _slot.clear();
}

/// Best eras that can't be written while [full].
final class FullLeaderboard implements LeaderboardRepository {
  final _entries = MemoryLeaderboardRepository();
  var full = true;

  @override
  Future<List<Map<String, Object?>>> load() => _entries.load();

  @override
  Future<void> store(List<Map<String, Object?>> entries) =>
      full ? Future.error(const FileSystemException('no space left')) : _entries.store(entries);
}

void main() {
  final perEpoch = testContent.balance.ticksPerEpoch;

  /// A placed Water run on fresh fakes, with the store started.
  Future<(AppServices, CountingSaves)> placed({LeaderboardRepository? leaderboard}) async {
    final saves = CountingSaves();
    final base = testServices();
    final s = AppServices(
      content: base.content,
      controller: base.controller,
      settings: base.settings,
      saves: saves,
      leaderboard: leaderboard ?? MemoryLeaderboardRepository(),
      clock: base.clock,
    );
    await s.runs.start();
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle)
      ..submit(const PlaceLife(RegionId('brimming_basin')));
    return (s, saves);
  }

  String saveOf(AppServices s) => jsonEncode(s.controller.simulation!.toSave());

  test('autosaves on every new epoch and when the app leaves the foreground, not before placement', () async {
    final (s, saves) = await placed();
    expect(saves.saved, isNull, reason: 'placing is not an epoch yet');
    s.controller.advance(perEpoch * 2 + 5); // three epochs began
    await Future<void>.delayed(Duration.zero);
    expect(saves.writes, 3);
    final afterEpochs = saves.writes;

    s.controller.advance(3); // mid-epoch: no autosave
    await Future<void>.delayed(Duration.zero);
    expect(saves.writes, afterEpochs);
    s.runs.onLifecycle(AppLifecycleState.inactive);
    await s.runs.save();
    expect(saves.saved!['tick'], s.controller.snapshot.value!.tick);
    s.runs.onLifecycle(AppLifecycleState.resumed);
    final before = saves.writes;
    await Future<void>.delayed(Duration.zero);
    expect(saves.writes, before, reason: 'coming back writes nothing');

    s.controller.newRun(const OriginId('fire'), Difficulty.gentle);
    s.runs.onLifecycle(AppLifecycleState.paused);
    await Future<void>.delayed(Duration.zero);
    expect(saves.writes, before, reason: 'a run awaiting placement is not saved');
  });

  test('killed mid-epoch and reopened: Continue restores the last autosave, paused', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 3);
    await s.runs.save();
    final atAutosave = saveOf(s);
    s.controller
      ..play()
      ..advance(7); // lost with the kill

    // A new process: the same slot, new services.
    final base = testServices();
    final reopened = AppServices(
      content: base.content,
      controller: base.controller,
      settings: base.settings,
      saves: saves,
      leaderboard: MemoryLeaderboardRepository(),
      clock: base.clock,
    );
    await reopened.runs.start();
    final saved = reopened.runs.saved.value;
    expect(saved, isA<ReadySave>());
    expect((saved! as ReadySave).origin, const OriginId('water'));
    reopened.runs.resumeSaved();
    expect(saveOf(reopened), atAutosave);
    expect(reopened.controller.clock.value.paused, isTrue);
    expect(reopened.controller.origin, const OriginId('water'));
  });

  test('Save and quit writes the run, closes it, and offers it on the Title', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch + 5);
    final now = saveOf(s);
    await s.runs.saveAndClose();
    expect(jsonEncode(saves.saved), now);
    expect(s.controller.simulation, isNull);
    expect(s.runs.saved.value, isA<ReadySave>());
    s.runs.resumeSaved();
    expect(saveOf(s), now);
  });

  test('a failed autosave is reported and the run goes on; the next one can succeed', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch);
    await s.runs.save();
    final good = jsonEncode(saves.saved);
    saves.full = true;
    s.controller.advance(perEpoch);
    await s.runs.save();
    expect(s.runs.failedAutosaves.value, greaterThan(0));
    expect(jsonEncode(saves.saved), good);
    saves.full = false;
    final failures = s.runs.failedAutosaves.value;
    await s.runs.save();
    expect(s.runs.failedAutosaves.value, failures);
    expect(jsonEncode(saves.saved), saveOf(s));
  });

  test('Save and quit that fails keeps the run open; quitting anyway offers the last good save', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch);
    await s.runs.save();
    final good = jsonEncode(saves.saved);
    saves.full = true;
    s.controller.advance(5);
    expect(await s.runs.saveAndClose(), isFalse);
    expect(s.controller.simulation, isNotNull);
    await s.runs.closeUnsaved();
    expect(s.controller.simulation, isNull);
    s.runs.resumeSaved();
    expect(saveOf(s), good);
  });

  test('a corrupt save file shows as unreadable and stays until the first save of a new era', () async {
    final dir = Directory.systemTemp.createTempSync('evo-save');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/current_run.json')..writeAsStringSync('{"format": "evolution-inc-run", "schemaVer');
    final base = testServices();
    final s = AppServices(
      content: base.content,
      controller: base.controller,
      settings: base.settings,
      saves: FileSaveRepository(dir),
      leaderboard: MemoryLeaderboardRepository(),
      clock: base.clock,
    );
    await s.runs.start();
    expect(s.runs.saved.value, isA<UnreadableSave>());
    final corrupt = file.readAsStringSync();
    // An era that ends before its first save doesn't touch it either.
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..submit(const EndRun());
    await s.runs.save();
    await pumpEventQueue();
    expect(file.readAsStringSync(), corrupt);
    expect(s.runs.saved.value, isA<UnreadableSave>());

    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(1);
    await s.runs.save();
    expect(jsonDecode(file.readAsStringSync()), containsPair('tick', s.controller.snapshot.value!.tick));
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    // The disk takes its own time on a busy machine.
    for (var i = 0; i < 200 && file.existsSync(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(file.existsSync(), isFalse, reason: 'the new era cleared its own save');

    // A readable file of the wrong shape is unreadable too.
    file.writeAsStringSync('{"schemaVersion": 1, "format": "evolution-inc-run"}');
    await s.runs.check();
    expect(s.runs.saved.value, isA<UnreadableSave>());
  });

  test('a save from an incompatible version is scored into Best eras and cleared', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 4);
    await s.runs.save();
    final major = int.parse(testContent.contentVersion.split('.').first);
    saves.saved = {...saves.saved!, 'contentVersion': '${major + 1}.0.0'};
    await s.runs.check();
    expect(s.runs.saved.value, isA<IncompatibleSave>());
    expect(saves.saved, isNull);
    final best = await s.bestEras.load(Difficulty.gentle);
    expect(best, hasLength(1));
    expect(best.single.origin, const OriginId('water'));
    expect(best.single.outcome, isNull);
    expect(best.single.epochsSurvived, greaterThanOrEqualTo(3));
  });

  test('Best eras that cannot be written keep the old save for the next start, and it is not unreadable', () async {
    final best = FullLeaderboard();
    final (s, saves) = await placed(leaderboard: best);
    s.controller.advance(perEpoch * 4);
    await s.runs.save();
    final major = int.parse(testContent.contentVersion.split('.').first);
    saves.saved = {...saves.saved!, 'contentVersion': '${major + 1}.0.0'};
    await s.runs.check();
    expect(s.runs.saved.value, isA<IncompatibleSave>());
    expect(saves.saved, isNotNull);
    best.full = false;
    await s.runs.check();
    expect(saves.saved, isNull);
    expect(await s.bestEras.load(Difficulty.gentle), hasLength(1));
  });

  test('a finished era that cannot be recorded can be played on from its last save', () async {
    final (s, _) = await placed(leaderboard: FullLeaderboard());
    s.controller.advance(perEpoch * 4);
    final last = saveOf(s);
    await s.runs.saveAndClose();
    s.runs.resumeSaved();
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    s.runs.resumeSaved();
    expect(saveOf(s), last);
  });

  test('a finished era goes to Best eras with its rank, and the slot is cleared', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 2);
    await s.runs.save();
    expect(saves.saved, isNotNull);
    s.controller.submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    await s.runs.save();
    await Future<void>.delayed(Duration.zero);
    expect(saves.saved, isNull);
    expect(s.runs.saved.value, isA<NoSave>());
    final (era, rank) = s.runs.lastEra.value!;
    expect(rank, 1);
    expect(era.outcome, RunOutcome.endedByPlayer);
    expect(era.endedAt, DateTime.utc(2026, 12, 6));
    expect((await s.bestEras.load(Difficulty.gentle)).single.toJson(), era.toJson());
  });

  test('a new era over a saved run ends it and scores it', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 2);
    await s.runs.saveAndClose();
    await s.runs.replaceSaved();
    expect(saves.saved, isNull);
    expect(s.runs.saved.value, isA<NoSave>());
    final best = await s.bestEras.load(Difficulty.gentle);
    expect(best.single.outcome, RunOutcome.endedByPlayer);
  });

  test('a saved run that cannot be replaced can still continue; trying again scores it once', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 4);
    final before = saveOf(s);
    await s.runs.saveAndClose();
    saves.stuck = true;
    await s.runs.replaceSaved();
    s.runs.resumeSaved();
    expect(saveOf(s), before);
    expect(s.controller.snapshot.value!.status, RunStatus.running);
    s.controller.close();

    await s.runs.replaceSaved();
    saves.stuck = false;
    await s.runs.replaceSaved();
    expect(s.runs.saved.value, isA<NoSave>());
    expect(await s.bestEras.load(Difficulty.gentle), hasLength(1));
  });

  test('Best eras keeps the best $leaderboardSize of each level by score, earlier first on a tie', () async {
    final eras = BestEras(MemoryLeaderboardRepository());
    EraRecord era(int score, int day, {Difficulty difficulty = Difficulty.gentle, int? seed}) => EraRecord(
          score: score,
          tier: Tier.survivor,
          maxStage: Stage.complexLife,
          epochsSurvived: 24,
          peakPopulation: 100,
          origin: const OriginId('air'),
          difficulty: difficulty,
          seed: seed ?? day,
          contentVersion: '1.0.0',
          endedAt: DateTime.utc(2026, 1, day),
        );
    for (var i = 0; i < leaderboardSize; i++) {
      await eras.record(era(100 + i, 1, seed: 100 + i));
    }
    expect(await eras.record(era(50, 2)), isNull, reason: 'below the list');
    expect(await eras.record(era(1000, 3)), 1);
    expect(await eras.record(era(1000, 4)), 2, reason: 'a tie goes after the earlier era');
    final list = await eras.load(Difficulty.gentle);
    expect(list, hasLength(leaderboardSize));
    expect([for (final e in list.take(3)) e.score], [1000, 1000, 100 + leaderboardSize - 1]);

    // Another level has its own list: it ranks and trims apart.
    expect(await eras.record(era(10, 5, difficulty: Difficulty.harsh)), 1);
    expect(await eras.load(Difficulty.harsh), hasLength(1));
    expect(await eras.load(Difficulty.gentle), hasLength(leaderboardSize));
    expect(await eras.load(Difficulty.normal), isEmpty);
  });

  test('an era this version cannot read stays in the file, out of the list', () async {
    final newer = {'score': 9000, 'difficulty': 'nightmare'};
    final repository = MemoryLeaderboardRepository()..entries = [newer];
    final (s, _) = await placed();
    s.controller.submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    final eras = BestEras(repository);
    expect(await eras.record(s.runs.lastEra.value!.$1), 1);
    expect(await eras.load(Difficulty.gentle), hasLength(1));
    expect(repository.entries, hasLength(2));
    expect(repository.entries, contains(newer));
  });

  test('an era recorded before levels existed reads as Gentle', () async {
    final (s, _) = await placed();
    s.controller.submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    final stored = s.runs.lastEra.value!.$1.toJson()..remove('difficulty');
    expect(EraRecord.fromJson(stored).difficulty, Difficulty.gentle);
  });

  test('a played era keeps its story and timeline through Best eras', () async {
    final (s, _) = await placed();
    final b = testContent.balance;
    s.controller.advance(b.ticksPerEpoch * b.epochsPerEra + 1);
    final snap = s.controller.snapshot.value!;
    expect(snap.status, RunStatus.ended);
    await Future<void>.delayed(Duration.zero);
    final (era, _) = s.runs.lastEra.value!;
    final stored = (await s.bestEras.load(Difficulty.gentle)).single;
    expect(stored.toJson(), era.toJson());
    if (snap.outcome!.outcome == RunOutcome.eraEnd) {
      expect(era.endEpoch, b.epochsPerEra);
    } else {
      expect(era.lastLoss, isNotNull);
      expect(era.markers.last.kind, EraMarkerKind.extinct);
    }
    expect(era.markers.where((m) => m.kind == EraMarkerKind.climate), isNotEmpty, reason: 'world events in an era');
    expect(era.markers.every((m) => m.epoch >= 1 && m.epoch <= b.epochsPerEra), isTrue);
    expect(era.genes, isNotNull);
  });
}
