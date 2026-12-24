// What changed the species' numbers over a stretch of the era, and the one
// thing that took the most, when that is sure.

import '../../sim/sim.dart';

final class CauseStretch {
  /// From the beginning of [epoch] (1-based), with [start] people.
  CauseStretch(this.epoch, this.start);

  factory CauseStretch.fromJson(Map<String, Object?> j) => CauseStretch(j['epoch']! as int, (j['start']! as num).toDouble())
    .._causes.addAll([for (final c in j['causes']! as List) Cause.fromJson((c as Map).cast<String, Object?>())]);

  final int epoch;
  final double start;
  final List<Cause> _causes = [];

  /// What a player can be told a species died of. Any other loss (old age
  /// that births didn't make up for, the way between regions, an offer's
  /// price) only counts to know whether one of these was really the main one.
  static const _told = {CauseKind.heat, CauseKind.cold, CauseKind.hunger, CauseKind.predation, CauseKind.event};

  /// Adds one tick. Only a tick: after a command, each population still shows
  /// its last one.
  void add(Snapshot s, List<SimEvent> events) {
    for (final e in events) {
      // The few it had left in a region, on its last tick.
      if (e case RegionLost(:final species, :final causes) when species == SpeciesId.player) {
        causes.where((c) => c.kind == CauseKind.dwindled).forEach(_add);
      }
    }
    for (final r in s.regions) {
      for (final p in r.populations) {
        if (p.species == SpeciesId.player) p.lastTick.forEach(_add);
      }
    }
  }

  void _add(Cause c) {
    final i = _causes.indexWhere((o) => o.kind == c.kind && o.ref == c.ref);
    if (i < 0) {
      _causes.add(c);
    } else {
      _causes[i] = Cause(c.kind, _causes[i].amount + c.amount, c.ref);
    }
  }

  /// What took more than anything else, with [total] people left; null when
  /// that isn't sure.
  Cause? mainLoss(double total) {
    var seen = 0.0, renewal = 0.0;
    final losses = <Cause>[];
    for (final c in _causes) {
      seen += c.amount;
      switch (c.kind) {
        case CauseKind.births || CauseKind.natural:
          renewal += c.amount;
        case CauseKind.migrationIn || CauseKind.migrationOut:
          break; // from one of its regions to another
        default:
          if (c.amount < 0) losses.add(c);
      }
    }
    if (renewal < 0) losses.add(Cause(CauseKind.natural, renewal));
    if (losses.isEmpty) return null;
    losses.sort((a, b) => a.amount.compareTo(b.amount));
    final main = losses.first;
    // What else happened on the last tick of a population that is gone isn't in
    // the snapshot, nor is what a command took: with that against it, it must
    // still be the first.
    final unseen = (total - start - seen).abs();
    final next = losses.length > 1 ? losses[1].amount : 0;
    return _told.contains(main.kind) && main.amount < next - unseen ? main : null;
  }

  Map<String, Object?> toJson() => {
    'epoch': epoch,
    'start': start,
    'causes': [for (final c in _causes) c.toJson()],
  };
}
