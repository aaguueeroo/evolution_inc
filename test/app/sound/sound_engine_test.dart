import 'dart:io';

import 'package:evolution_inc/app/sound/sound_cue.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
import 'package:evolution_inc/app/sound/sound_mixer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// What the audio plugin is asked, in order: there is no phone here, so this
/// is what keeps 09 §9.3 true when the package changes.
void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const global = MethodChannel('xyz.luan/audioplayers.global');
  const players = MethodChannel('xyz.luan/audioplayers');
  const paths = MethodChannel('plugins.flutter.io/path_provider');

  late List<MethodCall> calls;
  final events = <String, _Player>{};
  late Directory temp;

  List<String> names(Iterable<MethodCall> calls) => [for (final c in calls) c.method];
  Object? arg(MethodCall c, String name) => (c.arguments as Map)[name];
  Voice voice(SoundCue cue) => Voice(cue, cue.files.first, DateTime(2026));

  setUp(() async {
    calls = [];
    temp = await Directory.systemTemp.createTemp('sound');
    messenger.setMockMethodCallHandler(paths, (_) async => temp.path);
    messenger.setMockMethodCallHandler(global, (call) async {
      calls.add(call);
      return 1;
    });
    messenger.setMockMethodCallHandler(players, (call) async {
      calls.add(call);
      final id = arg(call, 'playerId')! as String;
      if (call.method == 'create') messenger.setMockStreamHandler(EventChannel('xyz.luan/audioplayers/events/$id'), events[id] = _Player());
      if (call.method == 'setSourceUrl') events[id]!.sink.success({'event': 'audio.onPrepared', 'value': true});
      return 1;
    });
  });

  tearDown(() => temp.delete(recursive: true));

  test('mixes with other audio before any player exists, then plays from the start every time', () async {
    final engine = AudioplayersEngine();
    await engine.prepare(SoundCue.tap.files.first);
    final context = calls.firstWhere((c) => c.method == 'setAudioContext');
    expect(calls.indexOf(context), lessThan(names(calls).indexOf('create')));
    // The test platform is Android: no audio focus, or the music would stop.
    expect(arg(context, 'audioFocus'), 0);
    expect({for (final c in calls.where((c) => c.method == 'setPlayerMode')) arg(c, 'playerMode')}, {'PlayerMode.lowLatency'});
    expect({for (final c in calls.where((c) => c.method == 'setSourceUrl')) arg(c, 'url')}, {'${temp.path}/sounds/ui_tap.wav'},
        reason: 'the same copy at every launch, or they would pile up');

    calls.clear();
    final first = voice(SoundCue.tap);
    await engine.play(first);
    await engine.play(voice(SoundCue.tap));
    expect(names(calls), ['stop', 'setVolume', 'resume', 'stop', 'setVolume', 'resume']);
    expect({for (final c in calls) arg(c, 'playerId')}, hasLength(2), reason: 'two players take turns');

    final firstPlayer = arg(calls.first, 'playerId');
    calls.clear();
    await engine.stop(first, Duration.zero);
    expect({for (final c in calls) arg(c, 'playerId')}, {firstPlayer}, reason: 'the other one goes on');
    expect(names(calls).last, 'pause');

    calls.clear();
    await engine.play(voice(SoundCue.stage));
    expect(calls, isEmpty, reason: 'not loaded yet: skipped, never late');
  });

  test('on the iPhone, in the category that the silent switch mutes and other apps play over', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    await AudioplayersEngine().prepare(SoundCue.tap.files.first);
    final context = calls.firstWhere((c) => c.method == 'setAudioContext');
    expect(arg(context, 'category'), 'ambient');
    expect(arg(context, 'options'), isEmpty);
  });

  test('a sound cut while it is still starting never plays', () async {
    final engine = AudioplayersEngine();
    await engine.prepare(SoundCue.tap.files.first);
    calls.clear();
    final cut = voice(SoundCue.tap);
    final playing = engine.play(cut);
    await engine.stop(cut, Duration.zero);
    await playing;
    expect(names(calls), isNot(contains('resume')));
    expect(arg(calls.lastWhere((c) => c.method == 'setVolume'), 'volume'), 0);
  });

  test('ambience fades in, crosses to the other, and goes away paused', () async {
    final engine = AudioplayersEngine();
    const fade = Duration(milliseconds: 40);
    final calm = Ambience.calm.file;
    await engine.ambience(calm, 0.25, fade);
    expect({for (final c in calls.where((c) => c.method == 'setReleaseMode')) arg(c, 'releaseMode')}, {'ReleaseMode.loop'});
    final volumes = [for (final c in calls.where((c) => c.method == 'setVolume')) arg(c, 'volume')! as double];
    expect((volumes.first, volumes.last), (0, 0.25));
    expect(volumes, [...volumes]..sort());

    calls.clear();
    await engine.ambience(Ambience.tense.file, 0.28, fade);
    expect(names(calls).where((n) => n == 'pause' || n == 'resume'), unorderedEquals(['pause', 'resume']));

    // A newer order wins over a fade still going on.
    calls.clear();
    final slow = engine.ambience(calm, 0.25, const Duration(milliseconds: 400));
    while (calls.where((c) => c.method == 'setVolume').length < 3) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await engine.ambience(null, 0, Duration.zero);
    await slow;
    expect(names(calls).where((n) => n == 'resume' || n == 'pause').last, 'pause');
    expect(arg(calls.lastWhere((c) => c.method == 'setVolume'), 'volume'), 0);
  });
}

/// The events of one player.
final class _Player extends MockStreamHandler {
  late MockStreamHandlerEventSink sink;

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) => sink = events;

  @override
  void onCancel(Object? arguments) {}
}
