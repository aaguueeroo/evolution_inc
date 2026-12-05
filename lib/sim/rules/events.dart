// EVT-1, EVT-2 and ENV-3 as pure functions over run state.

import '../content/content_catalog.dart';
import '../content/defs.dart';
import '../ids.dart';
import '../math.dart';
import '../rng.dart';
import '../run_types.dart';
import '../sim_events.dart';
import '../state/run_state.dart';
import 'environment.dart';

/// ENV-3 (run start), stream `climate`: every schedule entry becomes a
/// scheduled instance, its start jittered and clamped to 1..EPOCHS_PER_ERA − 1.
void scheduleEvents(RunState s, ContentCatalog c) {
  final rng = s.rng.climate;
  final b = c.balance;
  int start(int epoch, int jitter) => clampInt(epoch + rng.uniformRange(-jitter, jitter), 1, b.epochsPerEra - 1);

  void add(EventId event, EventTargetRef target, int startEpoch) => s.events.add(EventInstance(
        id: s.nextEventInstance++,
        def: c.eventById[event]!,
        target: target,
        startEpoch: startEpoch,
        phase: EventPhase.scheduled,
      ));

  for (final e in c.climateSchedule) {
    add(e.event, const EventTargetRef.world(), start(e.epoch, e.jitterEpochs));
  }
  for (final e in c.routeSchedule) {
    add(e.event, EventTargetRef.route(e.route), start(e.epoch, e.jitterEpochs));
  }
}

/// EVT-2: the era band of epoch [e] (0 early, 1 mid, 2 late).
int band(int e, Balance b) {
  final x = e / b.epochsPerEra;
  if (x < b.bandEdges[0]) return 0;
  if (x < b.bandEdges[1]) return 1;
  return 2;
}

/// EVT-2: a deck event's weight at epoch [e].
double deckWeight(EventDef ev, Stage stage, int e, Balance b) {
  final w = ev.deck!.weight;
  return w.base * w.byStage[stage.index] * w.byBand[band(e, b)];
}

/// EVT-1: whether [r] passes [f] now (effective dials, occupancy).
bool passes(RegionFilter f, RegionState r, RunState s, Balance b) {
  final d = effectiveDials(s, r, b);
  if (!f.dials.matches(temperature: d.temperature, terrain: d.terrain, food: d.food)) return false;
  if (f.occupied != null && s.species.any((sp) => sp.populationIn(r.id) != null) != f.occupied) return false;
  if (f.occupiedByPlayer != null && (s.playerSpecies.populationIn(r.id) != null) != f.occupiedByPlayer) return false;
  return true;
}

bool _filtered(RegionFilter f) =>
    f.occupied != null ||
    f.occupiedByPlayer != null ||
    f.dials.temperature != null ||
    f.dials.terrain != null ||
    f.dials.food != null;

List<RegionState> _passing(EventDef ev, RunState s, Balance b) => [
      for (final r in s.regions)
        if (passes(ev.target.filter, r, s, b)) r,
    ];

/// EVT-6: routes with no pending or active route event.
List<RouteState> freeRoutes(RunState s) => [
      for (final r in s.routes)
        if (!s.events.any((e) => e.target.route == r.id && e.def.effects.any((x) => x is RouteEffect))) r,
    ];

/// EVT-2 condition 5.
bool hasTarget(EventDef ev, RunState s, Balance b) => switch (ev.target.kind) {
      TargetKind.world => true,
      TargetKind.route => freeRoutes(s).isNotEmpty,
      TargetKind.region || TargetKind.allRegions => _passing(ev, s, b).isNotEmpty,
    };

/// EVT-1: picks a drawn deck event's target from the `events` stream.
EventTargetRef chooseTarget(EventDef ev, RunState s, Balance b, Xoshiro128ss rng) {
  switch (ev.target.kind) {
    case TargetKind.world:
      return const EventTargetRef.world();
    case TargetKind.route:
      final routes = freeRoutes(s);
      return EventTargetRef.route(routes[rng.uniformInt(routes.length)].id);
    case TargetKind.region:
      final regions = _passing(ev, s, b);
      return EventTargetRef.region(regions[rng.uniformInt(regions.length)].id);
    case TargetKind.allRegions:
      if (!_filtered(ev.target.filter)) return const EventTargetRef.allRegions();
      return EventTargetRef.allRegions([for (final r in _passing(ev, s, b)) r.id]);
  }
}

/// EVT-2 conditions 1–6 for deck event [ev] at boundary [e].
bool deckEligible(EventDef ev, int e, RunState s, Balance b) {
  final deck = ev.deck!;
  final record = s.deck[ev.id]!;
  return deck.minEpoch <= e &&
      record.drawn < deck.maxCount &&
      e >= record.availableFrom &&
      !s.events.any((i) => i.def.id == ev.id) &&
      hasTarget(ev, s, b) &&
      (!ev.warn || e + 1 <= b.epochsPerEra - 1);
}
