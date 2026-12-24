// Injected sources of time and randomness (architecture §13.2): production
// implementations here, fakes in tests, so the controller is testable
// without real time or randomness.

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';

abstract interface class SeedSource {
  /// A 32-bit unsigned seed for a new run.
  int nextSeed();
}

final class SecureSeedSource implements SeedSource {
  final _random = math.Random.secure();

  @override
  int nextSeed() => _random.nextInt(1 << 32);
}

abstract interface class Clock {
  DateTime now();
}

final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// Whether [now] is less than [span] after [since]. A clock set back never
/// blocks anything.
bool within(DateTime? since, Duration span, DateTime now) {
  if (since == null) return false;
  final passed = now.difference(since);
  return !passed.isNegative && passed < span;
}

/// Calls back with the time elapsed since [start] (architecture §13.3).
abstract interface class TickSource {
  void start(void Function(Duration elapsed) onTick);
  void stop();
}

/// A Flutter [Ticker]: one callback per frame while started.
final class FrameTickSource implements TickSource {
  Ticker? _ticker;

  @override
  void start(void Function(Duration elapsed) onTick) {
    stop();
    _ticker = Ticker(onTick)..start();
  }

  @override
  void stop() {
    _ticker?.dispose();
    _ticker = null;
  }
}
