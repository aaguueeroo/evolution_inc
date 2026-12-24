import 'dart:async';

import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/app/sound/sound_cue.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
import 'package:evolution_inc/app/sound/sound_mixer.dart';
import 'package:flutter_test/flutter_test.dart';

/// Writes down what the phone would be asked to play.
final class RecordingEngine implements SoundEngine {
  final List<String> prepared = [];
  final List<String> played = [];
  final List<(String, Duration)> stopped = [];
  final List<({String? file, double volume, Duration fade})> ambiences = [];

  /// What the phone answers about other apps, and how often it was asked.
  bool otherAudio = false;
  int asked = 0;

  String? get ambienceNow => ambiences.lastOrNull?.file;

  @override
  Future<void> prepare(SoundFile file) async => prepared.add(file.name);

  /// As the real one: a file that isn't loaded yet isn't heard.
  @override
  Future<void> play(Voice voice) async {
    if (prepared.contains(voice.file.name)) played.add(voice.file.name);
  }

  @override
  Future<void> stop(Voice voice, Duration fade) async => stopped.add((voice.file.name, fade));

  @override
  Future<void> ambience(SoundFile? file, double volume, Duration fade) async =>
      ambiences.add((file: file?.name, volume: volume, fade: fade));

  @override
  Future<bool> otherAudioPlaying() async {
    asked++;
    return otherAudio;
  }

  /// Add to it when a call or an alarm ends.
  final StreamController<void> interruptions = StreamController.broadcast();

  @override
  Stream<void> get interruptionsOver => interruptions.stream;

  @override
  Future<void> dispose() async {}
}

/// Every call fails, at once or later.
final class ThrowingEngine implements SoundEngine {
  int calls = 0;

  Future<Never> _fail() {
    calls++;
    if (calls.isEven) throw StateError('no sound at once');
    return Future.error(StateError('no sound later'));
  }

  @override
  Future<void> prepare(SoundFile file) => _fail();

  @override
  Future<void> play(Voice voice) => _fail();

  @override
  Future<void> stop(Voice voice, Duration fade) => _fail();

  @override
  Future<void> ambience(SoundFile? file, double volume, Duration fade) => _fail();

  @override
  Future<bool> otherAudioPlaying() => _fail();

  @override
  Stream<void> get interruptionsOver => throw StateError('no session');

  @override
  Future<void> dispose() => _fail();
}

/// The time a widget test pumps.
final class PumpedClock implements Clock {
  PumpedClock(this.tester);

  final WidgetTester tester;

  @override
  DateTime now() => tester.binding.clock.now();
}
