// Watches the era in play and writes what it earns and meets (ACH-1..ACH-8).
// It only reads the run: the simulation doesn't know it exists.

import 'dart:async';
import 'dart:math' show min;

import 'package:flutter/foundation.dart';

import '../../sim/sim.dart';
import '../game_controller.dart';
import '../services.dart';
import 'achievement_defs.dart';
import 'era_tally.dart';
import 'notebook.dart';
import 'notebook_store.dart';
import 'notebook_view.dart';

final class AchievementObserver implements StepObserver {
  AchievementObserver(this.notebook);

  final NotebookStore notebook;

  ContentCatalog get _content => notebook.content;
  Clock get _clock => notebook.clock;

  OriginId? _origin;
  EraTally? _tally;

  /// The last tick observed: tells a step from a command.
  int _tick = 0;
  bool _stopped = true;

  final StreamController<List<AchievementDef>> _earned = StreamController.broadcast();

  /// Earned together, while the era goes on: one line of news. What the end
  /// of an era earns goes straight to its summary.
  Stream<List<AchievementDef>> get earned => _earned.stream;

  /// Of the era in play, for its save; null before life is placed.
  EraTally? get tally => _tally;

  @override
  void eraBegan(OriginId origin) {
    _origin = origin;
    _tally = null;
    _tick = 0;
    _stopped = false;
  }

  /// A saved run goes on with the [tally] its save carries, or with one made
  /// from its log (ACH-7).
  void eraResumed(Snapshot s, OriginId origin, EraTally? tally) {
    eraBegan(origin);
    _tick = s.tick;
    _tally = tally;
    if (tally != null) return;
    _guarded(() {
      final now = _clock.now();
      _tally = EraTally.rebuilt(s, _content, startedAt: now);
      var added = false;
      for (final line in s.log) {
        if (_note(line.event, s, now)) added = true;
      }
      for (final g in s.genes) {
        if (g.display.index >= GeneDisplay.revealed.index && notebook.book.see(g.id, now)) added = true;
      }
      if (added) notebook.changed();
    });
  }

  /// Stops following this era: after an error, and for the debug preview.
  void stop() {
    _stopped = true;
    // The save goes without a tally; continuing it makes one from the log.
    _tally = null;
  }

  @override
  void observe(StepResult r) => _guarded(() => _observe(r.snapshot, r.events));

  /// ACH-8: an error here ends the watching, never the play.
  void _guarded(void Function() body) {
    if (_stopped) return;
    try {
      body();
    } on Object catch (e, stack) {
      debugPrint('achievements stopped for this era: $e\n$stack');
      stop();
    }
  }

  /// One observation (ACH-3).
  void _observe(Snapshot s, List<SimEvent> events) {
    final ticked = s.tick > _tick;
    final epoch = min((ticked ? s.tick - 1 : s.tick) ~/ s.ticksPerEpoch + 1, s.epochsPerEra);
    _tick = s.tick;
    if (s.status == RunStatus.awaitingPlacement) return;
    final now = _clock.now();
    final tally = _tally ??= EraTally(startedAt: now);
    var added = false;
    for (final e in events) {
      tally.add(e, _content);
      if (_note(e, s, now)) added = true;
    }
    final died = s.outcome?.outcome == RunOutcome.extinct;
    final earned = died ? const <AchievementDef>[] : _earnedNow(s, events, tally);
    for (final a in earned) {
      final earning = EarnedAchievement(
        at: now,
        run: tally.startedAt,
        origin: _origin,
        difficulty: s.difficulty,
        epoch: epoch,
      );
      notebook.book.earn(a.id, earning);
    }
    tally.epochs?.follow(s, events, epoch: epoch, ticked: ticked, peak: tally.peak);
    if (!died) tally.follow(s);
    if (added || earned.isNotEmpty) notebook.changed();
    if (earned.isNotEmpty && s.status == RunStatus.running) _earned.add(earned);
  }

  /// Writes in the notebook what [e] shows for the first time (NOTE-1).
  bool _note(SimEvent e, Snapshot s, DateTime now) {
    final book = notebook.book;
    return switch (e) {
      GeneRevealed(:final gene) => book.see(gene, now),
      OfferMade(:final gene) => book.see(gene, now),
      GeneDeveloped(:final species, :final target) when species == SpeciesId.player => book.develop(
        GeneId(target),
        now,
        _origin,
      ),
      StageReached(:final stage) => book.reach(_origin!, s.difficulty, stage, now),
      RivalArrived(:final rival) => book.meetRival(rival, now, _origin),
      EventStarted(:final event) => book.meetEvent(event, now, _origin),
      _ => false,
    };
  }

  List<AchievementDef> _earnedNow(Snapshot s, List<SimEvent> events, EraTally tally) {
    final check = _Check(s, tally, notebook.book, _content);
    return [
      for (final a in notebook.achievements.all)
        if (!notebook.book.isEarned(a.id) &&
            a.at.isIn(events) &&
            a.era.passes(_origin!, s.difficulty) &&
            a.conditions.every(check.holds))
          a,
    ];
  }
}

/// Whether conditions hold at one observation (§2).
final class _Check {
  _Check(this.s, this.tally, this.book, this.content);

  final Snapshot s;
  final EraTally tally;
  final Notebook book;
  final ContentCatalog content;

  late final Set<RegionId> _regions = {
    for (final r in s.regions)
      for (final p in r.populations)
        if (p.species == SpeciesId.player && p.settled) r.id,
  };

  late final List<GeneDef> _genes = [
    for (final g in s.genes)
      if (g.display == GeneDisplay.owned || g.display == GeneDisplay.dropping) content.geneById[g.id]!,
  ];

  bool holds(Condition condition) => switch (condition) {
    RegionsCondition(:final min, :final max, :final include) =>
      _within(_regions.length, min, max) && _regions.containsAll(include),
    GenesCondition(:final max, :final combinations, :final trait, :final minLevel) =>
      _within(_genes.length, null, max) &&
          _within(_genes.where((g) => g.combination).length, combinations, null) &&
          (trait == null || (s.species.first.levels[trait] ?? 0) >= minLevel!),
    HistoryCondition(:final steps, :final without) => _without(without) && _inOrder(steps),
    // As both were before this observation (ACH-3 step 5 comes last).
    ComebackCondition(:final share) => switch (tally.low) {
      final low? => !tally.rebuilt && s.playerTotal > tally.peak && low <= share * tally.peak,
      null => false,
    },
    NotebookCondition() => NotebookProgress.of(condition, book, content).done,
  };

  static bool _within(int n, int? min, int? max) => n >= (min ?? 0) && (max == null || n <= max);

  bool _without(List<Happening> without) =>
      without.isEmpty || (tally.complete && !tally.moments.any((m) => without.any((w) => w.matches(m))));

  bool _inOrder(List<Happening> steps) {
    var next = 0;
    for (final m in tally.moments) {
      if (next < steps.length && steps[next].matches(m)) next++;
    }
    return next == steps.length;
  }
}
