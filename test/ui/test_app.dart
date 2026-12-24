import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
import 'package:evolution_inc/sim/sim.dart';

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

AppServices testServices({
  AppSettings settings = const AppSettings(),
  ManualTicks? ticks,
  ContentCatalog? content,
  Clock? clock,
  SoundEngine soundEngine = const SilentEngine(),
}) => AppServices(
      content: content ?? testContent,
      controller: GameController(content: content ?? testContent, seeds: FixedSeeds(), ticks: ticks ?? ManualTicks()),
      settings: SettingsController(MemorySettingsRepository(settings), settings),
      saves: MemorySaveRepository(),
      leaderboard: MemoryLeaderboardRepository(),
      clock: clock ?? FixedClock(DateTime.utc(2026, 12, 6)),
      soundEngine: soundEngine,
    );
