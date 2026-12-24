import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/achievements/achievement_defs.dart';
import 'app/achievements/achievement_observer.dart';
import 'app/achievements/notebook_store.dart';
import 'app/app_scope.dart';
import 'app/content_loader.dart';
import 'app/game_controller.dart';
import 'app/persistence/repositories.dart';
import 'app/services.dart';
import 'app/settings.dart';
import 'app/sound/sound_engine.dart';
import 'game/world_backdrop.dart';
import 'game/world_map_view.dart';
import 'ui/app.dart';
import 'ui/launch_handover.dart';
import 'ui/screens/content_error_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Landscape only, both ways round (08).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  final content = await loadContent(rootBundle, validate: kDebugMode);
  final catalog = content.catalog;
  if (catalog == null) {
    runApp(ContentErrorApp(problems: content.problems));
    return;
  }
  final settingsRepository = PreferencesSettingsRepository();
  final settings = SettingsController(settingsRepository, await settingsRepository.load());
  final achievements = AchievementObserver(
    await NotebookStore.open(
      achievements: await loadAchievements(rootBundle),
      content: catalog,
      clock: const SystemClock(),
      repository: FileNotebookRepository(),
    ),
  );
  final services = AppServices(
    content: catalog,
    controller: GameController(
      content: catalog,
      seeds: SecureSeedSource(),
      ticks: FrameTickSource(),
      settings: settings,
      observer: achievements,
    ),
    achievements: achievements,
    settings: settings,
    saves: FileSaveRepository(),
    leaderboard: FileLeaderboardRepository(),
    clock: const SystemClock(),
    soundEngine: soundEngineForPlatform(),
    mapBuilder: (context) => WorldMapView(services: AppScope.of(context)),
    backdropBuilder: (context, cover) => WorldBackdrop(services: AppScope.of(context), cover: cover),
  );
  await loadLaunchMark();
  runApp(EvolutionIncApp(services: services));
}
