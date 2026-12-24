// When sounds meet (09 §4), in plain Dart: which of the cues that arrive
// together sound, and which stop to make room. No player and no timers; the
// time comes from outside.

import '../services.dart' show within;
import '../tick_scheduler.dart' show topSpeed;
import 'sound_cue.dart';

/// A sound playing now.
final class Voice {
  const Voice(this.cue, this.file, this.start);

  final SoundCue cue;
  final SoundFile file;
  final DateTime start;

  DateTime get end => start.add(file.length);
}

/// What to do about one burst: [stop] first, over [fade], then [play].
final class MixerDecision {
  const MixerDecision({required this.play, required this.stop, required this.fade});

  final List<Voice> play;
  final List<Voice> stop;
  final Duration fade;
}

final class SoundMixer {
  static const maxVoices = 4;

  /// After a world sound, only a more important one may follow within this.
  static const worldGap = Duration(milliseconds: 700);

  /// Below it, a world sound is dropped while a more important one sounds.
  static const yieldsBelow = 4;

  /// [SoundCue.collect] starts over at its first file after this long.
  static const climbLasts = Duration(seconds: 5);

  static const makeRoomFade = Duration(milliseconds: 60);
  static const sceneFade = Duration(milliseconds: 300);

  /// The voices still sounding, oldest first.
  final List<Voice> _voices = [];

  /// The last sound of each cue, and of the world.
  final Map<SoundCue, Voice> _last = {};
  Voice? _lastWorld;
  bool _sceneOver = false;

  /// Of all the sounds given out, the one that ends last.
  Voice? _lastToEnd;

  /// Decides on [cues], everything that happened at once.
  MixerDecision offer(List<SoundCue> cues, DateTime now, {required int speed}) {
    _voices.removeWhere((v) => !within(v.start, v.file.length, now));
    final play = <Voice>[];
    final stop = <Voice>[];
    var fade = makeRoomFade;
    final world = _worldCue(cues, now, speed);
    if (world != null && world.endsScene) {
      _sceneOver = true;
      fade = sceneFade;
      stop.addAll(_voices.where((v) => !v.cue.isHand));
      _voices.removeWhere((v) => !v.cue.isHand);
    }
    for (final cue in [...cues.where((c) => c.isHand).toSet().where((c) => _gapPassed(c, now)), ?world]) {
      final voice = Voice(cue, _file(cue, now), now);
      final victim = _makeRoom(voice.file);
      if (victim != null) stop.add(victim);
      _voices.add(voice);
      _last[cue] = voice;
      if (!cue.isHand) _lastWorld = voice;
      if (_lastToEnd == null || voice.end.isAfter(_lastToEnd!.end)) _lastToEnd = voice;
      play.add(voice);
    }
    return MixerDecision(play: play, stop: stop, fade: fade);
  }

  /// A new era: the world may sound again.
  void openScene() => _sceneOver = false;

  /// Forgets what is sounding, for the caller to stop.
  List<Voice> clear() {
    final sounding = [..._voices];
    _voices.clear();
    return sounding;
  }

  /// How long until every sound has been over for [silence]; zero if it has.
  Duration untilQuiet(DateTime now, Duration silence) {
    final last = _lastToEnd;
    if (last == null || !within(last.start, last.file.length + silence, now)) return Duration.zero;
    return last.end.add(silence).difference(now);
  }

  /// The one world sound of the burst, if it may play now.
  SoundCue? _worldCue(List<SoundCue> cues, DateTime now, int speed) {
    if (_sceneOver) return null;
    SoundCue? best;
    for (final c in cues) {
      if (c.isHand || !_gapPassed(c, now) || (speed >= topSpeed && !c.atTopSpeed)) continue;
      if (best == null || c.priority > best.priority) best = c;
    }
    if (best == null) return null;
    final priority = best.priority;
    final last = _lastWorld;
    if (last != null && within(last.start, worldGap, now) && priority <= last.cue.priority) return null;
    if (priority < yieldsBelow && _voices.any((v) => !v.cue.isHand && v.cue.priority > priority)) return null;
    return best;
  }

  bool _gapPassed(SoundCue cue, DateTime now) => !within(_last[cue]?.start, cue.gap, now);

  SoundFile _file(SoundCue cue, DateTime now) {
    final last = _last[cue];
    if (last == null || !within(last.start, climbLasts, now)) return cue.files.first;
    return cue.files[(cue.files.indexOf(last.file) + 1) % cue.files.length];
  }

  /// Leaves a free voice for [file]; returns the one that must stop, if any.
  /// A file with no free player starts over by itself: its old voice just
  /// ends.
  Voice? _makeRoom(SoundFile file) {
    final same = _voices.where((v) => v.file == file).toList();
    if (same.length >= file.players) {
      _voices.remove(same.first);
      return null;
    }
    if (_voices.length < maxVoices) return null;
    // The oldest of the lowest priority.
    final victim = _voices.reduce((a, b) => b.cue.priority < a.cue.priority ? b : a);
    _voices.remove(victim);
    return victim;
  }
}
