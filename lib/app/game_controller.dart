// Owns the simulation and the clock (architecture §13.2). The UI holds no
// copy of the game state: it reads the latest snapshot, listens to events,
// and submits commands here.

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../sim/sim.dart';
import 'decline_watch.dart';
import 'services.dart';
import 'settings.dart';
import 'tick_scheduler.dart';

/// Paused, 1×, 2× or 4× (plan §1.4).
@immutable
final class ClockState {
  const ClockState({this.paused = true, this.speed = 1});

  final bool paused;
  final int speed;

  ClockState copyWith({bool? paused, int? speed}) => ClockState(paused: paused ?? this.paused, speed: speed ?? this.speed);

  @override
  bool operator ==(Object other) => other is ClockState && other.paused == paused && other.speed == speed;

  @override
  int get hashCode => Object.hash(paused, speed);
}

/// Sees every step and command of the era in play, in order, before anything
/// is published: a frame can run several steps, and an autosave follows the
/// published events.
abstract interface class StepObserver {
  /// A new run awaits placement.
  void eraBegan(OriginId origin);
  void observe(StepResult r);
}

final class GameController {
  GameController({required this.content, required this.seeds, required this.ticks, required this.settings, this.observer})
      : _scheduler = TickScheduler(tickSeconds: content.balance.tickSeconds);

  final ContentCatalog content;
  final SeedSource seeds;
  final TickSource ticks;
  final TickScheduler _scheduler;
  final StepObserver? observer;

  /// Whether the species is collapsing, as of the epoch in play.
  final DeclineWatch decline = DeclineWatch();

  /// Read before each tick: `collectPickups`.
  final ValueListenable<AppSettings> settings;

  Simulation? _sim;

  /// The latest snapshot: one notification per batch of steps.
  final ValueNotifier<Snapshot?> snapshot = ValueNotifier(null);
  final ValueNotifier<ClockState> clock = ValueNotifier(const ClockState());
  final StreamController<SimEvent> _events = StreamController.broadcast(sync: true);

  /// One-off reactions (cards, banners, haptics, autosave), in order.
  Stream<SimEvent> get events => _events.stream;

  /// Whether the [events] coming out now answer a command the player gave;
  /// false for the world's own, automatic collection included.
  bool get answeringPlayer => _answeringPlayer;
  bool _answeringPlayer = false;

  Simulation? get simulation => _sim;

  /// The run's origin (the snapshot carries it only once the run ends).
  OriginId? origin;

  /// RUN-1: a new run at [difficulty], awaiting placement, paused.
  void newRun(OriginId origin, Difficulty difficulty, {int? seed}) {
    ticks.stop();
    this.origin = origin;
    _sim = Simulation.newRun(content, NewRunParams(origin: origin, difficulty: difficulty, seed: seed ?? seeds.nextSeed()));
    decline.eraBegan();
    observer?.eraBegan(origin);
    clock.value = const ClockState();
    snapshot.value = _sim!.snapshot;
  }

  /// Continues a saved run, paused (UX-14).
  void resume(Simulation sim, OriginId origin) {
    ticks.stop();
    this.origin = origin;
    _sim = sim;
    decline.eraResumed(sim.snapshot);
    clock.value = const ClockState();
    snapshot.value = sim.snapshot;
  }

  /// Applies [command] at once, paused or not (OI-26), and publishes.
  StepResult submit(Command command) {
    final r = _observed(_sim!.submit(command));
    _answeringPlayer = true;
    try {
      _publish(r.snapshot, r.events);
    } finally {
      _answeringPlayer = false;
    }
    if (r.snapshot.status != RunStatus.running) _stopClock();
    return r;
  }

  void pause() {
    if (clock.value.paused) return;
    clock.value = clock.value.copyWith(paused: true);
    ticks.stop();
  }

  /// Runs at [speed] (1, 2, 4); also resumes.
  void play([int? speed]) {
    final sim = _sim;
    if (sim == null || sim.snapshot.status != RunStatus.running) return;
    clock.value = ClockState(paused: false, speed: speed ?? clock.value.speed);
    _scheduler.reset();
    ticks.start(_onFrame);
  }

  void _onFrame(Duration elapsed) {
    final sim = _sim;
    if (sim == null || clock.value.paused) return;
    final steps = _scheduler.stepsFor(elapsed, clock.value.speed);
    if (steps == 0) return;
    _runSteps(sim, steps);
    if (sim.snapshot.status != RunStatus.running) _stopClock();
  }

  StepResult _observed(StepResult r) {
    decline.observe(r);
    observer?.observe(r);
    return r;
  }

  /// Runs up to [steps] ticks and publishes once.
  void _runSteps(Simulation sim, int steps) {
    final events = <SimEvent>[];
    for (var i = 0; i < steps && sim.snapshot.status == RunStatus.running; i++) {
      if (settings.value.collectPickups) events.addAll(_collectFading(sim));
      events.addAll(_observed(sim.step()).events);
    }
    _publish(sim.snapshot, events);
  }

  /// Automatic collection (PICK): before each single tick, since one frame
  /// can run several. New-region pickups pay themselves. The commands are
  /// logged like taps, so replay needs no setting.
  List<SimEvent> _collectFading(Simulation sim) => [
        for (final p in sim.snapshot.pickups)
          if (p.kind == PickupKind.naturalSelection && p.ticksLeft == 1) ..._observed(sim.submit(CollectPickup(p.id))).events,
      ];

  /// Runs [ticks] ticks at once and publishes the result (debug preview,
  /// tests).
  void advance(int ticks) => _runSteps(_sim!, ticks);

  /// Publishes [events] with the current snapshot, as if a step had made
  /// them (tests of reactions to rare moments).
  @visibleForTesting
  void debugPublish(List<SimEvent> events) => _publish(snapshot.value!, events);

  void _publish(Snapshot s, List<SimEvent> events) {
    snapshot.value = s;
    for (final e in events) {
      _events.add(e);
    }
  }

  void _stopClock() {
    ticks.stop();
    clock.value = clock.value.copyWith(paused: true);
  }

  /// Leaves the run (Save and quit, or after the summary).
  void close() {
    _stopClock();
    _sim = null;
    snapshot.value = null;
  }

  void dispose() {
    ticks.stop();
    _events.close();
    snapshot.dispose();
    clock.dispose();
  }
}
