import 'dart:io';

import 'package:evolution_inc/app/sound/sound_cue.dart';
import 'package:evolution_inc/app/sound/sound_engine.dart';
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
    final tap = SoundCue.tap.files.first;
    await engine.prepare(tap);
    final context = calls.firstWhere((c) => c.method == 'setAudioContext');
    expect(calls.indexOf(context), lessThan(names(calls).indexOf('create')));
    // The test platform is Android: no audio focus, or the music would stop.
    expect(arg(context, 'audioFocus'), 0);
    expect({for (final c in calls.where((c) => c.method == 'setPlayerMode')) arg(c, 'playerMode')}, {'PlayerMode.lowLatency'});
    expect({for (final c in calls.where((c) => c.method == 'setSourceUrl')) arg(c, 'url')}, {'${temp.path}/sounds/ui_tap.wav'},
        reason: 'the same copy at every launch, or they would pile up');

    calls.clear();
    await engine.play(tap, 0.4);
    await engine.play(tap, 0.4);
    expect(names(calls), ['stop', 'setVolume', 'resume', 'stop', 'setVolume', 'resume']);
    expect({for (final c in calls) arg(c, 'playerId')}, hasLength(2), reason: 'two players take turns');

    calls.clear();
    await engine.play(SoundCue.stage.files.first, 1);
    expect(calls, isEmpty, reason: 'not loaded yet: skipped, never late');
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
    final slow = engine.ambience(calm, 0.25, const Duration(seconds: 1));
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
