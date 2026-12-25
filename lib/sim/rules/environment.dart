// ENV-1: effective dials and route state, derived from base dials and the
// active event instances (never stored).

import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../run_types.dart';
import '../state/run_state.dart';

final class EffectiveDials {
  const EffectiveDials(this.temperature, this.terrain, this.food);

  final int temperature;
  final int terrain;
  final int food;

  int of(Dial d) => switch (d) {
        Dial.temperature => temperature,
        Dial.terrain => terrain,
        Dial.food => food,
      };
}

/// Active instances whose overlays apply now (phase active).
Iterable<EventInstance> activeEvents(RunState s) => s.events.where((e) => e.phase == EventPhase.active);

/// What will be in force when [coming], a warned event, starts, as far as the
/// player knows: it, what goes on past its start, and what starts by then.
List<EventInstance> eventsDuring(RunState s, EventInstance coming) => [
      for (final e in s.events)
        if (e == coming ||
            (e.phase != EventPhase.scheduled && e.startEpoch <= coming.startEpoch && (e.endEpoch > coming.startEpoch || _shiftsForGood(e))))
          e,
    ];

/// A warned event that will change a dial for good, once.
bool _shiftsForGood(EventInstance e) =>
    e.phase == EventPhase.warned && e.def.effects.any((x) => x is DialDeltaEffect && x.permanent);

/// Whether [def] moves a region's dials.
bool movesDials(EventDef def) => def.effects.any((x) => x is GlobalClimateEffect || x is DialDeltaEffect);

/// `G`: the clamped sum of active global climate effects (ENV-1), or of those
/// of [events].
int globalClimate(RunState s, {Iterable<EventInstance>? events}) {
  var g = 0;
  for (final e in events ?? activeEvents(s)) {
    for (final x in e.def.effects) {
      if (x is GlobalClimateEffect) g += x.delta;
    }
  }
  return clampInt(g, -2, 2);
}

/// Sum of active temporary dial deltas on [region] for [dial]; with [events],
/// of theirs, and of the lasting ones still to come.
int overlayDelta(RunState s, RegionId region, Dial dial, {Iterable<EventInstance>? events}) {
  var d = 0;
  for (final e in events ?? activeEvents(s)) {
    if (!e.target.hits(region)) continue;
    for (final x in e.def.effects) {
      if (x is DialDeltaEffect && (!x.permanent || _shiftsForGood(e)) && x.dial == dial) d += x.delta;
    }
  }
  return d;
}

/// [r]'s dials now, or with [events] in force instead of the active ones
/// ([eventsDuring]).
EffectiveDials effectiveDials(RunState s, RegionState r, Balance b, {int? g, Iterable<EventInstance>? events}) {
  final gg = g ?? globalClimate(s, events: events);
  int overlay(Dial d) => overlayDelta(s, r.id, d, events: events);
  return EffectiveDials(
    clampInt(r.temperature + overlay(Dial.temperature) + gg, -b.tEffLimit, b.tEffLimit),
    clampInt(r.terrain + overlay(Dial.terrain), 0, 3),
    clampInt(r.food + overlay(Dial.food), 1, 5),
  );
}

/// `open_eff`: a route's base state unless an active temporary route effect
/// targets it (ENV-1; V-13 prevents overlaps).
bool routeOpen(RunState s, RouteState r) {
  for (final e in activeEvents(s)) {
    if (e.target.route != r.id) continue;
    for (final x in e.def.effects) {
      if (x is RouteEffect && !x.permanent) return x.open;
    }
  }
  return r.open;
}

/// FOOD-1.
double capacity(Balance b, EffectiveDials d) => b.kCap * d.food;

/// FOOD-3: [stock] after one tick of regrowth.
double regrow(double stock, EffectiveDials d, Balance b) {
  final cap = capacity(b, d);
  final x = stock / cap;
  final grow = b.kRegrow * d.food * (b.regrowFloor + (1 - b.regrowFloor) * 4 * x * (1 - x));
  final next = stock + grow;
  return next < cap ? next : cap;
}
