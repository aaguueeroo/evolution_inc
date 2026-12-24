// What shaped an era: the epoch its species gained the most people in, and
// the one it lost the most in and why. Worked out tick by tick from what the engine
// reports, as part of the era's tally.

import '../../sim/sim.dart';

/// How the species' total changed in one epoch.
final class EpochChange {
  const EpochChange(this.epoch, this.people, {this.regions = 0, this.cause});

  factory EpochChange.fromJson(Map<String, Object?> j) => EpochChange(
    j['epoch']! as int,
    (j['people']! as num).toDouble(),
    regions: (j['regions'] as int?) ?? 0,
    cause: j['cause'] == null ? null : Cause.fromJson((j['cause']! as Map).cast<String, Object?>()),
  );

  /// Read from an optional [value] of a stored map.
  static EpochChange? maybe(Object? value) =>
      value == null ? null : EpochChange.fromJson((value as Map).cast<String, Object?>());

  /// 1-based.
  final int epoch;

  /// Gained, or lost if negative.
  final double people;

  /// Settled in it for the first time.
  final int regions;

  /// Of a loss: what took more than anything else; null when that isn't sure.
  final Cause? cause;

  Map<String, Object?> toJson() => {
    'epoch': epoch,
    'people': people,
    if (regions > 0) 'regions': regions,
    if (cause != null) 'cause': cause!.toJson(),
  };
}

final class EraEpochs {
  EraEpochs();

  factory EraEpochs.fromJson(Map<String, Object?> j) => EraEpochs()
    .._best = EpochChange.maybe(j['best'])
    .._hardest = EpochChange.maybe(j['hardest'])
    .._epoch = j['epoch']! as int
    .._start = (j['start']! as num).toDouble()
    .._total = (j['total']! as num).toDouble()
    .._regions = j['regions']! as int
    .._causes.addAll([for (final c in j['causes']! as List) Cause.fromJson((c as Map).cast<String, Object?>())]);

  /// A change of less than this share of what the epoch began with shapes
  /// nothing.
  static const _least = 0.1;

  /// What a player can be told a species died of. Any other loss (old age
  /// that births didn't make up for, the way between regions, an offer's
  /// price) only counts to know whether one of these was really the main one.
  static const _told = {CauseKind.heat, CauseKind.cold, CauseKind.hunger, CauseKind.predation, CauseKind.event};

  // Of the epochs that ended.
  EpochChange? _best;
  EpochChange? _hardest;

  // Of the one in play.
  int _epoch = 1;
  double _start = 0;
  double _total = 0;
  int _regions = 0;
  final List<Cause> _causes = [];

  /// Of the whole era so far, the epoch in play included. Of equals, the first.
  EpochChange? get best => switch (_current) {
    final now? when now.people > (_best?.people ?? 0) => now,
    _ => _best,
  };
  EpochChange? get hardest => switch (_current) {
    final now? when now.people < (_hardest?.people ?? 0) => now,
    _ => _hardest,
  };

  /// One observation, in [epoch]: a tick, or a command between two.
  void follow(Snapshot s, List<SimEvent> events, {required int epoch, required bool ticked}) {
    if (epoch != _epoch) {
      final (best, hardest) = (this.best, this.hardest);
      _best = best;
      _hardest = hardest;
      _epoch = epoch;
      _start = _total;
      _regions = 0;
      _causes.clear();
    }
    _total = s.playerTotal;
    if (!ticked) return; // each population still shows its last tick
    for (final e in events) {
      switch (e) {
        case RegionSettled(:final species, firstTimeForPlayer: true) when species == SpeciesId.player:
          _regions++;
        // The few it had left, on its last tick.
        case RegionLost(:final species, :final causes) when species == SpeciesId.player:
          causes.where((c) => c.kind == CauseKind.dwindled).forEach(_add);
        default:
          break;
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

  /// Null for the first epoch, when everything grows.
  EpochChange? get _current {
    if (_epoch == 1 || _start <= 0) return null;
    final people = _total - _start;
    if (people.abs() < _least * _start) return null;
    return EpochChange(_epoch, people, regions: _regions, cause: people < 0 ? _mainLoss : null);
  }

  Cause? get _mainLoss {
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
    final unseen = (_total - _start - seen).abs();
    final next = losses.length > 1 ? losses[1].amount : 0;
    return _told.contains(main.kind) && main.amount < next - unseen ? main : null;
  }

  Map<String, Object?> toJson() => {
    if (_best != null) 'best': _best!.toJson(),
    if (_hardest != null) 'hardest': _hardest!.toJson(),
    'epoch': _epoch,
    'start': _start,
    'total': _total,
    'regions': _regions,
    'causes': [for (final c in _causes) c.toJson()],
  };
}
