// ENV-2 local climate shifts (B3), FOOD-2 spoilage (T2) and FOOD-3 regrowth
// (T3).

import '../ids.dart';
import '../rules/environment.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'system.dart';

/// B3 (ENV-2): every SHIFT_EVERY_EPOCHS epochs one region's Temperature or
/// Food moves one step, drawn from the `climate` stream.
final class ClimateShiftSystem implements TickSystem {
  @override
  String get step => 'B3';

  @override
  void run(TickContext ctx) {
    final b = ctx.b;
    final e = ctx.epoch;
    if (!ctx.boundary || e < 1 || e % b.shiftEveryEpochs != 0) return;
    final rng = ctx.state.rng.climate;
    final r = ctx.state.regions[rng.uniformInt(ctx.state.regions.length)];
    final temperature = rng.chance(b.shiftTempChance);
    final dial = temperature ? Dial.temperature : Dial.food;
    final from = temperature ? r.temperature : r.food;
    final normal = temperature ? r.def.temperature : r.def.food;
    final int delta;
    if (from == normal) {
      delta = rng.chance(0.5) ? 1 : -1;
    } else {
      final toward = from > normal ? -1 : 1;
      delta = rng.chance(b.shiftReturnChance) ? toward : -toward;
    }
    final to = from + delta;
    final (lo, hi) = temperature ? (-2, 2) : (1, 5);
    if (to < lo || to > hi || (to - normal).abs() > b.shiftMaxDrift) return;
    if (temperature) {
      r.temperature = to;
    } else {
      r.food = to;
    }
    ctx.emit(ConditionsChanged(r.id, dial, from, to, Cause(CauseKind.climateShift, delta.toDouble())));
  }
}

/// T2: effective environment; spoilage (ENV-1, FOOD-1, FOOD-2).
final class SpoilageSystem implements TickSystem {
  @override
  String get step => 'T2';

  @override
  void run(TickContext ctx) {
    for (final r in ctx.state.regions) {
      final books = ctx.regionTick(r.id);
      final cap = capacity(ctx.b, ctx.dials(r));
      if (r.stock > cap) {
        books.spoiled += r.stock - cap;
        r.stock = cap;
      }
    }
  }
}

/// T3: regrowth (FOOD-3).
final class RegrowthSystem implements TickSystem {
  @override
  String get step => 'T3';

  @override
  void run(TickContext ctx) {
    for (final r in ctx.state.regions) {
      final before = r.stock;
      r.stock = regrow(r, ctx);
      ctx.regionTick(r.id).regrowth += r.stock - before;
    }
  }
}

/// FOOD-3: the stock after one tick of regrowth.
double regrow(RegionState r, TickContext ctx) {
  final b = ctx.b;
  final d = ctx.dials(r);
  final cap = capacity(b, d);
  final x = r.stock / cap;
  final grow = b.kRegrow * d.food * (b.regrowFloor + (1 - b.regrowFloor) * 4 * x * (1 - x));
  final next = r.stock + grow;
  return next < cap ? next : cap;
}
