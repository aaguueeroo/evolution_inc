// Applies player commands between ticks (spec CMD, architecture §6.2).

import 'commands.dart';
import 'content/content_catalog.dart';
import 'content/defs.dart';
import 'ids.dart';
import 'run_types.dart';
import 'sim_events.dart';
import 'state/run_state.dart';
import 'systems/run_end.dart' as run_end;

/// Everything a command may touch: the player's own species and state, and
/// the run status. No dial, stock, route, event or rival is reachable from
/// here (A4); a test also compares the world before and after each command.
final class PlayerSide {
  PlayerSide(this._s, this._b);

  final RunState _s;
  final Balance _b;

  RunStatus get status => _s.status;
  Stage get stage => _s.stage;
  int get tick => _s.tick;
  OriginDef get origin => _s.origin;
  SpeciesState get species => _s.playerSpecies;
  PlayerState get player => _s.player;

  /// RUN-2: the first population, and the run starts.
  List<SimEvent> placeLife(RegionDef region) {
    final p = species.addPopulation(region, _b.pStart)
      ..reportedSize = _b.pStart
      ..last = TickResult.placed(_b.pStart);
    _s.status = RunStatus.running;
    return [LifePlaced(region.id, p.size)];
  }

  List<SimEvent> endRun() => run_end.endRun(_s, _b, RunOutcome.endedByPlayer);
}

/// One handler per command kind. Returns the command's events, including a
/// [CommandRejected] when it changes nothing (spec CMD).
abstract final class CommandSystem {
  static List<SimEvent> apply(Command command, PlayerSide side, ContentCatalog c) => switch (command) {
        PlaceLife(:final region) => _placeLife(command, side, c, region),
        EndRun() => side.status == RunStatus.ended ? _reject(command, RejectionReason.alreadyEnded) : side.endRun(),
        BuyGene() => side.status != RunStatus.running
            ? _reject(command, RejectionReason.notRunning)
            : _reject(command, RejectionReason.notRevealed),
        DropGene() => side.status != RunStatus.running
            ? _reject(command, RejectionReason.notRunning)
            : _reject(command, RejectionReason.nothingToDrop),
        AnswerOffer() => side.status != RunStatus.running
            ? _reject(command, RejectionReason.notRunning)
            : _reject(command, RejectionReason.noOffer),
      };

  static List<SimEvent> _placeLife(Command command, PlayerSide side, ContentCatalog c, RegionId region) {
    if (side.status != RunStatus.awaitingPlacement) return _reject(command, RejectionReason.notAwaitingPlacement);
    final def = c.regionById[region];
    if (def == null || !def.matches(side.origin.startRule)) {
      return _reject(command, RejectionReason.invalidStartRegion, region.value);
    }
    return side.placeLife(def);
  }

  static List<SimEvent> _reject(Command command, RejectionReason reason, [String? ref]) =>
      [CommandRejected(command, reason, ref)];
}
