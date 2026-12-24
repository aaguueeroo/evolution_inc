import 'package:evolution_inc/app/services.dart';
import 'package:evolution_inc/app/sound/sound_cue.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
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

  @override
  Future<void> play(SoundFile file, double volume) async => played.add(file.name);

  @override
  Future<void> stop(SoundFile file, Duration fade) async => stopped.add((file.name, fade));

  @override
  Future<void> ambience(SoundFile? file, double volume, Duration fade) async =>
      ambiences.add((file: file?.name, volume: volume, fade: fade));

  @override
  Future<bool> otherAudioPlaying() async {
    asked++;
    return otherAudio;
  }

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
  Future<void> play(SoundFile file, double volume) => _fail();

  @override
  Future<void> stop(SoundFile file, Duration fade) => _fail();

  @override
  Future<void> ambience(SoundFile? file, double volume, Duration fade) => _fail();

  @override
  Future<bool> otherAudioPlaying() => _fail();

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
