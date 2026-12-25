import 'dart:math' show sqrt;

import 'command_system.dart';
import 'commands.dart';
import 'content/content_catalog.dart';
import 'ids.dart';
import 'pipeline.dart';
import 'rng.dart';
import 'rules/environment.dart';
import 'rules/events.dart';
import 'run_types.dart';
import 'sim_events.dart';
import 'snapshot.dart';
import 'snapshot_builder.dart';
import 'state/run_state.dart';
import 'state/state_codec.dart';
import 'systems/core_systems.dart';
import 'tick_context.dart';

/// Version of the rules engine (saves record it, architecture §11).
const String engineVersion = '1.5.0';

final class NewRunParams {
  const NewRunParams({required this.origin, required this.seed, this.difficulty = Difficulty.gentle});

  final OriginId origin;
  final Difficulty difficulty;

  /// 32-bit unsigned (D1).
  final int seed;
}

/// Why a save can't continue under the installed content (§11.3).
enum IncompatibleReason {
  /// Another major content version.
  majorVersion,

  /// `TICKS_PER_EPOCH` changed, so the save's epochs would mean other times.
  timeConstants,

  /// An id the save names no longer exists, or the world changed.
  missingContent,
}

/// What a save that can't continue scored, for the leaderboard (§11.3): the
/// species counts as alive (END-4), the score uses the installed weights.
final class SavedRunScore {
  const SavedRunScore({
    required this.score,
    required this.tier,
    required this.maxStage,
    required this.epochsSurvived,
    required this.peakPopulation,
    required this.origin,
    required this.difficulty,
    required this.seed,
    required this.contentVersion,
  });

  final int score;
  final Tier tier;
  final Stage maxStage;
  final int epochsSurvived;
  final double peakPopulation;
  final String origin;
  final Difficulty difficulty;
  final int seed;
  final String contentVersion;
}

/// The outcome of [Simulation.load].
sealed class LoadResult {
  const LoadResult();
}

/// The run continues. [exact] when the content is the very same (same hash),
/// so the run is still replayable from its command log; otherwise it
/// continues with the new numbers of a balance patch.
final class Resumed extends LoadResult {
  const Resumed(this.simulation, {required this.exact});

  final Simulation simulation;
  final bool exact;
}

/// The run can't continue; [score] is what it reached.
final class Incompatible extends LoadResult {
  const Incompatible(this.reason, this.detail, this.score);

  final IncompatibleReason reason;
  final String detail;
  final SavedRunScore score;
}

/// What one step() or submit() produced.
final class StepResult {
  StepResult(this.snapshot, List<SimEvent> events) : events = List.unmodifiable(events);

  final Snapshot snapshot;
  final List<SimEvent> events;
}

/// The simulation's API (architecture §6.1): commands in, snapshots and
/// events out. Pure Dart; deterministic for the same content, seed, origin
/// and command log (§10).
final class Simulation {
  Simulation._(this.content, this._state) : _builder = SnapshotBuilder(content) {
    _snapshot = _builder.build(_state);
  }

  /// RUN-1: a new run waiting for the player to place life, on [files] as the
  /// chosen level plays them (DIFF-1).
  factory Simulation.newRun(ContentCatalog files, NewRunParams params) {
    final content = files.effective(params.difficulty);
    final origin = content.originById[params.origin] ?? (throw ArgumentError.value(params.origin.value, 'origin'));
    final seed = params.seed & 0xffffffff;
    final regions = [for (final r in content.regions) RegionState(r)];
    final state = RunState(
      seed: seed,
      origin: origin,
      difficulty: params.difficulty,
      regions: regions,
      routes: [for (final r in content.routes) RouteState(r)],
      species: [SpeciesState.player(origin), for (final r in content.rivals) SpeciesState.rival(r)],
      player: PlayerState(ep: content.balance.epStart),
      rivals: [for (final r in content.rivals) RivalSlot(r)],
      deck: {
        for (final e in content.events)
          if (e.deck != null) e.id: DeckRecord(),
      },
      rng: RngStreams.seeded(seed, content.rivals.map((r) => r.id)),
    );
    // ENV-3: the climate and route schedules become event instances.
    scheduleEvents(state, content);
    // GENE-3: root genes are revealed from the start.
    for (final g in content.genes) {
      if (g.requires.isEmpty) state.player.revealed.add(g.id);
    }
    // FOOD-1: every stock starts full.
    for (final r in regions) {
      r.stock = capacity(content.balance, effectiveDials(state, r, content.balance));
    }
    return Simulation._(content, state);
  }

  /// Loads a save of the current schema (older ones go through the app's
  /// migrator first). Throws [FormatException] or a type error when [json]
  /// is not a readable save of this schema.
  static LoadResult load(ContentCatalog content, Map<String, Object?> json) {
    if (json['format'] != saveFormat) throw const FormatException('not an Evolution Inc save');
    final schema = json['schemaVersion'];
    if (schema != saveSchemaVersion) {
      throw FormatException('save schema $schema, this engine reads $saveSchemaVersion (migrate first)');
    }
    Incompatible incompatible(IncompatibleReason reason, String detail) =>
        Incompatible(reason, detail, _savedScore(content, json));
    final saved = json['contentVersion']! as String;
    if (_major(saved) != _major(content.contentVersion)) {
      return incompatible(IncompatibleReason.majorVersion, 'content $saved, installed ${content.contentVersion}');
    }
    if (json['ticksPerEpoch'] != content.balance.ticksPerEpoch) {
      return incompatible(IncompatibleReason.timeConstants, 'ticks per epoch ${json['ticksPerEpoch']}');
    }
    try {
      final effective = content.effective(decodeDifficulty(json));
      final state = decodeRun(json, effective);
      return Resumed(Simulation._(effective, state), exact: json['contentHash'] == content.contentHash);
    } on SaveIncompatible catch (e) {
      return incompatible(IncompatibleReason.missingContent, e.reason);
    }
  }

  /// [load] for a save known to fit (tests, tools): throws [SaveIncompatible]
  /// when the run can't continue.
  static Simulation fromSave(ContentCatalog content, Map<String, Object?> json) => switch (load(content, json)) {
        Resumed(:final simulation) => simulation,
        Incompatible(:final detail) => throw SaveIncompatible(detail),
      };

  /// Rebuilds the run as it stood between tick [untilTick] − 1 and tick
  /// [untilTick]: runs every tick before it and applies every logged command
  /// with tick ≤ [untilTick], each just before the tick it was logged with,
  /// so commands logged at [untilTick] itself (bought while paused) are
  /// included. A save made at that moment equals the replay (§15).
  static Simulation replay(ContentCatalog content, NewRunParams params, List<LoggedCommand> log, {required int untilTick}) {
    final sim = Simulation.newRun(content, params);
    var next = 0;
    while (true) {
      while (next < log.length && log[next].tick <= sim._state.tick && log[next].tick <= untilTick) {
        sim.submit(log[next++].command);
      }
      if (sim._state.tick >= untilTick || sim._state.status != RunStatus.running) break;
      sim.step();
    }
    return sim;
  }

  static String _major(String version) => version.split('.').first;

  static SavedRunScore _savedScore(ContentCatalog content, Map<String, Object?> json) {
    final b = content.balance;
    final run = (json['run'] as Map?)?.cast<String, Object?>() ?? const {};
    final card = (json['score'] as Map?)?.cast<String, Object?>() ?? const {};
    final stage = Stage.values.where((v) => v.id == run['stage']).firstOrNull ?? Stage.cells;
    final epochs = (card['epochsSurvived'] as int?) ?? 0;
    final peak = ((card['peakPopulation'] as num?) ?? 0).toDouble();
    final civ = (card['civilizationReached'] as bool?) ?? false;
    final tier = civ
        ? Tier.civilization
        : stage >= Stage.society
            ? Tier.society
            : Tier.survivor;
    return SavedRunScore(
      score: (b.wEpoch * epochs + b.wStage[stage]! + b.wPeak * sqrt(peak)).floor(),
      tier: tier,
      maxStage: stage,
      epochsSurvived: epochs,
      peakPopulation: peak,
      origin: (json['origin'] as String?) ?? '',
      difficulty: Difficulty.tryFromId(json['difficulty'] as String?) ?? Difficulty.gentle,
      seed: (json['seed'] as int?) ?? 0,
      contentVersion: (json['contentVersion'] as String?) ?? '',
    );
  }

  /// The content as this run's level plays it.
  final ContentCatalog content;
  final RunState _state;
  final SnapshotBuilder _builder;
  final Pipeline _pipeline = Pipeline.standard();
  late Snapshot _snapshot;

  Snapshot get snapshot => _snapshot;

  /// Applies [command] at once, between ticks, in any run status, logs it
  /// with the tick about to run, and returns the new snapshot (spec CMD).
  /// Never throws for invalid commands: they come back as CommandRejected.
  StepResult submit(Command command) {
    _state.commandLog.add(LoggedCommand(_state.tick, command));
    final events = CommandSystem.apply(command, PlayerSide(_state, content), content);
    appendLog(_state, _state.tick, events, content.balance.ticksPerEpoch);
    _snapshot = _builder.build(_state);
    return StepResult(_snapshot, events);
  }

  /// Advances one tick while running; changes nothing before placement or
  /// after the end (spec §7.1).
  StepResult step() {
    if (_state.status != RunStatus.running) return StepResult(_snapshot, const []);
    final ctx = TickContext(_state, content);
    _pipeline.runTick(ctx);
    _state.tick++;
    _snapshot = _builder.build(_state);
    return StepResult(_snapshot, ctx.events);
  }

  Map<String, Object?> toSave() => encodeRun(_state, content, engineVersion: engineVersion);

  /// The world part of the state (tests: no command edits the world).
  Map<String, Object?> worldJson() => _state.worldJson();
}

/// The run state behind [sim], for engine tests only: `sim.dart` does not
/// export it, so the UI can never read or write run state (A2).
RunState debugStateOf(Simulation sim) => sim._state;
