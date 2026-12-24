// Keeps the notebook: one write at a time whenever something is added, what
// Best eras can prove (ACH-6, NOTE-4), and what the screens ask for. A file
// that can't be read or written never stops the game.

import 'package:flutter/foundation.dart';

import '../../sim/sim.dart';
import '../best_eras.dart';
import '../persistence/repositories.dart';
import '../services.dart';
import 'achievement_defs.dart';
import 'notebook.dart';
import 'notebook_view.dart';

/// Notifies when the notebook changes.
final class NotebookStore extends ChangeNotifier {
  NotebookStore({
    required this.achievements,
    required this.content,
    required this.clock,
    required this.repository,
    Notebook? book,
  }) : book = book ?? Notebook();

  /// With what [repository] holds; an empty notebook when it can't be read.
  static Future<NotebookStore> open({
    required AchievementList achievements,
    required ContentCatalog content,
    required Clock clock,
    required NotebookRepository repository,
  }) async {
    Notebook? book;
    try {
      book = await repository.load();
    } on Object catch (e) {
      debugPrint('notebook unreadable: $e');
      book = Notebook()..recovered = true;
    }
    return NotebookStore(achievements: achievements, content: content, clock: clock, repository: repository, book: book);
  }

  final AchievementList achievements;
  final ContentCatalog content;
  final Clock clock;
  final NotebookRepository repository;
  final Notebook book;

  bool _dirty = false;
  Future<void> _writes = Future.value();

  /// Something was added to [book]: tells the screens and writes it.
  void changed() {
    _dirty = true;
    notifyListeners();
    flush();
  }

  /// Completes once everything added so far is written, or failed to be: a
  /// failed write is tried again with the next change.
  Future<void> flush() => _writes = _writes.then((_) => _write());

  Future<void> _write() async {
    if (!_dirty) return;
    _dirty = false;
    try {
      await repository.store(book);
    } on Object catch (e) {
      debugPrint('notebook not saved: $e');
      _dirty = true;
    }
  }

  /// The Title's mark.
  bool get hasNew => book.hasNew;

  /// The notebook screen opens (call it from the tap, not while building: it
  /// notifies): what it shows, with what's new since last
  /// time, which from now on isn't.
  NotebookView openNotebook() {
    final view = NotebookView.of(book, achievements, content);
    book
      ..openedAt = clock.now()
      ..recovered = false;
    changed();
    return view;
  }

  /// The era that began at [startedAt] ended: what the summary adds. Its
  /// nudge won't be the next era's. Null [startedAt]: the era wasn't followed.
  EraNews closeEra(DateTime? startedAt) {
    final nudge = nudgeOf(book, achievements, content);
    if (nudge != null) {
      book.lastNudge = nudge.def.id;
      changed();
    }
    if (startedAt == null) return EraNews(achievements: const [], newEntries: 0, nudge: nudge);
    final byId = {for (final a in achievements.all) a.id: a};
    return EraNews(
      achievements: [
        for (final e in book.achievements.toList().reversed)
          if (e.value.run?.isAtSameMomentAs(startedAt) ?? false) ?byId[e.key],
      ],
      newEntries: book.entryDates.where((at) => !at.isBefore(startedAt)).length,
      nudge: nudge,
    );
  }

  /// At every start: writes what the stored eras prove, without news. Eras
  /// hold no gene ids, so genes only come from play.
  void fillFromRecords(List<EraRecord> eras) {
    final now = clock.now();
    var added = false;
    for (final era in [...eras]..sort((a, b) => a.endedAt.compareTo(b.endedAt))) {
      if (book.reach(era.origin, era.difficulty, era.maxStage, now)) added = true;
      for (final m in era.markers) {
        final ref = m.ref;
        if (ref == null) continue;
        final isNew = switch (m.kind) {
          EraMarkerKind.climate => book.meetEvent(EventId(ref), now, era.origin),
          EraMarkerKind.rival => book.meetRival(RivalId(ref), now, era.origin),
          EraMarkerKind.stage || EraMarkerKind.extinct => false,
        };
        if (isNew) added = true;
      }
      for (final a in achievements.all) {
        if (a.conditions.isNotEmpty || !_proves(era, a)) continue;
        final earned = EarnedAchievement(at: now, origin: era.origin, difficulty: era.difficulty, fromRecords: true);
        if (book.earn(a.id, earned)) added = true;
      }
    }
    for (final a in achievements.all) {
      final condition = a.notebook;
      if (condition?.page != NotebookPage.origins || !NotebookProgress.of(condition!, book, content).done) continue;
      if (book.earn(a.id, EarnedAchievement(at: now, fromRecords: true))) added = true;
    }
    if (added) changed();
  }

  static bool _proves(EraRecord era, AchievementDef a) =>
      a.era.passes(era.origin, era.difficulty) &&
      switch (a.at) {
        StageMoment(:final stage) => era.maxStage.index >= stage.index,
        EraEndMoment() => era.outcome == RunOutcome.eraEnd,
        AnyMoment() || EventEndedMoment() => false,
      };
}
