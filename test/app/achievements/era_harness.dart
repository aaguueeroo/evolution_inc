import 'dart:async';

import 'package:evolution_inc/app/achievements/achievement_defs.dart';
import 'package:evolution_inc/app/achievements/achievement_observer.dart';
import 'package:evolution_inc/app/achievements/notebook.dart';
import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/state/run_state.dart';

import '../../../tool/batch/policies.dart';
import '../../sim/helpers/runs.dart';
import '../../sim/helpers/scenario.dart';
import '../../ui/test_app.dart';

/// An era whose state each test sets by hand, watched by
/// the observer: any moment can be shown to it without playing up to it.
final class StagedEra {
  StagedEra({
    String origin = 'water',
    Difficulty difficulty = Difficulty.gentle,
    Notebook? book,
    AchievementList? achievements,
    ContentCatalog? content,
    Clock? clock,
  }) : sim = newRun(content ?? testContent, origin: origin, difficulty: difficulty),
       clock = clock ?? FixedClock(DateTime.utc(2026, 12, 24)),
       book = book ?? Notebook() {
    observer = AchievementObserver(
      testNotebook(clock: this.clock, book: this.book, achievements: achievements),
    );
    observer.eraBegan(OriginId(origin));
    observer.observe(sim.submit(PlaceLife(sim.snapshot.startRegions.first.region)));
  }

  final Simulation sim;
  final Clock clock;
  final Notebook book;
  late final AchievementObserver observer;

  RunState get state => sim.state;
  SpeciesState get player => state.species.first;
  Set<String> get earned => {for (final a in book.achievements) a.key};

  /// The state as it is now, and [events], as one step's result.
  void see([List<SimEvent> events = const []]) => observer.observe(StepResult(_now(), events));

  Snapshot _now() => sim.submit(const CollectPickup(-1)).snapshot;

  /// The player lives, settled, in exactly these regions, [each] people in
  /// each.
  void liveIn(Iterable<String> regions, {double each = 50}) {
    player.populations.clear();
    for (final r in regions) {
      sim.put(0, r, each);
    }
    for (final p in player.populations) {
      p.settled = true;
    }
  }

  void own(Iterable<String> genes) => player.owned
    ..clear()
    ..addAll(genes.map(GeneId.new));

  void end(RunOutcome outcome, [List<SimEvent> events = const []]) {
    state
      ..status = RunStatus.ended
      ..outcome = outcome
      ..finalScore = 100
      ..tier = Tier.survivor;
    see([...events, RunEnded(outcome, Tier.survivor, 100)]);
  }
}

SimEvent started(String event) => EventStarted(1, EventId(event), const EventTargetRef.world());
SimEvent ended(String event) => EventEnded(1, EventId(event), const EventTargetRef.world());
SimEvent developed(String gene) => GeneDeveloped(SpeciesId.player, gene, ProgressSource.bought);
SimEvent dropped(String gene) => GeneDropped(GeneId(gene));

/// Tells the tick of the run in play, so two notebooks are equal only if
/// everything came at the same tick.
final class TickClock implements Clock {
  AppServices? services;

  @override
  DateTime now() => DateTime.utc(2026, 12, 24).add(Duration(seconds: services?.controller.simulation?.snapshot.tick ?? 0));
}

/// The app's services over [saves] and [notebook], as after a start.
Future<AppServices> startApp({
  required MemorySaveRepository saves,
  required NotebookRepository notebook,
  LeaderboardRepository? leaderboard,
}) async {
  final clock = TickClock();
  final s = testServices(
    clock: clock,
    saves: saves,
    leaderboard: leaderboard,
    notebook: testNotebook(clock: clock, repository: notebook, book: await notebook.load()),
  );
  clock.services = s;
  await s.runs.start();
  return s;
}

/// A notebook whose writes take as long as the test wants: while [held], none
/// reaches [saved].
final class SlowNotebookRepository implements NotebookRepository {
  final MemoryNotebookRepository _file = MemoryNotebookRepository();
  Completer<void>? held;

  Map<String, Object?>? get saved => _file.saved;

  @override
  Future<Notebook> load() => _file.load();

  @override
  Future<void> store(Notebook book) async {
    if (held case final held?) await held.future;
    await _file.store(book);
  }
}

typedef Timed = ({int tick, Command command});

/// What a competent player does in one era, by tick.
List<Timed> competentEra({String origin = 'water', int seed = 7, Difficulty difficulty = Difficulty.gentle}) {
  final sim = newRun(testContent, origin: origin, seed: seed, difficulty: difficulty);
  final out = <Timed>[];
  void submit(Command c) {
    out.add((tick: sim.snapshot.tick, command: c));
    sim.submit(c);
  }

  submit(PlaceLife(sim.snapshot.startRegions.first.region));
  final policy = CompetentPolicy(testContent, OriginId(origin), 'tall');
  final random = PolicyRandom(seed);
  var events = const <SimEvent>[];
  while (sim.snapshot.status == RunStatus.running) {
    policy.decide(sim.snapshot, events, random).forEach(submit);
    events = sim.step().events;
  }
  return out;
}
