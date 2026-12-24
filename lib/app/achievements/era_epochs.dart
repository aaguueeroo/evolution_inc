// What shaped an era: the epoch its species recovered the most people in, the
// one it lost the most in and why, and the fall that ended it. Worked out tick
// by tick from what the engine reports, as part of the era's tally.

import '../../sim/sim.dart';
import 'cause_stretch.dart';

/// How the species' total changed in one epoch, or from it to the era's end.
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
    .._recovery = EpochChange.maybe(j['recovery'])
    .._hardest = EpochChange.maybe(j['hardest'])
    .._total = (j['total']! as num).toDouble()
    .._regions = j['regions']! as int
    .._below = j['below']! as bool
    .._now = CauseStretch.fromJson(j)
    // A save from before falls were followed tells of the next one.
    .._fall = j['fall'] == null ? null : CauseStretch.fromJson((j['fall']! as Map).cast<String, Object?>())
    .._fallHardest = EpochChange.maybe(j['fallHardest']);

  /// A change of less than this share of what the epoch began with shapes
  /// nothing.
  static const _least = 0.1;

  /// Until here a species fills its first regions: no gain is a recovery.
  static const _firstRecovery = 5;

  /// While an epoch ends with this share of the most people it had, a species
  /// hasn't begun to fall.
  static const _standing = 0.6;

  // Of the epochs that ended.
  EpochChange? _recovery;
  EpochChange? _hardest;

  // Of the one in play.
  CauseStretch _now = CauseStretch(1, 0);
  double _total = 0;
  int _regions = 0;

  /// It began with fewer people than the species had had.
  bool _below = false;

  /// Since the last epoch that ended standing, or with a recovery. Null when a
  /// save doesn't say it.
  CauseStretch? _fall = CauseStretch(1, 0);

  /// Of the epochs of the fall that ended.
  EpochChange? _fallHardest;

  /// Of the whole era so far, the epoch in play included. Of equals, the first.
  EpochChange? get recovery => switch (_recoveryNow) {
    final now? when now.people > (_recovery?.people ?? 0) => now,
    _ => _recovery,
  };
  EpochChange? get hardest => _harder(_hardest);

  /// Of the epochs of the fall so far.
  EpochChange? get hardestOfFall => _harder(_fallHardest);

  /// The fall so far: since which epoch, how many people, and to what; null
  /// without a sure cause.
  EpochChange? get fall => switch (_fall) {
    final fall? => switch (fall.mainLoss(_total)) {
      final cause? => EpochChange(fall.epoch, _total - fall.start, cause: cause),
      null => null,
    },
    null => null,
  };

  EpochChange? get _recoveryNow => switch (_current) {
    final now? when _below && now.epoch >= _firstRecovery && now.people > 0 => now,
    _ => null,
  };

  EpochChange? _harder(EpochChange? before) => switch (_current) {
    final now? when now.people < (before?.people ?? 0) => now,
    _ => before,
  };

  /// One observation, in [epoch]: a tick, or a command between two. [peak] is
  /// the most people the species had before it.
  void follow(Snapshot s, List<SimEvent> events, {required int epoch, required bool ticked, required double peak}) {
    if (epoch != _now.epoch) {
      final (recovery, hardest, hardestOfFall) = (this.recovery, this.hardest, this.hardestOfFall);
      final stood = _total >= _standing * peak || _recoveryNow != null;
      _recovery = recovery;
      _hardest = hardest;
      _fallHardest = stood ? null : hardestOfFall;
      if (stood) _fall = CauseStretch(epoch, _total);
      _now = CauseStretch(epoch, _total);
      _below = _total < peak;
      _regions = 0;
    }
    _total = s.playerTotal;
    if (!ticked) return;
    _regions += events
        .whereType<RegionSettled>()
        .where((e) => e.species == SpeciesId.player && e.firstTimeForPlayer)
        .length;
    _now.add(s, events);
    _fall?.add(s, events);
  }

  /// Null for the first epoch, when everything grows.
  EpochChange? get _current {
    if (_now.epoch == 1 || _now.start <= 0) return null;
    final people = _total - _now.start;
    if (people.abs() < _least * _now.start) return null;
    return EpochChange(_now.epoch, people, regions: _regions, cause: people < 0 ? _now.mainLoss(_total) : null);
  }

  Map<String, Object?> toJson() => {
    if (_recovery != null) 'recovery': _recovery!.toJson(),
    if (_hardest != null) 'hardest': _hardest!.toJson(),
    ..._now.toJson(),
    'total': _total,
    'regions': _regions,
    'below': _below,
    if (_fall != null) 'fall': _fall!.toJson(),
    if (_fallHardest != null) 'fallHardest': _fallHardest!.toJson(),
  };
}
