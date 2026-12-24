// The app's composition root (architecture §13.1): everything wired once,
// handed down with an InheritedWidget, injected by constructor.

import 'package:flutter/widgets.dart';

import '../sim/sim.dart';
import 'achievements/achievement_observer.dart';
import 'achievements/notebook_store.dart';
import 'best_eras.dart';
import 'game_controller.dart';
import 'haptics.dart';
import 'map_controller.dart';
import 'persistence/repositories.dart';
import 'run_store.dart';
import 'services.dart';
import 'settings.dart';
import 'sound/sound_engine.dart';
import 'sound/sound_service.dart';

final class AppServices {
  AppServices({
    required this.content,
    required this.controller,
    required this.achievements,
    required this.settings,
    required this.saves,
    required this.leaderboard,
    required this.clock,
    this.soundEngine = const SilentEngine(),
    this.mapBuilder,
    this.backdropBuilder,
  });

  final ContentCatalog content;
  final GameController controller;

  /// The [controller]'s observer: news of what the era in play earns.
  final AchievementObserver achievements;
  NotebookStore get notebook => achievements.notebook;
  final SettingsController settings;
  final SaveRepository saves;
  final LeaderboardRepository leaderboard;
  final Clock clock;
  final MapController map = MapController();

  /// Best eras, over [leaderboard].
  late final BestEras bestEras = BestEras(leaderboard, onEraEnded: settings.eraEnded);

  /// Autosave and Continue; the app calls [RunStore.start].
  late final RunStore runs = RunStore(
    controller: controller,
    saves: saves,
    eras: bestEras,
    achievements: achievements,
    clock: clock,
    content: content,
  );

  final SoundEngine soundEngine;

  late final HapticsService haptics = HapticsService(settings: settings, clock: clock);

  /// Sounds and the vibrations of the world; the app calls
  /// [SoundService.start].
  late final SoundService sound =
      SoundService(engine: soundEngine, controller: controller, settings: settings, clock: clock, haptics: haptics);

  /// Builds the world map (lib/game), injected by main.dart so lib/ui never
  /// imports lib/game.
  final WidgetBuilder? mapBuilder;

  /// Builds the world as scenery behind the Title (lib/game), for a game
  /// whose chrome covers `cover` of the map; injected like [mapBuilder].
  final Widget Function(BuildContext context, EdgeInsets cover)? backdropBuilder;
}

final class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'no AppScope above this widget');
    return scope!.services;
  }

  /// Without subscribing: for initState and callbacks.
  static AppServices read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'no AppScope above this widget');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => !identical(services, oldWidget.services);
}
