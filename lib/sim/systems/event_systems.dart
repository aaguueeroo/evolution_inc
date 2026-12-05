// B1 event ends, B2 event starts, B5 deck draw and B6 warnings (spec EVT).

import '../content/defs.dart';
import '../ids.dart';
import '../rules/environment.dart';
import '../rules/events.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import '../tick_context.dart';
import 'system.dart';

/// B1 (EVT-5): instances whose end is this boundary end.
final class EventEndSystem implements TickSystem {
  @override
  String get step => 'B1';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary) return;
    for (final inst in ctx.state.events.toList()) {
      if (inst.phase == EventPhase.active && inst.endEpoch <= ctx.epoch) endInstance(ctx, inst);
    }
  }
}

/// B2 (EVT-4): scheduled and warned instances whose start is this boundary
/// start.
final class EventStartSystem implements TickSystem {
  @override
  String get step => 'B2';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary) return;
    for (final inst in ctx.state.events.toList()) {
      if (inst.phase != EventPhase.active && inst.startEpoch <= ctx.epoch) startInstance(ctx, inst);
    }
  }
}

/// B5 (EVT-2): from DECK_START_EPOCH, a chance of one deck event, from the
/// `events` stream.
final class DeckSystem implements TickSystem {
  @override
  String get step => 'B5';

  @override
  void run(TickContext ctx) {
    final s = ctx.state;
    final b = ctx.b;
    final e = ctx.epoch;
    if (!ctx.boundary || e < b.deckStartEpoch) return;
    final rng = s.rng.events;
    if (!rng.chance(b.deckChance)) return;
    final candidates = <EventDef>[];
    final weights = <double>[];
    for (final ev in ctx.content.events) {
      if (ev.deck == null || !deckEligible(ev, e, s, b)) continue;
      final w = deckWeight(ev, s.stage, e, b);
      if (w <= 0) continue;
      candidates.add(ev);
      weights.add(w);
    }
    if (candidates.isEmpty) return;
    final ev = candidates[rng.weightedPick(weights)];
    final target = chooseTarget(ev, s, b, rng);
    final start = ev.warn ? e + 1 : e;
    s.deck[ev.id]!
      ..drawn += 1
      ..availableFrom = start + ev.durationEpochs + ev.deck!.cooldownEpochs;
    final inst = EventInstance(
      id: s.nextEventInstance++,
      def: ev,
      target: target,
      startEpoch: start,
      phase: EventPhase.scheduled,
    );
    s.events.add(inst);
    if (!ev.warn) startInstance(ctx, inst);
  }
}

/// B6 (EVT-3): instances starting next epoch are warned.
final class WarningSystem implements TickSystem {
  @override
  String get step => 'B6';

  @override
  void run(TickContext ctx) {
    if (!ctx.boundary) return;
    for (final inst in ctx.state.events) {
      if (inst.phase != EventPhase.scheduled || !inst.def.warn || inst.startEpoch != ctx.epoch + 1) continue;
      inst.phase = EventPhase.warned;
      ctx.emit(EventWarned(inst.id, inst.def.id, inst.target, inst.startEpoch));
    }
  }
}

/// EVT-4: applies one-shot effects, starts the overlays, and reports every
/// visible change. An instant event ends at once (EVT-5).
void startInstance(TickContext ctx, EventInstance inst) {
  final s = ctx.state;
  final before = _WorldLook(s, ctx.b);
  final ref = inst.def.id.value;
  inst.phase = EventPhase.active;
  ctx.emit(EventStarted(inst.id, inst.def.id, inst.target));
  final targets = [
    for (final r in s.regions)
      if (inst.target.hits(r.id)) r,
  ];
  for (final x in inst.def.effects) {
    switch (x) {
      case DialDeltaEffect(permanent: true, :final dial, :final delta):
        for (final r in targets) {
          _shiftBase(r, dial, delta);
        }
      case StockFractionEffect(:final fraction):
        // FOOD-4: removed by the event, in the food books.
        for (final r in targets) {
          final removed = r.stock * (1 - fraction);
          r.stock -= removed;
          ctx.regionTick(r.id).removed += removed;
        }
      case PopulationLossEffect(perTick: false, :final fraction):
        for (final r in targets) {
          for (final sp in s.species) {
            final p = sp.populationIn(r.id);
            if (p != null && p.size > 0) ctx.change(p, CauseKind.event, -p.size * fraction, ref);
          }
        }
      case RouteEffect(permanent: true, :final open):
        s.route(inst.target.route!).open = open;
      case DialDeltaEffect() || GlobalClimateEffect() || PopulationLossEffect() || RouteEffect():
        break; // overlays and per-tick losses act while the instance is active
    }
  }
  before.reportChanges(ctx, ref);
  if (inst.def.durationEpochs == 0) endInstance(ctx, inst);
}

/// EVT-5: the overlays end (reported), then the instance is dropped.
void endInstance(TickContext ctx, EventInstance inst) {
  final before = _WorldLook(ctx.state, ctx.b);
  ctx.state.events.remove(inst);
  before.reportChanges(ctx, inst.def.id.value);
  ctx.emit(EventEnded(inst.id, inst.def.id, inst.target));
}

/// A permanent change of a region's dial, within the dial's range.
void _shiftBase(RegionState r, Dial dial, int delta) {
  switch (dial) {
    case Dial.temperature:
      r.temperature = (r.temperature + delta).clamp(-2, 2);
    case Dial.terrain:
      r.terrain = (r.terrain + delta).clamp(0, 3);
    case Dial.food:
      r.food = (r.food + delta).clamp(1, 5);
  }
}

/// What the player sees of the world: global climate, each region's
/// effective dials and each route's state. Taken before a change, it
/// reports what the change did (EVT-4, EVT-5).
final class _WorldLook {
  _WorldLook(this._s, this._b)
      : _g = globalClimate(_s),
        _dials = [for (final r in _s.regions) effectiveDials(_s, r, _b)],
        _open = [for (final r in _s.routes) routeOpen(_s, r)];

  final RunState _s;
  final Balance _b;
  final int _g;
  final List<EffectiveDials> _dials;
  final List<bool> _open;

  void reportChanges(TickContext ctx, String ref) {
    final g = globalClimate(_s);
    if (g != _g) {
      // A world event moves every region's temperature: one line, not seven.
      ctx.emit(ConditionsChanged(null, Dial.temperature, _g, g, Cause(CauseKind.event, (g - _g).toDouble(), ref)));
    } else {
      for (var i = 0; i < _s.regions.length; i++) {
        final now = effectiveDials(_s, _s.regions[i], _b);
        for (final dial in Dial.values) {
          final from = _dials[i].of(dial);
          final to = now.of(dial);
          if (from != to) {
            ctx.emit(ConditionsChanged(_s.regions[i].id, dial, from, to, Cause(CauseKind.event, (to - from).toDouble(), ref)));
          }
        }
      }
    }
    for (var i = 0; i < _s.routes.length; i++) {
      final open = routeOpen(_s, _s.routes[i]);
      if (open != _open[i]) {
        ctx.emit(RouteChanged(_s.routes[i].id, open: open, cause: Cause(CauseKind.event, open ? 1 : -1, ref)));
      }
    }
  }
}
