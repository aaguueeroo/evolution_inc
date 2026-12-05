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

/// `G`: the clamped sum of active global climate effects (ENV-1).
int globalClimate(RunState s) {
  var g = 0;
  for (final e in activeEvents(s)) {
    for (final x in e.def.effects) {
      if (x is GlobalClimateEffect) g += x.delta;
    }
  }
  return clampInt(g, -2, 2);
}

/// Sum of active temporary dial deltas on [region] for [dial].
int overlayDelta(RunState s, RegionId region, Dial dial) {
  var d = 0;
  for (final e in activeEvents(s)) {
    final hits = e.target.allRegions || e.target.region == region;
    if (!hits) continue;
    for (final x in e.def.effects) {
      if (x is DialDeltaEffect && !x.permanent && x.dial == dial) d += x.delta;
    }
  }
  return d;
}

EffectiveDials effectiveDials(RunState s, RegionState r, Balance b, {int? g}) {
  final gg = g ?? globalClimate(s);
  return EffectiveDials(
    clampInt(r.temperature + overlayDelta(s, r.id, Dial.temperature) + gg, -b.tEffLimit, b.tEffLimit),
    clampInt(r.terrain + overlayDelta(s, r.id, Dial.terrain), 0, 3),
    clampInt(r.food + overlayDelta(s, r.id, Dial.food), 1, 5),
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
