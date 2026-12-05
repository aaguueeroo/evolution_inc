// The food books (spec FOOD, architecture §15 «Conservation»):
// `S_end = S_start − spoiled − removed + regrowth − gathered` for every region,
// every tick. The pipeline checks them with an assert, so tests fail the
// moment food is created or handed out twice; release builds skip the check.

import 'limits.dart';
import 'math.dart';
import 'sim_events.dart';
import 'state/run_state.dart';
import 'tick_context.dart';

void openFoodBooks(TickContext ctx) {
  for (final r in ctx.state.regions) {
    ctx.regionTick(r.id).stockStart = r.stock;
  }
}

bool foodBooksBalance(TickContext ctx) {
  for (final r in ctx.state.regions) {
    final t = ctx.regionTicks[r.id]!;
    final expected = t.stockStart - t.spoiled - t.removed + t.regrowth - t.gathered;
    final scale = t.stockStart.abs() + t.regrowth + 1;
    if ((r.stock - expected).abs() > booksTolerance * scale) {
      throw StateError('food books of ${r.id.value} at tick ${ctx.tick}: ${r.stock} vs $expected');
    }
  }
  return true;
}

/// Population books (architecture §15 «Conservation»): every size change of a
/// tick is a recorded cause, so `size = size at tick start + Σ causes`.
void openPopulationBooks(TickContext ctx) {
  for (final sp in ctx.state.species) {
    for (final p in sp.populations) {
      ctx.popStart[p] = p.size;
    }
  }
}

bool populationBooksBalance(TickContext ctx) {
  void check(Population p) {
    final causes = ctx.tickCauses[p] ?? const <Cause>[];
    final expected = (ctx.popStart[p] ?? 0) + sumAscending(causes.map((c) => c.amount));
    final scale = (ctx.popStart[p] ?? 0).abs() + p.size.abs() + 1;
    if ((p.size - expected).abs() > booksTolerance * scale) {
      throw StateError('population books of ${p.region.id.value} at tick ${ctx.tick}: ${p.size} vs $expected');
    }
  }

  for (final sp in ctx.state.species) {
    sp.populations.forEach(check);
  }
  ctx.removed.forEach(check);
  return true;
}
