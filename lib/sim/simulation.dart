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
const String engineVersion = '1.0.0';

final class NewRunParams {
  const NewRunParams({required this.origin, required this.seed});

  final OriginId origin;

  /// 32-bit unsigned (D1).
  final int seed;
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

  /// RUN-1: a new run waiting for the player to place life.
  factory Simulation.newRun(ContentCatalog content, NewRunParams params) {
    final origin = content.originById[params.origin] ?? (throw ArgumentError.value(params.origin.value, 'origin'));
    final seed = params.seed & 0xffffffff;
    final regions = [for (final r in content.regions) RegionState(r)];
    final state = RunState(
      seed: seed,
      origin: origin,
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
    appendLog(_state, _state.tick, events);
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
