// Autosave and Continue (architecture §13.2, §14; 05 §5.1): one save slot,
// written on every new epoch, when the app leaves the foreground and on
// Save and quit; read once at start for the Title. A finished era goes to
// Best eras and clears the slot.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

import '../sim/sim.dart';
import 'achievements/achievement_observer.dart';
import 'achievements/era_tally.dart';
import 'achievements/notebook_view.dart';
import 'best_eras.dart';
import 'game_controller.dart';
import 'persistence/repositories.dart';
import 'persistence/save_migrator.dart';
import 'services.dart';

/// What the Title knows about the save slot.
sealed class SavedRun {
  const SavedRun();
}

final class NoSave extends SavedRun {
  const NoSave();
}

/// A run that can continue.
final class ReadySave extends SavedRun {
  const ReadySave(this.simulation, this.origin, this.tally, this.genesSeen);

  final Simulation simulation;
  final OriginId origin;

  /// What the era has met so far; null when the save doesn't say.
  final EraTally? tally;

  /// See [RunStore.genesSeen].
  final Set<GeneId> genesSeen;

  Snapshot get snapshot => simulation.snapshot;
}

/// The slot can't be read; it stays until a new era is saved over it, in case
/// it can be read another time.
final class UnreadableSave extends SavedRun {
  const UnreadableSave();
}

/// The save was from an incompatible version and the slot was cleared. Its
/// score went to Best eras if the era [counts] (RANK-1); if not, it was too
/// short for them. When Best eras can't be written, both wait for the next start.
final class IncompatibleSave extends SavedRun {
  const IncompatibleSave({required this.counts});

  final bool counts;
}

final class RunStore {
  RunStore({
    required this.controller,
    required this.saves,
    required this.eras,
    required this.achievements,
    required this.clock,
    required this.content,
  });

  final GameController controller;
  final SaveRepository saves;
  final BestEras eras;
  final AchievementObserver achievements;
  final Clock clock;
  final ContentCatalog content;

  /// Null while the slot is being read or replaced.
  final ValueNotifier<SavedRun?> saved = ValueNotifier(null);

  /// The last finished era and its rank in Best eras (null when it didn't
  /// make the list), for the run summary.
  final ValueNotifier<(EraRecord, int?)?> lastEra = ValueNotifier(null);

  /// What [lastEra] added to the notebook, and one thing still to do. Set
  /// before it.
  EraNews? lastEraNews;

  /// The genes within reach the player has seen in this era: the Genes button
  /// counts the others as new. It travels with the run's save.
  Set<GeneId> genesSeen = const {};

  /// Bumped each time an autosave fails, so the game can say so (08 §6.14).
  final ValueNotifier<int> failedAutosaves = ValueNotifier(0);

  StreamSubscription<SimEvent>? _events;
  Future<void> _writes = Future.value();

  /// Eras that ended and aren't in Best eras yet, oldest first. While there is
  /// any, nothing is written over the slot, which holds the last save of the
  /// first: that is what stays if the app is closed.
  final List<EraRecord> _unrecorded = [];
  Future<void> _recording = Future.value();

  /// Starts autosaving, gives the notebook what Best eras proves, and reads
  /// the slot.
  Future<void> start() async {
    _events ??= controller.events.listen(_onEvent);
    try {
      achievements.notebook.fillFromRecords(await eras.loadAll());
    } on Object catch (e) {
      debugPrint('notebook not filled from Best eras: $e');
    }
    await check();
  }

  void dispose() {
    _events?.cancel();
    saved.dispose();
    lastEra.dispose();
    failedAutosaves.dispose();
  }

  /// Reads the slot: an old schema is migrated, a save that can't continue
  /// is scored into Best eras and cleared, an unreadable one is reported.
  Future<void> check() async {
    final SavedRun result;
    try {
      final json = await saves.read();
      if (json == null) {
        result = const NoSave();
      } else {
        switch (Simulation.load(content, migrateSave(json))) {
          case Resumed(:final simulation):
            result = ReadySave(simulation, OriginId(json['origin']! as String), _tallyOf(json), _genesSeenOf(json));
          case Incompatible(:final score):
            final era = EraRecord.saved(score, endedAt: clock.now());
            try {
              await _record(era);
              await saves.clear();
            } on Object catch (e) {
              debugPrint('old era not recorded, kept for the next start: $e');
            }
            result = IncompatibleSave(counts: era.counts);
        }
      }
    } on Object catch (e) {
      debugPrint('save unreadable: $e');
      saved.value = const UnreadableSave();
      return;
    }
    saved.value = result;
  }

  /// The engine ignores it; it isn't part of the save's schema (ACH-5).
  static const _tallyKey = 'eraTally';

  /// A missing or unreadable tally is made again from the log on Continue.
  static EraTally? _tallyOf(Map<String, Object?> save) {
    try {
      return EraTally.fromJson((save[_tallyKey]! as Map).cast<String, Object?>());
    } on Object {
      return null;
    }
  }

  /// Next to the tally, like it no part of the save's schema.
  static const _genesSeenKey = 'genesSeen';

  /// None in a save from before it was kept.
  static Set<GeneId> _genesSeenOf(Map<String, Object?> save) => switch (save[_genesSeenKey]) {
        final List<Object?> ids => {for (final id in ids.whereType<String>()) GeneId(id)},
        _ => const {},
      };

  /// Autosave: writes the controller's run to the slot, while it is running.
  Future<void> save() async {
    if (!await _write()) failedAutosaves.value++;
  }

  /// False when the run couldn't be written. Without a running run there is
  /// nothing to write.
  Future<bool> _write() {
    final sim = controller.simulation;
    if (sim == null || sim.snapshot.status != RunStatus.running) return _writes.then((_) => true);
    final json = {...sim.toSave(), _tallyKey: ?achievements.tally?.toJson(), _genesSeenKey: [for (final g in genesSeen) g.value]};
    // The notebook first: a save that already has a moment must never outlive
    // the notebook that lacks it (ACH-5). And any era this save replaces.
    final replaces = _unrecorded.isNotEmpty;
    final written = _writes.then((_) => replaces ? _record() : achievements.notebook.flush()).then((_) => saves.write(json)).then(
      (_) {
        if (saved.value is UnreadableSave) saved.value = const NoSave();
        return true;
      },
      onError: (Object e) {
        debugPrint('save failed: $e');
        return false;
      },
    );
    _writes = written;
    return written;
  }

  /// Save and quit: writes the run, closes it, and offers it on the Title.
  /// False when it couldn't be written: the run stays open.
  Future<bool> saveAndClose() async {
    final sim = controller.simulation;
    final origin = controller.origin;
    if (!await _write()) return false;
    controller.close();
    if (sim != null && origin != null && sim.snapshot.status == RunStatus.running) {
      saved.value = ReadySave(sim, origin, achievements.tally, genesSeen);
    }
    return true;
  }

  /// Quits without saving: the Title offers what the slot still holds.
  Future<void> closeUnsaved() {
    controller.close();
    return check();
  }

  /// Continue: the saved run, paused.
  void resumeSaved() {
    final s = saved.value;
    if (s is! ReadySave) return;
    _unrecorded.removeWhere((e) => _isRunOf(e, s)); // it goes on
    achievements.eraResumed(s.snapshot, s.origin, s.tally);
    genesSeen = s.genesSeen;
    controller.resume(s.simulation, s.origin);
  }

  /// A new era replaces the saved one, which ends now and is scored
  /// (`dialog.replaceSave`). When that fails, the slot is read again: the era
  /// that didn't end is still there to continue. One that had ended already
  /// is scored as it did, not as its last save.
  Future<void> replaceSaved() async {
    final s = saved.value;
    if (s is! ReadySave) return;
    saved.value = null;
    try {
      if (_unrecorded.any((e) => _isRunOf(e, s))) {
        await _record();
      } else {
        final sim = s.simulation..submit(const EndRun());
        if (sim.snapshot.outcome != null) await _record(_recordOf(sim.snapshot, s.tally));
      }
      await _writes;
      await saves.clear();
    } on Object catch (e) {
      debugPrint('save not replaced: $e');
      return check();
    }
    saved.value = const NoSave();
  }

  /// The app left the foreground: save now (architecture §13.2).
  void onLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) save();
  }

  void _onEvent(SimEvent e) {
    switch (e) {
      case LifePlaced():
        genesSeen = const {};
        save(); // before time runs: the player may look around for long
      case EpochStarted():
        save();
      case RunEnded():
        _recordEnded().catchError((Object e) {
          debugPrint('ended era not recorded: $e');
          return check(); // its last save is still there
        });
      default:
        break;
    }
  }

  EraRecord _recordOf(Snapshot ended, EraTally? tally) => EraRecord.ended(
    ended,
    contentVersion: content.contentVersion,
    endedAt: clock.now(),
    knowledge: tally?.knowledge,
    epochs: tally?.epochs,
  );

  static bool _isRunOf(EraRecord era, ReadySave save) =>
      era.isRun(save.snapshot.seed, save.origin, save.snapshot.difficulty);

  /// Writes [era] in Best eras, after any that couldn't be written before.
  /// When it fails it is kept for the next time.
  ///
  /// The notebook before anything that says the era is over: a kill in between
  /// plays the last stretch again instead of losing what it earned (ACH-5).
  Future<void> _record([EraRecord? era]) {
    if (era != null) {
      _unrecorded
        ..removeWhere(era.isSameRun)
        ..add(era);
    }
    final recorded = _recording.then((_) async {
      await achievements.notebook.flush();
      for (final e in [..._unrecorded]) {
        final rank = await eras.record(e);
        _unrecorded.remove(e);
        if (lastEra.value?.$1 == e) lastEra.value = (e, rank);
      }
    });
    _recording = recorded.onError((_, _) {});
    return recorded;
  }

  /// The summary reads [lastEra] at once; its rank follows the write.
  Future<void> _recordEnded() async {
    final snap = controller.snapshot.value;
    if (snap?.outcome == null) return;
    final era = _recordOf(snap!, achievements.tally);
    lastEraNews = achievements.notebook.closeEra(achievements.tally?.startedAt);
    lastEra.value = (era, null);
    await _record(era);
    await _writes;
    // Never saved: the slot still holds what couldn't be read.
    if (saved.value is UnreadableSave) return;
    await saves.clear();
    saved.value = const NoSave();
  }
}
