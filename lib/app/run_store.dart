// Autosave and Continue (architecture §13.2, §14; 05 §5.1): one save slot,
// written on every new epoch, when the app leaves the foreground and on
// Save and quit; read once at start for the Title. A finished era goes to
// Best eras and clears the slot.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

import '../sim/sim.dart';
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
  const ReadySave(this.simulation, this.origin);

  final Simulation simulation;
  final OriginId origin;

  Snapshot get snapshot => simulation.snapshot;
}

/// The slot can't be read; it stays until a new era replaces it.
final class UnreadableSave extends SavedRun {
  const UnreadableSave();
}

/// The save was from an incompatible version: its score went to Best eras
/// and the slot was cleared.
final class IncompatibleSave extends SavedRun {
  const IncompatibleSave();
}

final class RunStore {
  RunStore({
    required this.controller,
    required this.saves,
    required this.eras,
    required this.clock,
    required this.content,
  });

  final GameController controller;
  final SaveRepository saves;
  final BestEras eras;
  final Clock clock;
  final ContentCatalog content;

  /// Null until [check] has read the slot.
  final ValueNotifier<SavedRun?> saved = ValueNotifier(null);

  /// The last finished era and its rank in Best eras (null when it didn't
  /// make the list), for the run summary.
  final ValueNotifier<(EraRecord, int?)?> lastEra = ValueNotifier(null);

  StreamSubscription<SimEvent>? _events;
  Future<void> _writes = Future.value();

  /// Starts autosaving and reads the slot.
  Future<void> start() {
    _events ??= controller.events.listen(_onEvent);
    return check();
  }

  void dispose() {
    _events?.cancel();
    saved.dispose();
    lastEra.dispose();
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
            result = ReadySave(simulation, OriginId(json['origin']! as String));
          case Incompatible(:final score):
            await eras.record(EraRecord.saved(score, endedAt: clock.now()));
            await saves.clear();
            result = const IncompatibleSave();
        }
      }
    } on Object catch (e) {
      debugPrint('save unreadable: $e');
      saved.value = const UnreadableSave();
      return;
    }
    saved.value = result;
  }

  /// Writes the controller's run to the slot, while it is running.
  Future<void> save() {
    final sim = controller.simulation;
    if (sim == null || sim.snapshot.status != RunStatus.running) return _writes;
    final json = sim.toSave();
    return _writes = _writes.then((_) => saves.write(json)).catchError((Object e) => debugPrint('autosave failed: $e'));
  }

  /// Save and quit: writes the run, closes it, and offers it on the Title.
  Future<void> saveAndClose() async {
    final sim = controller.simulation;
    final origin = controller.origin;
    await save();
    controller.close();
    if (sim != null && origin != null && sim.snapshot.status == RunStatus.running) {
      saved.value = ReadySave(sim, origin);
    }
  }

  /// Continue: the saved run, paused.
  void resumeSaved() {
    final s = saved.value;
    if (s is ReadySave) controller.resume(s.simulation, s.origin);
  }

  /// A new era replaces the slot: a saved run ends now and is scored
  /// (`dialog.replaceSave`); an unreadable one is dropped.
  Future<void> replaceSaved() async {
    final s = saved.value;
    if (s is ReadySave) {
      final sim = s.simulation;
      sim.submit(const EndRun());
      if (sim.snapshot.outcome != null) {
        await eras.record(EraRecord.ended(sim.snapshot, contentVersion: content.contentVersion, endedAt: clock.now()));
      }
    }
    await _writes;
    await saves.clear();
    saved.value = const NoSave();
  }

  /// The app left the foreground: save now (architecture §13.2).
  void onLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) save();
  }

  void _onEvent(SimEvent e) {
    switch (e) {
      case EpochStarted():
        save();
      case RunEnded():
        _recordEnded();
      default:
        break;
    }
  }

  /// The summary reads [lastEra] at once; its rank follows the write.
  Future<void> _recordEnded() async {
    final snap = controller.snapshot.value;
    if (snap?.outcome == null) return;
    final era = EraRecord.ended(snap!, contentVersion: content.contentVersion, endedAt: clock.now());
    lastEra.value = (era, null);
    final rank = await eras.record(era);
    lastEra.value = (era, rank);
    await _writes;
    await saves.clear();
    saved.value = const NoSave();
  }
}
