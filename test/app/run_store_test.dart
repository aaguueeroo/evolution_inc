import 'dart:convert';
import 'dart:io';

import 'package:evolution_inc/app/achievements/era_tally.dart';
import 'package:evolution_inc/app/app_limits.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/best_eras.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/run_store.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';
import 'achievements/era_harness.dart';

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
      achievements: base.achievements,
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

  /// The run in the slot, without the era's tally.
  String savedRun(CountingSaves saves) => jsonEncode({...saves.saved!}..remove('eraTally')..remove('genesSeen'));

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
    s.runs.genesSeen = const {GeneId('ember_skin'), GeneId('slow_burn')};
    await s.runs.save();
    final atAutosave = saveOf(s);
    s.runs.dispose(); // killed: nothing more reaches the slot
    s.controller
      ..play()
      ..advance(7); // lost with the kill

    // A new process: the same slot, new services.
    final base = testServices();
    final reopened = AppServices(
      content: base.content,
      controller: base.controller,
      achievements: base.achievements,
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
    expect(reopened.runs.genesSeen, s.runs.genesSeen, reason: 'the Genes button counts as new only what is');
    expect(reopened.controller.clock.value.paused, isTrue);
    expect(reopened.controller.origin, const OriginId('water'));
  });

  test('Save and quit writes the run, closes it, and offers it on the Title', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch + 5);
    final now = saveOf(s);
    await s.runs.saveAndClose();
    expect(savedRun(saves), now);
    expect(s.controller.simulation, isNull);
    expect(s.runs.saved.value, isA<ReadySave>());
    s.runs.resumeSaved();
    expect(saveOf(s), now);
  });

  test('a failed autosave is reported and the run goes on; the next one can succeed', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch);
    await s.runs.save();
    final good = savedRun(saves);
    saves.full = true;
    s.controller.advance(perEpoch);
    await s.runs.save();
    expect(s.runs.failedAutosaves.value, greaterThan(0));
    expect(savedRun(saves), good);
    saves.full = false;
    final failures = s.runs.failedAutosaves.value;
    await s.runs.save();
    expect(s.runs.failedAutosaves.value, failures);
    expect(savedRun(saves), saveOf(s));
  });

  test('Save and quit that fails keeps the run open; quitting anyway offers the last good save', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch);
    await s.runs.save();
    final good = savedRun(saves);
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
      achievements: base.achievements,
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
    expect(s.runs.saved.value, isA<IncompatibleSave>().having((x) => x.counts, 'counts', isTrue));
    expect(saves.saved, isNull);
    final best = await s.bestEras.load(Difficulty.gentle);
    expect(best, hasLength(1));
    expect(best.single.origin, const OriginId('water'));
    expect(best.single.outcome, isNull);
    expect(best.single.epochsSurvived, greaterThanOrEqualTo(3));
  });

  test('an incompatible save closed too young is cleared without a place in Best eras, and says so', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch);
    await s.runs.save();
    final major = int.parse(testContent.contentVersion.split('.').first);
    saves.saved = {...saves.saved!, 'contentVersion': '${major + 1}.0.0'};
    await s.runs.check();
    expect(s.runs.saved.value, isA<IncompatibleSave>().having((x) => x.counts, 'counts', isFalse));
    expect(saves.saved, isNull);
    expect(await s.bestEras.load(Difficulty.gentle), isEmpty);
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

  group('a finished era that Best eras could not store', () {
    /// Ended at epoch 6, with its last save still in the slot.
    Future<(AppServices, CountingSaves, FullLeaderboard, EraRecord)> ended() async {
      final best = FullLeaderboard();
      final (s, saves) = await placed(leaderboard: best);
      s.controller.advance(perEpoch * 5 + 3);
      await pumpEventQueue();
      s.controller
        ..advance(perEpoch ~/ 2) // lived after its last save
        ..submit(const EndRun());
      await pumpEventQueue();
      expect(s.runs.saved.value, isA<ReadySave>());
      return (s, saves, best, s.runs.lastEra.value!.$1);
    }

    /// New era from the summary, which asks nothing, as far as [epochs].
    Future<void> another(AppServices s, {int epochs = 2}) async {
      s.controller
        ..newRun(const OriginId('fire'), Difficulty.gentle, seed: 77)
        ..submit(PlaceLife(s.controller.snapshot.value!.startRegions.first.region))
        ..advance(perEpoch * (epochs - 1) + 1);
      await pumpEventQueue();
    }

    Future<List<Map<String, Object?>>> stored(AppServices s) async =>
        [for (final e in await s.bestEras.load(Difficulty.gentle)) e.toJson()];

    test('is stored before the next era takes its slot', () async {
      final (s, saves, best, era) = await ended();
      best.full = false;
      await another(s);
      expect(await stored(s), [era.toJson()]);
      expect(saves.saved!['origin'], 'fire');
      expect(s.runs.failedAutosaves.value, 0);
      expect(s.runs.lastEra.value, (era, 1));
    });

    test('keeps the slot while it still cannot be, and the autosave says it failed', () async {
      final (s, saves, best, era) = await ended();
      final slot = savedRun(saves);
      await another(s);
      expect(savedRun(saves), slot, reason: 'closed now, the ended era is still there');
      expect(s.runs.failedAutosaves.value, greaterThan(0));
      best.full = false;
      s.controller.advance(perEpoch);
      await pumpEventQueue();
      expect(await stored(s), [era.toJson()]);
      expect(saves.saved!['origin'], 'fire');
    });

    test('is scored as it ended when a new era replaces it from the Title', () async {
      final (s, saves, best, era) = await ended();
      best.full = false;
      await s.runs.replaceSaved();
      expect(await stored(s), [era.toJson()]);
      expect(saves.saved, isNull);
    });

    test('is not stored if it goes on from its last save, only when it ends again', () async {
      final (s, _, best, _) = await ended();
      best.full = false;
      s.runs.resumeSaved();
      s.controller.advance(perEpoch);
      await pumpEventQueue();
      expect(await stored(s), isEmpty);
      s.controller.submit(const EndRun());
      await pumpEventQueue();
      expect(await stored(s), [s.runs.lastEra.value!.$1.toJson()]);
    });
  });

  test('a finished era goes to Best eras with its rank, and the slot is cleared', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 3 + 1);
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
    s.controller.advance(perEpoch * 3 + 1);
    await s.runs.saveAndClose();
    await s.runs.replaceSaved();
    expect(saves.saved, isNull);
    expect(s.runs.saved.value, isA<NoSave>());
    final best = await s.bestEras.load(Difficulty.gentle);
    expect(best.single.outcome, RunOutcome.endedByPlayer);
  });

  test('an era the player closes is ranked from its fourth epoch; one that ends on its own, always', () async {
    Future<(EraRecord, int?)> closedAfter(int ticks) async {
      final (s, _) = await placed();
      s.controller.advance(ticks);
      s.controller.submit(const EndRun());
      await Future<void>.delayed(Duration.zero);
      await s.runs.save();
      await Future<void>.delayed(Duration.zero);
      // A short era keeps what it earned, though it isn't ranked.
      expect(
        [for (final a in s.runs.lastEraNews!.achievements) a.id],
        [if (s.controller.snapshot.value!.stage != Stage.cells) 'complex_life'],
      );
      return s.runs.lastEra.value!;
    }

    for (final (ticks, counts) in [(5, false), (perEpoch * 3 - 1, false), (perEpoch * 3, true)]) {
      final (era, rank) = await closedAfter(ticks);
      expect(era.counts, counts, reason: 'after $ticks ticks');
      expect(rank, counts ? 1 : null, reason: 'after $ticks ticks');
    }

    // Over a young save.
    final (young, _) = await placed();
    young.controller.advance(perEpoch);
    await young.runs.saveAndClose();
    await young.runs.replaceSaved();
    expect(await young.bestEras.load(Difficulty.gentle), isEmpty);

    final eras = BestEras(MemoryLeaderboardRepository());
    EraRecord early(RunOutcome? outcome) => EraRecord(
          score: 10,
          tier: Tier.extinct,
          maxStage: Stage.cells,
          epochsSurvived: 1,
          peakPopulation: 5,
          origin: const OriginId('air'),
          difficulty: Difficulty.gentle,
          seed: 1,
          contentVersion: '1.0.0',
          endedAt: DateTime.utc(2026),
          outcome: outcome,
        );
    expect(await eras.record(early(RunOutcome.extinct)), 1);
    expect(await eras.record(early(null)), isNull, reason: 'a save that cannot continue');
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

  test('killed after Best eras is written and before the slot is cleared: the era is recorded once', () async {
    final (s, saves) = await placed();
    s.controller.advance(perEpoch * 3 + 1);
    await s.runs.save();
    final slot = saves.saved;
    s.controller.submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    final first = s.runs.lastEra.value!.$1;
    s.runs.dispose();

    /// The app again over the same files, with the slot as the kill left it.
    Future<AppServices> reopened(Map<String, Object?>? slot) async {
      saves.saved = slot;
      final again = testServices(saves: saves, leaderboard: s.leaderboard);
      await again.runs.start();
      return again;
    }

    // Continue, and a longer end.
    final again = await reopened(slot);
    again.runs.resumeSaved();
    again.controller
      ..advance(perEpoch)
      ..submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    expect(again.runs.lastEra.value!.$2, 1);
    final kept = (await again.bestEras.loadAll()).single;
    expect(kept.epochsSurvived, first.epochsSurvived + 1, reason: 'the era as the player ended it');

    // New era over the save, and an update the save doesn't survive.
    await (await reopened(slot)).runs.replaceSaved();
    expect(await again.bestEras.loadAll(), hasLength(1));
    final major = int.parse(testContent.contentVersion.split('.').first);
    await reopened({...slot!, 'contentVersion': '${major + 1}.0.0'});
    expect(await again.bestEras.loadAll(), hasLength(1));

    // Another world of the same origin and level is another era.
    await again.bestEras.record(EraRecord.fromJson({...first.toJson(), 'seed': first.seed + 1}));
    expect(await again.bestEras.loadAll(), hasLength(2));
  });

  test('an era this version cannot read stays in the file, out of the list', () async {
    final newer = {'score': 9000, 'difficulty': 'nightmare'};
    final repository = MemoryLeaderboardRepository()..entries = [newer];
    final (s, _) = await placed();
    s.controller
      ..advance(perEpoch * 3 + 1)
      ..submit(const EndRun());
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

  test('an era keeps what the next stage needed and what it had of it; an older one says nothing', () async {
    final (s, _) = await placed();
    s.controller
      ..advance(perEpoch * 3 + 1)
      ..submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    final era = s.runs.lastEra.value!.$1;
    final stored = EraRecord.fromJson((await s.bestEras.loadAll()).single.toJson());
    final b = testContent.balance;
    expect(era.maxStage, Stage.complexLife);
    expect([for (final n in stored.needs) (n.kind, n.trait, n.required, n.current)], [
      (StageCheckKind.trait, Traits.intelligence, b.socInt, 0),
      (StageCheckKind.trait, Traits.cooperation, b.socCoop, 0),
      (StageCheckKind.trait, Traits.communication, b.socComm, 0),
    ]);

    // Still in Cells: the most it had, not what was left.
    final (young, _) = await placed();
    young.controller
      ..advance(perEpoch)
      ..submit(const EndRun());
    await Future<void>.delayed(Duration.zero);
    final cells = young.runs.lastEra.value!.$1;
    expect([for (final n in cells.needs) (n.kind, n.required, n.current)], [
      (StageCheckKind.population, b.pComplex, cells.peakPopulation),
      (StageCheckKind.settledRegions, b.complexRegions, 1),
    ]);
    expect(EraRecord.fromJson(stored.toJson()..remove('needs')).needs, isEmpty);

    // Knowledge shrinks when cohesion fails: the era's most is what counts.
    final society = StagedEra();
    void knowing(double k) {
      society.state
        ..stage = Stage.society
        ..society = SocietyState(status: SocietyStatus.values.first, cohesion: 1, knowledge: k);
      society.see();
    }

    knowing(b.kCiv * 0.8);
    knowing(b.kCiv * 0.3);
    final tally = EraTally.fromJson(society.observer.tally!.toJson());
    society.end(RunOutcome.endedByPlayer);
    EraRecord record(double? knowledge) => EraRecord.ended(
      society.sim.snapshot,
      contentVersion: '1.0.0',
      endedAt: DateTime.utc(2026),
      knowledge: knowledge,
    );
    expect(record(tally.knowledge).needs.single.current, closeTo(b.kCiv * 0.8, 1e-9));
    expect(record(null).needs, isEmpty, reason: 'an era that did not keep it');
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
