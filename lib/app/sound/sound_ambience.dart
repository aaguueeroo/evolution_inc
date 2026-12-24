// When the quiet background plays, and which one (09 §5, §6). It holds no
// truth of its own: the service says what the era wants now.

import 'dart:async';

import 'sound_cue.dart';

final class AmbienceDirector {
  AmbienceDirector({required this.send, required this.otherAudioPlaying, required this.untilQuiet});

  /// Makes this the ambience, at a volume, over a time; null for none.
  final void Function(Ambience? ambience, double volume, Duration fade) send;

  final Future<bool> Function() otherAudioPlaying;

  /// How long until our own sounds have been over for [silenceBeforeAsking].
  final Duration Function() untilQuiet;

  static const fadeIn = Duration(seconds: 3);
  static const cross = Duration(seconds: 4);

  /// Tense lets the sound of its event go first.
  static const tenseDelay = Duration(seconds: 1);

  static const lowFade = Duration(milliseconds: 400);
  static const backFade = Duration(milliseconds: 800);
  static const lowLevel = 0.5;

  /// The phone may count our own last sound as somebody's music.
  static const silenceBeforeAsking = Duration(milliseconds: 500);

  Ambience? _wanted;
  bool _low = false;

  /// What was last sent; null while waiting for the answer about other audio,
  /// and while other audio plays.
  Ambience? _playing;

  /// The question about other audio, or the wait before tense.
  Timer? _timer;

  /// Each time ambience is wanted again it asks anew; a late answer to an
  /// older question is ignored.
  int _asking = 0;

  /// [wanted] is null when there is nothing to accompany; then what plays goes
  /// away over [fadeOut]. [low]: the game waits, so half the level.
  void update({required Ambience? wanted, required bool low, required Duration fadeOut}) {
    final before = _wanted;
    final lowChanged = low != _low;
    _wanted = wanted;
    _low = low;
    if (wanted == null) {
      if (before != null) _stop(fadeOut);
    } else if (before == null) {
      _asking++;
      _askAfter(silenceBeforeAsking);
    } else if (_playing case final playing?) {
      if (wanted == playing) {
        _cancelTimer();
      } else if (wanted == Ambience.tense) {
        _timer ??= Timer(tenseDelay, () {
          _timer = null;
          _play(cross);
        });
      } else {
        _play(cross);
        return;
      }
      if (lowChanged) send(playing, _level(playing), low ? lowFade : backFade);
    }
  }

  /// Silence over [fade], whatever was going on, until the next [update].
  void cut(Duration fade) {
    _wanted = null;
    _stop(fade, always: true);
  }

  void _stop(Duration fade, {bool always = false}) {
    _asking++;
    _cancelTimer();
    if (_playing != null || always) send(null, 0, fade);
    _playing = null;
  }

  void _askAfter(Duration wait) {
    _timer = Timer(wait, () async {
      _timer = null;
      final more = untilQuiet();
      if (more > Duration.zero) return _askAfter(more);
      final asking = _asking;
      final other = await otherAudioPlaying();
      if (asking == _asking && !other) _play(fadeIn);
    });
  }

  void _play(Duration fade) {
    final ambience = _playing = _wanted!;
    send(ambience, _level(ambience), fade);
  }

  double _level(Ambience a) => _low ? a.volume * lowLevel : a.volume;

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }
}
