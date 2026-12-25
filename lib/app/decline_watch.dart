// Notices when the player's species collapses, epoch by epoch, and what it
// loses most people to. It only reads the run: the simulation doesn't know it
// exists, and nothing of it is saved, so after Continue it needs an epoch.

import '../sim/sim.dart';
import 'achievements/cause_stretch.dart';

/// The species shrinking fast, as the last epoch left it.
final class Decline {
  const Decline({required this.lost, this.cause, this.news = false});

  /// People lost over the last epoch.
  final double lost;

  /// What took more than anything else; null when that isn't sure.
  final Cause? cause;

  /// Worth telling now: not told lately, or of another cause.
  final bool news;
}

final class DeclineWatch {
  /// Fewer than this share of an epoch before, or of three before.
  static const _ofOneBefore = 0.75;
  static const _ofThreeBefore = 0.6;
  static const _memory = 3;

  /// Epochs between two news of the same fall.
  static const _quietFor = 3;

  /// The first two epochs, 0-based, are too early to tell.
  static const _firstEpoch = 2;

  /// How many people each of the last epochs began with, oldest first.
  final List<double> _starts = [];
  double _total = 0;
  int? _tick;

  /// The epoch in play; null while it wasn't seen from its start.
  CauseStretch? _stretch;

  int? _toldAt;
  Cause? _toldCause;

  /// While the species falls: worked out at the start of each epoch, and over
  /// once it has grown in it.
  Decline? get current => _current;
  Decline? _current;

  /// A new era, before life is placed.
  void eraBegan() => _forget();

  /// A saved run goes on from [s].
  void eraResumed(Snapshot s) {
    _forget();
    _tick = s.tick;
    _total = s.playerTotal;
  }

  void _forget() {
    _starts.clear();
    _total = 0;
    _tick = null;
    _stretch = null;
    _toldAt = null;
    _toldCause = null;
    _current = null;
  }

  /// Every step and command of the era, in order.
  void observe(StepResult r) {
    final s = r.snapshot;
    // The events of the tick that opens an epoch belong to it.
    if (r.events.whereType<EpochStarted>().firstOrNull case final started?) _begin(started.epoch);
    _total = s.playerTotal;
    if (_current != null && _total > _starts.last) _current = null;
    final ticked = s.tick > (_tick ?? 0);
    _tick = s.tick;
    if (ticked) _stretch?.add(s, r.events);
  }

  void _begin(int epoch) {
    final ended = _stretch;
    _current = ended != null && epoch >= _firstEpoch ? _judge(ended, epoch) : null;
    if (_starts.length == _memory) _starts.removeAt(0);
    _starts.add(_total);
    _stretch = CauseStretch(epoch + 1, _total);
  }

  Decline? _judge(CauseStretch ended, int epoch) {
    final before = ended.start;
    final change = _total - before;
    // It may be recovering from a fall of some epochs ago.
    if (_total <= 0 || change >= 0) return null;
    final falls =
        _total < _ofOneBefore * before || (_starts.length == _memory && _total < _ofThreeBefore * _starts.first);
    if (!falls) return null;
    final cause = ended.mainLoss(_total);
    final another = cause != null && (cause.kind != _toldCause?.kind || cause.ref != _toldCause?.ref);
    final news = _toldAt == null || epoch - _toldAt! >= _quietFor || another;
    if (news) {
      _toldAt = epoch;
      _toldCause = cause;
    }
    return Decline(lost: -change, cause: cause, news: news);
  }
}
