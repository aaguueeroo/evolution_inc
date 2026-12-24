@Timeout(Duration(minutes: 3))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:evolution_inc/app/achievements/era_tally.dart';
import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/run_store.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/test_app.dart';
import 'era_harness.dart';

/// Whole eras through the app's own controller and store. Every date is a
/// tick, so equal notebooks mean the same things at the same ticks.
void main() {
  final script = competentEra();

  /// Plays [script] over [notebook], [chunk] ticks a frame, killing the app
  /// and continuing whenever [killAt] says so.
  Future<({MemoryNotebookRepository notebook, Map<String, Object?> run, List<String> told, List<HappeningPair> moments, AppServices app})> play({
    int Function()? chunk,
    bool Function(int tick)? killAt,
    MemoryNotebookRepository? notebook,
  }) async {
    final saves = MemorySaveRepository();
    final book = notebook ?? MemoryNotebookRepository();
    final told = <String>[];
    Future<AppServices> open() async {
      final s = await startApp(saves: saves, notebook: book);
      s.achievements.earned.listen((l) => told.addAll(l.map((a) => a.id)));
      return s;
    }

    var s = await open();
    s.controller.newRun(const OriginId('water'), Difficulty.gentle, seed: 7);
    var next = 0;
    late Map<String, Object?> run;
    late List<HappeningPair> moments;
    while (true) {
      final c = s.controller;
      final tick = c.snapshot.value!.tick;
      while (next < script.length && script[next].tick == tick) {
        c.submit(script[next++].command);
      }
      final until = next < script.length ? script[next].tick - tick : 1 << 20;
      c.advance(min(until, chunk?.call() ?? 1));
      if (c.snapshot.value!.status != RunStatus.running) {
        run = c.simulation!.toSave();
        moments = momentsOf(s.achievements.tally!);
        await pumpEventQueue();
        break;
      }
      if (killAt?.call(c.snapshot.value!.tick) ?? false) {
        await s.runs.save();
        await s.notebook.flush();
        await pumpEventQueue();
        s.runs.dispose();
        s = await open();
        s.runs.resumeSaved();
      }
    }
    return (notebook: book, run: run, told: told, moments: moments, app: s);
  }

  test('an era earns the same at the same ticks step by step, at 4x with uneven frames, and with many kills', () async {
    final steady = await play();
    final earned = (steady.notebook.saved!['achievements']! as Map).keys;
    expect(earned, containsAll(['complex_life', 'after_the_winter', 'first_society', 'whole_era']));
    expect(steady.told, [for (final id in earned) if (id != 'whole_era') id]);

    final random = Random(1);
    final fast = await play(chunk: () => 1 + random.nextInt(4));
    expect(fast.notebook.saved, {...steady.notebook.saved!});

    final killed = await play(killAt: (tick) => tick % 97 == 0);
    expect(killed.notebook.saved, steady.notebook.saved);
    expect(killed.told, steady.told);
    expect(killed.app.runs.lastEraNews!.achievements.map((a) => a.id), earned.toList().reversed);

    // The log alone would have told the same story.
    final snapshot = steady.app.controller.snapshot.value!;
    expect(snapshot.log.length, lessThan(logSize));
    expect(momentsOf(EraTally.rebuilt(snapshot, testContent, startedAt: DateTime.utc(2026))), steady.moments);
  });

  test('a full notebook changes nothing in the run', () async {
    final at = DateTime.utc(2026);
    final full = Notebook();
    for (final a in testAchievements.all) {
      full.earn(a.id, EarnedAchievement(at: at));
    }
    for (final g in testContent.genes) {
      full.develop(g.id, at, null);
    }
    final empty = await play(chunk: () => 4);
    final played = await play(chunk: () => 4, notebook: MemoryNotebookRepository()..saved = full.toJson());
    expect(jsonEncode(played.run), jsonEncode(empty.run));
    expect(played.told, isEmpty);
  });

  test('a stretch replayed differently after a kill keeps what it earned, told once', () async {
    final saves = MemorySaveRepository();
    final book = MemoryNotebookRepository();
    var s = await startApp(saves: saves, notebook: book);
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle, seed: 7)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(5);
    await s.runs.save();
    s.runs.dispose(); // no autosave from here on
    while (!s.notebook.book.isEarned('complex_life')) {
      s.controller.advance(1);
    }
    await s.notebook.flush();

    s = await startApp(saves: saves, notebook: book);
    final told = <String>[];
    s.achievements.earned.listen((l) => told.addAll(l.map((a) => a.id)));
    s.runs.resumeSaved();
    expect(s.controller.snapshot.value!.tick, 5);
    while (s.controller.snapshot.value!.stage == Stage.cells) {
      s.controller.advance(3);
    }
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    expect(told, isNot(contains('complex_life')));
    expect(s.runs.lastEraNews!.achievements.map((a) => a.id), contains('complex_life'));
    expect(saves.saved, isNull);
  });

  test('a kill while the notebook is still being written loses nothing: the save waits for it', () async {
    final saves = MemorySaveRepository();
    final book = SlowNotebookRepository();
    var s = await startApp(saves: saves, notebook: book);
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle, seed: 7)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(5);
    await s.runs.save();
    book.held = Completer(); // never written: the app is killed before
    while (!s.notebook.book.isEarned('complex_life')) {
      s.controller.advance(1);
    }
    unawaited(s.runs.save());
    await pumpEventQueue();
    s.runs.dispose();

    book.held = null;
    s = await startApp(saves: saves, notebook: book);
    s.runs.resumeSaved();
    while (s.controller.snapshot.value!.epoch < 6) {
      s.controller.advance(1);
    }
    await s.runs.save();
    expect((book.saved!['achievements']! as Map).keys, contains('complex_life'));
  });

  test('an ended era reaches Best eras, and leaves the slot, only after the notebook; killed before, it counts once', () async {
    final saves = MemorySaveRepository();
    final book = SlowNotebookRepository();
    final eras = MemoryLeaderboardRepository();
    var s = await startApp(saves: saves, notebook: book, leaderboard: eras);
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle, seed: 7)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(testContent.balance.ticksPerEpoch * 4);
    await s.runs.save();
    book.held = Completer(); // never written: the app is killed before
    s.notebook.changed();
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    expect(await s.bestEras.loadAll(), isEmpty);
    expect(saves.saved, isNotNull);
    s.runs.dispose();

    book.held = null;
    s = await startApp(saves: saves, notebook: book, leaderboard: eras);
    s.runs.resumeSaved();
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    expect(await s.bestEras.loadAll(), hasLength(1));
    expect(saves.saved, isNull);
  });

  test('the engine loads a save with a tally, without one, and with a broken one', () async {
    final saves = MemorySaveRepository();
    final s = await startApp(saves: saves, notebook: MemoryNotebookRepository());
    s.controller
      ..newRun(const OriginId('water'), Difficulty.gentle, seed: 7)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(400);
    await s.runs.save();
    final save = (jsonDecode(jsonEncode(saves.saved)) as Map).cast<String, Object?>();
    final live = s.achievements.tally!;
    for (final (eraTally, rebuilt) in [(save['eraTally'], false), (null, true), ('nonsense', true)]) {
      final again = await startApp(
        saves: MemorySaveRepository()..saved = {...save, 'eraTally': eraTally},
        notebook: MemoryNotebookRepository(),
      );
      expect(again.runs.saved.value, isA<ReadySave>());
      again.runs.resumeSaved();
      final tally = again.achievements.tally!;
      expect(tally.rebuilt, rebuilt);
      expect(momentsOf(tally), momentsOf(live));
      if (!rebuilt) expect(tally.toJson(), live.toJson());
    }
  });
}

typedef HappeningPair = (String, String?);

List<HappeningPair> momentsOf(EraTally t) => [for (final m in t.moments) (m.what.id, m.ref)];
