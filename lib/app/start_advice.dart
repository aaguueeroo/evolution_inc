// How life would fit in the lands where it may begin, and the best of them for
// a first era (08 §6.3). Worked out from the snapshot, never listed.

import '../sim/sim.dart';

/// Whether the climate of a start land suits the life that would begin there.
enum StartFit { good, hot, cold }

extension StartFitOf on StartRegionView {
  StartFit get startFit => switch (this) {
        StartRegionView(stressCold: > 0) => StartFit.cold,
        StartRegionView(stressHeat: > 0) => StartFit.hot,
        _ => StartFit.good,
      };
}

/// What sets the best start land apart from the next one.
enum StartReason { climate, food }

/// The best start land, and why, when one line can say it.
typedef StartAdvice = ({RegionId region, StartReason? reason});

/// A start land with its Food dial.
typedef StartLand = ({StartRegionView start, int food});

/// The best start land of the era about to begin; null when there is no choice
/// to help with.
StartAdvice? bestStart(Snapshot snapshot) {
  final food = {for (final r in snapshot.regions) r.id: r.dials.food};
  return bestOf([for (final start in snapshot.startRegions) (start: start, food: food[start.region]!)]);
}

/// [lands] come in the world's order. The best has the fewest steps of heat or
/// cold; among equals, the most food within reach; then it is the first.
StartAdvice? bestOf(List<StartLand> lands) {
  if (lands.length < 2) return null;
  final best = _bestIn(lands), next = _bestIn(lands.where((l) => l != best));
  return (region: best.start.region, reason: _reason(best, next, lands));
}

StartLand _bestIn(Iterable<StartLand> lands) => lands.reduce((a, b) => _better(b, a) ? b : a);

bool _better(StartLand a, StartLand b) => _stress(a) != _stress(b) ? _stress(a) < _stress(b) : _reached(a) > _reached(b);

/// None for a land that is hot or cold itself, nor for more food than the next
/// best when a harsher land has more still.
StartReason? _reason(StartLand best, StartLand next, List<StartLand> lands) {
  if (_stress(best) > 0) return null;
  if (_stress(next) > 0) return StartReason.climate;
  final most = _reached(best) > _reached(next) && lands.every((l) => _reached(l) <= _reached(best));
  return most ? StartReason.food : null;
}

int _stress(StartLand land) => land.start.stressHeat + land.start.stressCold;

double _reached(StartLand land) => land.food * land.start.reach;
