import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/game_controller.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/app/settings.dart';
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

AppServices testServices({AppSettings settings = const AppSettings(), ManualTicks? ticks, ContentCatalog? content}) {
  final stored = SettingsController(MemorySettingsRepository(settings), settings);
  return AppServices(
    content: content ?? testContent,
    controller: testController(ticks: ticks, content: content, settings: stored),
    settings: stored,
    saves: MemorySaveRepository(),
    leaderboard: MemoryLeaderboardRepository(),
    clock: FixedClock(DateTime.utc(2026, 12, 6)),
  );
}

GameController testController({ManualTicks? ticks, ContentCatalog? content, SettingsController? settings}) => GameController(
      content: content ?? testContent,
      seeds: FixedSeeds(),
      ticks: ticks ?? ManualTicks(),
      settings: settings ?? SettingsController(MemorySettingsRepository(), const AppSettings()),
    );
