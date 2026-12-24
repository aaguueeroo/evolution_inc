import '../content/defs.dart';
import '../rules/scoring.dart' as scoring;
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';

/// Ends the run with [outcome] (END-3) and returns the events it emits.
List<SimEvent> endRun(RunState s, Balance b, RunOutcome outcome) {
  final alive = s.playerSpecies.populations.isNotEmpty;
  s
    ..status = RunStatus.ended
    ..outcome = outcome
    ..tier = scoring.tier(s, alive: alive)
    ..finalScore = scoring.score(s, b);
  // Pickups still on the map vanish unpaid (PICK-4).
  s.player.pickups.clear();
  return [RunEnded(outcome, s.tier!, s.finalScore!)];
}
