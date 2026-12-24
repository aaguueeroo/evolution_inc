// What makes the sounds come out (09 §9): the only file that knows the audio
// packages. Its methods may throw; the service catches, so a phone that can't
// play goes on in silence.

import 'dart:async';
import 'dart:math' as math;

// Only to ask and to listen: audioplayers owns the category (09 §9.1).
import 'package:audio_session/audio_session.dart' 
    show AVAudioSession, AVAudioSessionInterruptionType, AVAudioSessionRouteChangeReason, AndroidAudioManager;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'sound_cue.dart';
import 'sound_mixer.dart' show Voice;

abstract interface class SoundEngine {
  /// Loads an effect, so [play] starts at once.
  Future<void> prepare(SoundFile file);

  /// Plays a prepared effect; one still loading is skipped, never late.
  Future<void> play(Voice voice);

  /// Fades out [voice]; another one of the same file goes on.
  Future<void> stop(Voice voice, Duration fade);

  /// Makes [file] the only ambience, reaching [volume] over [fade] while any
  /// other goes away; null for none.
  Future<void> ambience(SoundFile? file, double volume, Duration fade);

  /// Whether another app is playing. On Android it also counts our own
  /// sounds, so ask in silence.
  Future<bool> otherAudioPlaying();

  /// The phone had stopped our players while the app stayed in front (a call
  /// or an alarm in a banner, headphones pulled out) and lets them go on.
  /// They don't by themselves, nor say that they stopped.
  Stream<void> get interruptionsOver;

  Future<void> dispose();
}

/// The engine for this device: silent where there is no sound to test (Linux)
/// or no phone (web).
SoundEngine soundEngineForPlatform() => switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.android when !kIsWeb => AudioplayersEngine(),
      _ => const SilentEngine(),
    };

/// Plays nothing: Linux, the web, and tests by default.
final class SilentEngine implements SoundEngine {
  const SilentEngine();

  @override
  Future<void> prepare(SoundFile file) async {}

  @override
  Future<void> play(Voice voice) async {}

  @override
  Future<void> stop(Voice voice, Duration fade) async {}

  @override
  Future<void> ambience(SoundFile? file, double volume, Duration fade) async {}

  @override
  Future<bool> otherAudioPlaying() async => false;

  @override
  Stream<void> get interruptionsOver => const Stream.empty();

  @override
  Future<void> dispose() async {}
}

/// iOS and Android. The traps it works around are listed in 09 §9.3.
final class AudioplayersEngine implements SoundEngine {
  /// Before any player exists. The plugin starts in a category that ignores
  /// the iPhone's silent switch and stops the player's own music; if this
  /// fails, so does every call here, and the game stays silent.
  late final Future<void> _ready = _setUp();

  final Map<SoundFile, _Effect> _effects = {};
  final Map<SoundFile, _Channel> _loops = {};

  /// The last [ambience] call: an older one still loading gives up.
  int _ambienceCall = 0;

  static Future<void> _setUp() {
    // The service logs the first failure itself.
    AudioLogger.logLevel = AudioLogLevel.none;
    // The plugin plays copies in the temporary folder; with its random folder
    // name every launch would leave another copy behind.
    AudioCache.instance = AudioCache(prefix: 'assets/audio/', cacheId: 'sounds');
    return AudioPlayer.global.setAudioContext(
      AudioContext(
        iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient, options: const {}),
        android: const AudioContextAndroid(
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
      ),
    );
  }

  @override
  Future<void> prepare(SoundFile file) async {
    await _ready;
    if (_effects.containsKey(file)) return;
    final channels = [for (var i = 0; i < file.players; i++) _Channel()];
    for (final c in channels) {
      await c.load(file, PlayerMode.lowLatency, ReleaseMode.stop);
    }
    _effects[file] = _Effect(channels);
  }

  @override
  Future<void> play(Voice voice) async => _effects[voice.file]?.play(voice);

  @override
  Future<void> stop(Voice voice, Duration fade) async => _effects[voice.file]?.stop(voice, fade);

  @override
  Future<void> ambience(SoundFile? file, double volume, Duration fade) async {
    final call = ++_ambienceCall;
    final others = [for (final MapEntry(:key, :value) in _loops.entries) if (key != file) value.fadeTo(0, fade)];
    if (file != null) others.add(_loop(file, volume, fade, call));
    await Future.wait(others);
  }

  Future<void> _loop(SoundFile file, double volume, Duration fade, int call) async {
    await _ready;
    final channel = _loops.putIfAbsent(file, _Channel.new);
    await channel.load(file, PlayerMode.mediaPlayer, ReleaseMode.loop);
    if (call != _ambienceCall) return;
    await channel.fadeTo(volume, fade);
  }

  @override
  Future<bool> otherAudioPlaying() => defaultTargetPlatform == TargetPlatform.iOS
      ? AVAudioSession().secondaryAudioShouldBeSilencedHint
      : AndroidAudioManager().isMusicActive();

  /// Only iOS stops players: on Android the game asks for no audio focus.
  /// Listening needs no session of the package's own (09 §9.1).
  @override
  Stream<void> get interruptionsOver {
    if (defaultTargetPlatform != TargetPlatform.iOS) return const Stream.empty();
    final session = AVAudioSession();
    return Stream.multi((out) {
      final heard = [
        session.interruptionNotificationStream.listen((n) {
          if (n.type == AVAudioSessionInterruptionType.ended) out.add(null);
        }),
        session.routeChangeStream.listen((r) {
          if (r.reason == AVAudioSessionRouteChangeReason.oldDeviceUnavailable) out.add(null);
        }),
      ];
      out.onCancel = () => Future.wait([for (final h in heard) h.cancel()]);
    });
  }

  @override
  Future<void> dispose() async {
    _ambienceCall++;
    final channels = [for (final e in _effects.values) ...e.channels, ..._loops.values];
    _effects.clear();
    _loops.clear();
    await Future.wait([for (final c in channels) c.dispose()]);
  }
}

/// The players of one effect, taking turns.
final class _Effect {
  _Effect(this.channels);

  final List<_Channel> channels;

  /// What each channel played last.
  late final List<Voice?> _voices = List.filled(channels.length, null);
  int _turn = 0;

  Future<void> play(Voice voice) {
    final i = _turn++ % channels.length;
    _voices[i] = voice;
    return channels[i].restart(voice.cue.volume);
  }

  /// Nothing if its channel plays a newer voice by now.
  Future<void> stop(Voice voice, Duration fade) async {
    final i = _voices.indexOf(voice);
    if (i >= 0) await channels[i].fadeTo(0, fade);
  }
}

/// One player and its volume.
final class _Channel {
  // Without its position updater, which would ask the phone for the position
  // on every frame, for ever on Android's low-latency players.
  final AudioPlayer _player = AudioPlayer()..positionUpdater = null;

  Future<void>? _loaded;
  Future<void> _restarted = Future.value();
  double _volume = 0;
  bool _playing = false;

  /// The last fade or restart: an older one still going on gives up.
  int _change = 0;

  static const _fadeStep = Duration(milliseconds: 50);
  static const _minFadeSteps = 4;

  Future<void> load(SoundFile file, PlayerMode mode, ReleaseMode release) => _loaded ??= () async {
        await _player.setPlayerMode(mode);
        await _player.setReleaseMode(release);
        await _player.setSource(AssetSource(file.name));
      }();

  /// From the beginning. The stop isn't optional: Android's low-latency
  /// players never report their end, and resuming alone would do nothing.
  /// Several in a row keep their order, and one that is no longer wanted when
  /// its turn comes stays silent.
  Future<void> restart(double volume) {
    final change = ++_change;
    _volume = volume;
    _playing = true;
    return _restarted = _restarted.catchError((_) {}).then((_) async {
      await _player.stop();
      if (change != _change) return;
      await _player.setVolume(volume);
      if (change != _change) return;
      await _player.resume();
    });
  }

  /// Goes to [volume] over [fade], starting if it was silent and pausing at 0.
  Future<void> fadeTo(double volume, Duration fade) async {
    if (!_playing && volume == 0) return;
    final change = ++_change;
    if (!_playing) {
      _playing = true;
      await _setVolume(0);
      if (change != _change) return;
      await _player.resume();
    }
    final from = _volume;
    final steps = fade == Duration.zero ? 1 : math.max(_minFadeSteps, fade.inMicroseconds ~/ _fadeStep.inMicroseconds);
    for (var i = 1; i <= steps; i++) {
      if (fade > Duration.zero) await Future<void>.delayed(fade ~/ steps);
      if (change != _change) return;
      await _setVolume(from + (volume - from) * i / steps);
    }
    if (volume > 0 || change != _change) return;
    _playing = false;
    await _player.pause();
  }

  Future<void> _setVolume(double volume) {
    _volume = volume;
    return _player.setVolume(volume);
  }

  Future<void> dispose() {
    _change++;
    return _player.dispose();
  }
}
