// Turns elapsed time into simulation steps (architecture §13.3).

/// Steps per frame are capped so a slow frame never starts a catch-up spiral;
/// the rest of the time is dropped.
const int maxStepsPerFrame = 4;

/// The speeds the player can choose, slowest first.
const List<int> gameSpeeds = [1, 2, 4];

final int topSpeed = gameSpeeds.last;

final class TickScheduler {
  TickScheduler({required this.tickSeconds});

  /// Wall time per tick at 1× (`TICK_SECONDS`).
  final double tickSeconds;

  Duration? _last;
  double _accumulated = 0;

  /// Forgets the time accumulated so far (after a pause).
  void reset() {
    _last = null;
    _accumulated = 0;
  }

  /// How many steps to run for a frame at [elapsed], at [speed] (one of [gameSpeeds]).
  int stepsFor(Duration elapsed, int speed) {
    final last = _last;
    _last = elapsed;
    if (last == null || speed <= 0) return 0;
    _accumulated += (elapsed - last).inMicroseconds / 1e6;
    final interval = tickSeconds / speed;
    var steps = (_accumulated / interval).floor();
    _accumulated -= steps * interval;
    if (steps > maxStepsPerFrame) {
      steps = maxStepsPerFrame;
      _accumulated = 0;
    }
    return steps;
  }
}
