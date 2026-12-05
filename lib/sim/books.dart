// The food books (spec FOOD, architecture §15 «Conservation»):
// `S_end = S_start − spoiled − removed + regrowth − gathered` for every region,
// every tick. The pipeline checks them with an assert, so tests fail the
// moment food is created or handed out twice; release builds skip the check.

import 'limits.dart';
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
