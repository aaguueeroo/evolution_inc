// The steps sim-core owns: B9 (epoch bookkeeping), T13 (records and end
// conditions) and T14 (reports and log).

import '../ids.dart';
import '../limits.dart';
import '../math.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'run_end.dart';
import 'system.dart';

/// B9: expire timed modifiers; count the epoch (GENE-9, END-1).
final class EpochBookkeepingSystem implements TickSystem {
  @override
  String get step => 'B9';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary) return;
    final e = ctx.epoch;
    for (final sp in ctx.state.species) {
      sp.modifiers.removeWhere((m) => e >= m.untilEpoch);
    }
    // END-1: +1 at each boundary e ≥ 1 reached with the player alive.
    if (e >= 1 && ctx.state.playerSpecies.populations.isNotEmpty) ctx.state.score.epochsSurvived++;
    ctx.emit(EpochStarted(e));
  }
}

/// T13: records and end conditions (END-1, END-3).
final class EndSystem implements TickSystem {
  @override
  String get step => 'T13';

  @override
  void run(TickContext ctx) {
    final s = ctx.state;
    final total = s.playerSpecies.total;
    if (total > s.score.peakPopulation) s.score.peakPopulation = total;
    if (s.playerSpecies.populations.isEmpty) {
      ctx.emit(const SpeciesExtinct(SpeciesId.player));
      ctx.events.addAll(endRun(s, ctx.b, RunOutcome.extinct));
    } else if (s.tick + 1 >= ctx.b.eraTicks) {
      // The last epoch completed (END-1).
      s.score.epochsSurvived++;
      ctx.events.addAll(endRun(s, ctx.b, RunOutcome.eraEnd));
    }
  }
}

/// T14: population reports (CAUSE-2) and the bounded log.
final class ReportSystem implements TickSystem {
  @override
  String get step => 'T14';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    for (final sp in ctx.state.species) {
      for (final p in sp.populations) {
        p.last = _result(ctx, p);
        final threshold = b.reportThreshold * (p.reportedSize > b.pColony ? p.reportedSize : b.pColony);
        if ((p.size - p.reportedSize).abs() < threshold || p.pending.isEmpty) continue;
        ctx.emit(PopulationChanged(p.region.id, sp.id, p.reportedSize, p.size, _drain(p)));
        p.reportedSize = p.size;
      }
    }
    appendLog(ctx.state, ctx.tick, ctx.events, b.ticksPerEpoch);
  }

  /// What this tick did to [p], kept for the between-ticks snapshot.
  static TickResult _result(TickContext ctx, Population p) {
    final t = ctx.pops[p];
    return TickResult(
      sizeLastTick: ctx.popStart[p] ?? 0,
      fed: t?.fed ?? 1,
      rate: t?.rate ?? 0,
      gathered: t?.gathered ?? 0,
      foragingLoss: t == null ? 0 : (1 - t.unit.reach) * t.gathered,
      privateFood: t?.privateFood ?? 0,
      preyFood: t?.preyFood ?? 0,
      takenByOthers: t?.takenByOthers ?? 0,
      causes: List.unmodifiable(ctx.tickCauses[p] ?? const <Cause>[]),
    );
  }

  static List<Cause> _drain(Population p) {
    final keys = p.pending.keys.toList()..sort();
    final causes = [for (final k in keys) causeFromKey(k, p.pending[k]!)];
    p.pending.clear();
    return causes;
  }
}

/// Keeps the last [logSize] significant events (architecture §8). A
/// region's population reports within one epoch fold into one line, moved to
/// the newest place: from the first `from` to the latest `to`, causes summed
/// by kind and ref, so they still add up to the change (CAUSE-1).
void appendLog(RunState s, int tick, Iterable<SimEvent> events, int ticksPerEpoch) {
  for (final e in events) {
    if (!e.significant) continue;
    if (e is PopulationChanged) {
      final i = _sameEpochReport(s.log, e, tick ~/ ticksPerEpoch, ticksPerEpoch);
      if (i >= 0) {
        final earlier = s.log.removeAt(i).event as PopulationChanged;
        s.log.add(LogEntry(tick, PopulationChanged(e.region, e.species, earlier.from, e.to, mergeCauses(earlier.causes, e.causes))));
        continue;
      }
    }
    s.log.add(LogEntry(tick, e));
  }
  if (s.log.length > logSize) s.log.removeRange(0, s.log.length - logSize);
}

int _sameEpochReport(List<LogEntry> log, PopulationChanged e, int epoch, int ticksPerEpoch) {
  for (var i = log.length - 1; i >= 0; i--) {
    if (log[i].tick ~/ ticksPerEpoch != epoch) return -1;
    final other = log[i].event;
    if (other is PopulationChanged && other.region == e.region && other.species == e.species) return i;
  }
  return -1;
}

/// [a] and [b] summed by kind and ref, in key order; zero sums dropped.
List<Cause> mergeCauses(List<Cause> a, List<Cause> b) {
  final sums = <String, double>{};
  for (final c in [...a, ...b]) {
    final k = causeKey(c.kind, c.ref);
    sums[k] = (sums[k] ?? 0) + c.amount;
  }
  final keys = sums.keys.toList()..sort();
  return [for (final k in keys) if (sums[k] != 0) causeFromKey(k, sums[k]!)];
}

/// Sum of a population report's causes (they add up to the change, CAUSE-1).
double causesTotal(Iterable<Cause> causes) => sumAscending(causes.map((c) => c.amount));
