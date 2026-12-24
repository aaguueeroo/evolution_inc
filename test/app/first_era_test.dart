// The difficulty a first-ever era comes on, and what ends it (OI-63).

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/run_store.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:flutter_test/flutter_test.dart';

import '../ui/test_app.dart';

void main() {
  /// Life placed at the picker's level, a moment ago: too short for Best eras.
  Future<AppServices> firstEra({AppSettings settings = const AppSettings(), LeaderboardRepository? leaderboard}) async {
    final s = testServices(settings: settings, leaderboard: leaderboard);
    await s.runs.start();
    s.controller
      ..newRun(const OriginId('water'), s.settings.value.lastDifficulty)
      ..submit(const PlaceLife(RegionId('brimming_basin')))
      ..advance(5);
    return s;
  }

  test('Gentle until an era has ended, also one too short for Best eras', () async {
    final s = await firstEra();
    expect(s.controller.snapshot.value!.difficulty, Difficulty.gentle);
    // Left and continued: it hasn't ended.
    await s.runs.saveAndClose();
    expect(s.settings.value.lastDifficulty, Difficulty.gentle);
    s.runs.resumeSaved();
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    expect(await s.bestEras.loadAll(), isEmpty);
    expect(s.settings.value.lastDifficulty, Difficulty.normal);
  });

  test('a saved first era that a new one replaces has ended', () async {
    final s = await firstEra();
    await s.runs.saveAndClose();
    await s.runs.replaceSaved();
    expect(s.settings.value.lastDifficulty, Difficulty.normal);
  });

  test('a level picked before the first era stays after it', () async {
    final s = await firstEra(settings: const AppSettings(lastDifficulty: Difficulty.gentle));
    s.controller.submit(const EndRun());
    await pumpEventQueue();
    expect(s.settings.value.lastDifficulty, Difficulty.gentle);
  });

  test('a player with eras from before the setting existed is still offered Normal, before New era can be tapped', () async {
    final leaderboard = MemoryLeaderboardRepository();
    await leaderboard.store([
      {'an era': 'this version cannot read'},
    ]);
    final s = testServices(leaderboard: leaderboard);
    Difficulty? offered;
    s.runs.saved.addListener(() => offered = s.settings.value.lastDifficulty);
    await s.runs.start();
    expect(s.runs.saved.value, isA<NoSave>());
    expect(offered, Difficulty.normal);
  });
}
