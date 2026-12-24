import 'dart:io';

import 'package:evolution_inc/app/achievements/achievement_defs.dart';
import 'package:evolution_inc/app/achievements/achievement_observer.dart';
import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/achievements/notebook_store.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
import 'package:evolution_inc/game/world_backdrop.dart';
import 'package:evolution_inc/game/world_map_view.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:flutter/widgets.dart' show Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';

import '../sim/helpers/content_files.dart';

/// A tick source driven by hand.
final class ManualTicks implements TickSource {
  void Function(Duration)? _onTick;
  bool get running => _onTick != null;

  @override
  void start(void Function(Duration elapsed) onTick) => _onTick = onTick;

  @override
  void stop() => _onTick = null;

  void frame(Duration elapsed) => _onTick?.call(elapsed);
}

final class FixedSeeds implements SeedSource {
  FixedSeeds([this.seeds = const [7]]);

  final List<int> seeds;
  var _i = 0;

  @override
  int nextSeed() => seeds[_i++ % seeds.length];
}

final class FixedClock implements Clock {
  FixedClock(this.time);

  DateTime time;

  @override
  DateTime now() => time;
}

final ContentCatalog testContent = shippedContent();

final AchievementList testAchievements = AchievementList.parse(File('assets/data/$achievementsFileName').readAsStringSync());

/// [map]: with the real world map, in the game and behind the Title.
AppServices testServices({
  AppSettings settings = const AppSettings(),
  ManualTicks? ticks,
  ContentCatalog? content,
  Clock? clock,
  SaveRepository? saves,
  LeaderboardRepository? leaderboard,
  NotebookStore? notebook,
  bool map = false,
  SoundEngine soundEngine = const SilentEngine(),
}) {
  final stored = SettingsController(MemorySettingsRepository(settings), settings);
  final time = clock ?? FixedClock(DateTime.utc(2026, 12, 6));
  final achievements = AchievementObserver(notebook ?? testNotebook(clock: time, content: content));
  return AppServices(
    content: content ?? testContent,
    controller: testController(ticks: ticks, content: content, settings: stored, observer: achievements),
    achievements: achievements,
    settings: stored,
    saves: saves ?? MemorySaveRepository(),
    leaderboard: leaderboard ?? MemoryLeaderboardRepository(),
    clock: time,
    soundEngine: soundEngine,
    mapBuilder: map ? (context) => WorldMapView(services: AppScope.of(context)) : null,
    backdropBuilder: map ? (context, cover) => WorldBackdrop(services: AppScope.of(context), cover: cover) : null,
  );
}

NotebookStore testNotebook({
  required Clock clock,
  ContentCatalog? content,
  NotebookRepository? repository,
  Notebook? book,
  AchievementList? achievements,
}) =>
    NotebookStore(
      achievements: achievements ?? testAchievements,
      content: content ?? testContent,
      clock: clock,
      repository: repository ?? MemoryNotebookRepository(),
      book: book,
    );

GameController testController({
  ManualTicks? ticks,
  ContentCatalog? content,
  SettingsController? settings,
  StepObserver? observer,
}) => GameController(
  content: content ?? testContent,
  seeds: FixedSeeds(),
  ticks: ticks ?? ManualTicks(),
  settings: settings ?? SettingsController(MemorySettingsRepository(), const AppSettings()),
  observer: observer,
);

/// The two phones every screen must work on (08 §2), in landscape.
const smallPhone = Size(667, 375);
const largePhone = Size(932, 430);

/// Scrolls the last list on screen (a panel's, a sheet's) until [finder] is
/// there to see and tap.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 80, scrollable: find.byType(Scrollable).last);
  await tester.pumpAndSettle();
}

/// Puts the test on a phone of [size].
void onPhone(WidgetTester tester, [Size size = smallPhone]) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// The test's clock, as the time of a touch: `tapAt` and `startGesture` say
/// zero every time, and the map tells a double tap by its touches' times.
Duration touchTime(WidgetTester tester) => Duration(microseconds: tester.binding.clock.now().microsecondsSinceEpoch);

/// Settles, and waits until a card that has just opened takes touches.
Future<void> settleCard(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(AppMotion.cardHold);
}

/// A tap at the time it is, its finger down for [held].
Future<void> touchAt(WidgetTester tester, Offset at, {Duration held = Duration.zero}) async {
  final finger = await tester.createGesture();
  await finger.down(at, timeStamp: touchTime(tester));
  if (held > Duration.zero) await tester.pump(held);
  await finger.up(timeStamp: touchTime(tester));
}
