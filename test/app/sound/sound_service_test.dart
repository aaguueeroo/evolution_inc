import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:evolution_inc/app/app_scope.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/app/sound/sound_cue.dart';
import 'package:evolution_inc/app/sound/sound_service.dart';
import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/ui/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../ui/test_app.dart';
import 'recording_engine.dart';

const _basin = RegionId('brimming_basin');
const _winter = EventId('long_winter');
const _world = EventTargetRef.world();

/// [s] with only these events on.
Snapshot _withEvents(Snapshot s, List<EventView> events) => Snapshot(
  tick: s.tick,
  epoch: s.epoch,
  ticksPerEpoch: s.ticksPerEpoch,
  epochsPerEra: s.epochsPerEra,
  status: s.status,
  difficulty: s.difficulty,
  stage: s.stage,
  outcome: s.outcome,
  ep: s.ep,
  epIncome: s.epIncome,
  globalClimate: s.globalClimate,
  regions: s.regions,
  routes: s.routes,
  species: s.species,
  genes: s.genes,
  offer: s.offer,
  pickups: s.pickups,
  society: s.society,
  stageProgress: s.stageProgress,
  events: events,
  startRegions: s.startRegions,
  log: s.log,
  contentVersion: s.contentVersion,
  seed: s.seed,
);

EventView _event(EventId id, EventPhase phase) =>
    EventView(instance: 1, event: id, target: _world, phase: phase, startEpoch: 0, endEpoch: 2);

/// Every kind of event, with its cue: null is silence on purpose, or a card.
const _cues = <(SimEvent, SoundCue?)>[
  (LifePlaced(_basin, 10), SoundCue.settled),
  (EpochStarted(2), null),
  (PopulationChanged(_basin, SpeciesId.player, 1, 2, []), null),
  (RegionSettled(_basin, SpeciesId.player, firstTimeForPlayer: true), SoundCue.settled),
  (RegionSettled(_basin, SpeciesId.player, firstTimeForPlayer: false), null),
  (RegionSettled(_basin, SpeciesId('hunter'), firstTimeForPlayer: false), null),
  (RegionLost(_basin, SpeciesId.player, []), SoundCue.lost),
  (RegionLost(_basin, SpeciesId('hunter'), []), null),
  (GeneRevealed(GeneId('g')), null),
  (GeneDevelopmentStarted(GeneId('g'), 1, 1, ProgressSource.bought), SoundCue.develop),
  (GeneDeveloped(SpeciesId.player, 'g', ProgressSource.bought), SoundCue.geneReady),
  (GeneDeveloped(SpeciesId('hunter'), 't', ProgressSource.adaptation), null),
  (GeneDropStarted(GeneId('g'), 1), SoundCue.drop),
  (GeneDropped(GeneId('g')), null),
  (OfferMade(GeneId('g'), DrawbackId('d'), 1), null),
  (OfferResolved(GeneId('g'), OfferResult.expired), null),
  (EpBonus(1, EpBonusReason.stage, ''), null),
  (PickupAppeared(1, _basin, PickupKind.naturalSelection, 1, 9), SoundCue.bonusAppears),
  (PickupCollected(1, _basin, PickupKind.newRegion, 1, auto: true), null),
  (PickupExpired(1, _basin, PickupKind.naturalSelection, 1), null),
  (EventWarned(1, EventId('drought'), EventTargetRef.region(_basin), 3), SoundCue.warningNear),
  (EventWarned(1, _winter, _world, 3), null),
  (EventStarted(1, _winter, _world), SoundCue.cold),
  (EventStarted(1, EventId('warm_pulse'), _world), SoundCue.heat),
  (EventStarted(1, EventId('eruption'), _world), SoundCue.impact),
  (EventStarted(1, EventId('burning_hail'), _world), SoundCue.impact),
  (EventStarted(1, EventId('land_bridge'), _world), SoundCue.shift),
  (EventStarted(1, EventId('mineral_bloom'), _world), SoundCue.bonusAppears),
  (EventStarted(1, EventId('drought'), _world), null),
  (EventStarted(1, EventId('blight'), _world), null),
  (EventEnded(1, _winter, _world), null),
  (RivalWarned(RivalId('r'), 3), null),
  (RivalArrived(RivalId('r'), _basin), SoundCue.rivalLands),
  (RivalEvolved(RivalId('r'), TraitId('t'), 1, ProgressSource.adaptation), null),
  (StageReached(Stage.complexLife), SoundCue.stage),
  (StageReached(Stage.society), SoundCue.stage),
  (StageReached(Stage.civilization), null),
  (CivilizationReached(1), null),
  (SpeciesExtinct(SpeciesId.player), null),
  (CommandRejected(EndRun(), RejectionReason.notRunning), SoundCue.refused),
  (RunEnded(RunOutcome.extinct, Tier.survivor, 0), SoundCue.extinction),
  (RunEnded(RunOutcome.eraEnd, Tier.survivor, 0), SoundCue.eraEnd),
  (RunEnded(RunOutcome.endedByPlayer, Tier.survivor, 0), SoundCue.eraEnd),
];

void main() {
  late RecordingEngine engine;
  late AppServices s;

  /// The services with their sound on, in [tester]'s time.
  Future<void> boot(WidgetTester tester, {AppSettings settings = const AppSettings()}) async {
    engine = RecordingEngine();
    s = testServices(settings: settings, clock: PumpedClock(tester), soundEngine: engine);
    s.sound.start();
    addTearDown(s.sound.dispose);
    await tester.pump();
  }

  /// A Water run just placed, paused.
  void place() => s.controller
    ..newRun(const OriginId('water'), Difficulty.gentle)
    ..submit(const PlaceLife(_basin));

  /// The same, once its ambience plays at full level.
  Future<void> play(WidgetTester tester) async {
    place();
    s.controller.play();
    await tester.pump(const Duration(seconds: 10));
  }

  void events(List<EventView> events) => s.controller.snapshot.value = _withEvents(s.controller.snapshot.value!, events);

  group('events', () {
    test('every event has its cue, or its silence on purpose', () {
      for (final (event, cue) in _cues) {
        expect(cueOf(event), cue, reason: jsonEncode(event.toJson()));
      }
      // The map of what starts knows every event of the content.
      expect(eventStartCues.keys.toSet(), {for (final e in testContent.events) e.id.value});
    });

    testWidgets('one publish is one burst: only its most important sound plays', (tester) async {
      await boot(tester);
      await play(tester);
      engine.played.clear();
      s.controller.debugPublish(const [
        GeneDeveloped(SpeciesId.player, 'g', ProgressSource.bought),
        EventStarted(1, _winter, _world),
        RegionLost(_basin, SpeciesId.player, []),
      ]);
      await tester.pump();
      expect(engine.played, ['event_cold.m4a']);
    });

    testWidgets('a bonus sounds when the player collects it, not when the game does it for them', (tester) async {
      await boot(tester, settings: const AppSettings(collectPickups: true));
      await play(tester);
      const collected = 'bonus_collect_1.m4a';
      final c = s.controller;
      final taken = <PickupCollected>[];
      final sub = c.events.listen((e) => e is PickupCollected ? taken.add(e) : null);
      addTearDown(sub.cancel);
      for (var i = 0; i < 4 * c.snapshot.value!.ticksPerEpoch && !taken.any((e) => !e.auto); i++) {
        c.advance(1);
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(taken.where((e) => !e.auto), isNotEmpty, reason: 'the game collected one');
      expect(engine.played, isNot(contains(collected)));

      while (c.snapshot.value!.pickups.isEmpty) {
        c.advance(1);
      }
      c.submit(CollectPickup(c.snapshot.value!.pickups.first.id));
      await tester.pump();
      expect(engine.played, contains(collected));
    });

    testWidgets('a card sounds when it shows, and keeps the ambience low until it closes', (tester) async {
      await boot(tester);
      await play(tester);
      engine.played.clear();
      s.controller.debugPublish(const [EventWarned(1, _winter, _world, 3)]);
      await tester.pump();
      expect(engine.played, isEmpty, reason: 'its card may wait in the queue');
      final closed = s.sound.card(SoundCue.warning, () => Future.delayed(const Duration(seconds: 2), () => 7));
      expect(engine.played, ['warning.m4a']);
      expect(engine.ambiences.last, (file: 'ambient_calm.m4a', volume: 0.125, fade: const Duration(milliseconds: 400)));
      await tester.pump(const Duration(seconds: 2));
      expect(await closed, 7);
      expect(engine.ambiences.last, (file: 'ambient_calm.m4a', volume: 0.25, fade: const Duration(milliseconds: 800)));
    });

    testWidgets('with a screen reader the hand clicks no more, and speech has the room', (tester) async {
      await boot(tester);
      await play(tester);
      engine.played.clear();
      s.sound.screenReader = true;
      expect(engine.ambienceNow, isNull);
      s.sound
        ..ui(SoundCue.tap)
        ..ui(SoundCue.open)
        ..ui(SoundCue.refused);
      s.controller.debugPublish(const [EventStarted(1, _winter, _world)]);
      await tester.pump();
      expect(engine.played, ['ui_refused.wav', 'event_cold.m4a']);
    });
  });

  group('ambience', () {
    testWidgets('comes in with the era, after its first sound; leaves with it', (tester) async {
      await boot(tester);
      s.controller.newRun(const OriginId('water'), Difficulty.gentle);
      await tester.pump(const Duration(seconds: 5));
      expect(engine.asked, 0, reason: 'none in setup');
      s.controller.submit(const PlaceLife(_basin));
      await tester.pump();
      expect(engine.played, ['region_settled.m4a']);
      await tester.pump(const Duration(milliseconds: 1900));
      expect(engine.asked, 0, reason: 'our own sound would look like music');
      await tester.pump(const Duration(milliseconds: 200));
      expect(engine.ambiences, [(file: 'ambient_calm.m4a', volume: 0.125, fade: const Duration(seconds: 3))], reason: 'paused');
      s.controller.play();
      expect(engine.ambiences.last.volume, 0.25);
      s.controller.close();
      expect(engine.ambiences.last, (file: null, volume: 0.0, fade: const Duration(seconds: 2)));
    });

    testWidgets('is tense while a world-wide event lasts', (tester) async {
      await boot(tester);
      await play(tester);
      events([_event(_winter, EventPhase.warned)]);
      await tester.pump(const Duration(seconds: 2));
      expect(engine.ambienceNow, 'ambient_calm.m4a', reason: 'only warned');
      events([_event(_winter, EventPhase.active)]);
      expect(engine.ambienceNow, 'ambient_calm.m4a', reason: 'the frost sounds first');
      await tester.pump(const Duration(seconds: 1));
      expect(engine.ambiences.last, (file: 'ambient_tense.m4a', volume: 0.28, fade: const Duration(seconds: 4)));
      events([_event(const EventId('drought'), EventPhase.active)]);
      expect(engine.ambiences.last, (file: 'ambient_calm.m4a', volume: 0.25, fade: const Duration(seconds: 4)));
    });

    testWidgets('a saved era opened in a winter starts tense', (tester) async {
      await boot(tester);
      place();
      final sim = s.controller.simulation!;
      s.controller
        ..close()
        ..resume(sim, const OriginId('water'));
      events([_event(_winter, EventPhase.active)]);
      await tester.pump(const Duration(seconds: 3));
      expect(engine.ambiences.where((a) => a.file != null).map((a) => a.file), ['ambient_tense.m4a']);
    });

    testWidgets('gives way to the player\'s own music, asking again each time they come back', (tester) async {
      await boot(tester);
      engine.otherAudio = true;
      await play(tester);
      expect(engine.asked, 1);
      expect(engine.ambienceNow, isNull);
      s.sound.ui(SoundCue.tap);
      expect(engine.played.last, 'ui_tap.wav', reason: 'effects still play over it');

      engine.otherAudio = false;
      s.sound.onLifecycle(AppLifecycleState.inactive);
      s.sound.onLifecycle(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(engine.asked, 2);
      expect(engine.ambienceNow, 'ambient_calm.m4a');
    });

    testWidgets('in the background everything stops at once, and nothing starts', (tester) async {
      await boot(tester);
      await play(tester);
      s.controller.debugPublish(const [EventStarted(1, _winter, _world)]);
      await tester.pump();
      s.sound.onLifecycle(AppLifecycleState.inactive);
      expect(engine.stopped, [('event_cold.m4a', Duration.zero)]);
      expect(engine.ambiences.last, (file: null, volume: 0.0, fade: Duration.zero));
      final played = engine.played.length;
      s.controller.debugPublish(const [EventStarted(1, EventId('eruption'), _world)]);
      await tester.pump(const Duration(minutes: 1));
      expect(engine.played, hasLength(played));
      expect(engine.ambienceNow, isNull);
      s.sound.onLifecycle(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(engine.ambiences.last, (file: 'ambient_calm.m4a', volume: 0.25, fade: const Duration(seconds: 3)));
    });

    testWidgets('returns after a call or an alarm that never took the app from the front', (tester) async {
      await boot(tester);
      await play(tester);
      final asked = engine.asked;
      engine.interruptions.add(null);
      await tester.pump();
      expect(engine.ambiences.last, (file: null, volume: 0.0, fade: Duration.zero), reason: 'the phone had stopped it without a word');
      await tester.pump(const Duration(seconds: 1));
      expect(engine.asked, asked + 1);
      expect(engine.ambiences.last, (file: 'ambient_calm.m4a', volume: 0.25, fade: const Duration(seconds: 3)));

      s.sound.onLifecycle(AppLifecycleState.inactive);
      engine.interruptions.add(null);
      await tester.pump(const Duration(seconds: 5));
      expect(engine.ambienceNow, isNull, reason: 'it ended in the background');
    });

    testWidgets('the end of the era silences it fast, and the next era has its sounds back', (tester) async {
      await boot(tester);
      await play(tester);
      s.controller.submit(const EndRun());
      await tester.pump();
      expect(engine.ambiences.last, (file: null, volume: 0.0, fade: const Duration(milliseconds: 300)));
      expect(engine.played.last, 'era_end.m4a');
      s.controller.close();
      await tester.pump(const Duration(seconds: 10));
      await play(tester);
      expect(engine.played.last, 'region_settled.m4a');
      expect(engine.ambienceNow, 'ambient_calm.m4a');
    });
  });

  group('setting', () {
    testWidgets('off, no player is ever created', (tester) async {
      await boot(tester, settings: const AppSettings(sound: false));
      await play(tester);
      s.sound.ui(SoundCue.tap);
      expect(engine.prepared, isEmpty);
      expect(engine.played, isEmpty);
      expect(engine.ambiences.where((a) => a.file != null), isEmpty);
    });

    testWidgets('switching off silences all; on, a tap proves it and ambience returns', (tester) async {
      await boot(tester);
      await play(tester);
      s.controller.debugPublish(const [EventStarted(1, _winter, _world)]);
      await tester.pump();
      await s.settings.update((v) => v.copyWith(sound: false));
      expect(engine.stopped, [('event_cold.m4a', const Duration(milliseconds: 150))]);
      expect(engine.ambiences.last, (file: null, volume: 0.0, fade: const Duration(milliseconds: 150)));
      engine.played.clear();
      await s.settings.update((v) => v.copyWith(sound: true));
      await tester.pump();
      expect(engine.played, ['ui_tap.wav']);
      await tester.pump(const Duration(seconds: 5));
      expect(engine.ambienceNow, 'ambient_calm.m4a');
    });

    testWidgets('the sounds of the hand load at launch, the rest with the first era, once each', (tester) async {
      await boot(tester);
      expect(engine.prepared, unorderedEquals(['ui_tap.wav', 'ui_select.wav', 'ui_open.wav', 'ui_close.wav', 'ui_refused.wav']));
      await play(tester);
      expect(engine.prepared.toSet(), {for (final c in SoundCue.values) for (final f in c.files) f.name});
      expect(engine.prepared.toSet(), hasLength(engine.prepared.length));
    });
  });

  testWidgets('the app starts it, and tells it when it leaves the front and about a screen reader', (tester) async {
    engine = RecordingEngine();
    s = testServices(clock: PumpedClock(tester), soundEngine: engine);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    addTearDown(() => tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed));
    await tester.pumpWidget(EvolutionIncApp(services: s));
    expect(engine.prepared, isNotEmpty);
    await play(tester);
    expect(engine.ambienceNow, isNotNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(engine.ambienceNow, isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(engine.ambienceNow, isNotNull);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(accessibleNavigation: true);
    expect(engine.ambienceNow, isNull);
  });

  testWidgets('an engine that always fails never reaches the game', (tester) async {
    final broken = ThrowingEngine();
    s = testServices(clock: PumpedClock(tester), soundEngine: broken);
    s.sound.start();
    addTearDown(s.sound.dispose);
    await play(tester);
    s.sound.ui(SoundCue.tap);
    expect(await s.sound.card(SoundCue.warning, () async => 7), 7);
    await s.settings.update((v) => v.copyWith(sound: false));
    await s.settings.update((v) => v.copyWith(sound: true));
    s.controller.submit(const EndRun());
    await tester.pump(const Duration(seconds: 5));
    expect(broken.calls, greaterThan(10));
    expect(tester.takeException(), isNull);
  });

  group('vibration', () {
    late List<String> felt;

    Future<void> bootFelt(WidgetTester tester, {AppSettings settings = const AppSettings()}) async {
      felt = [];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method.startsWith('HapticFeedback')) felt.add('${call.arguments ?? 'vibrate'}'.split('.').last);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await boot(tester, settings: settings);
      await play(tester);
      felt.clear();
    }

    Future<void> publish(WidgetTester tester, List<SimEvent> events, [Duration after = Duration.zero]) async {
      s.controller.debugPublish(events);
      await tester.pump(after);
    }

    testWidgets('the world waits 1 s between vibrations unless it is stronger; the hand never waits', (tester) async {
      await bootFelt(tester);
      const ready = GeneDeveloped(SpeciesId.player, 'g', ProgressSource.bought);
      const eruption = EventStarted(1, EventId('eruption'), _world);
      await publish(tester, const [ready, RegionLost(_basin, SpeciesId.player, [])], const Duration(milliseconds: 500));
      expect(felt, ['lightImpact'], reason: 'one burst, one vibration');
      await publish(tester, const [ready], const Duration(milliseconds: 100));
      expect(felt, ['lightImpact']);
      await publish(tester, const [eruption], const Duration(milliseconds: 100));
      expect(felt, ['lightImpact', 'mediumImpact']);
      s.sound.ui(SoundCue.refused);
      await tester.pump();
      expect(felt, ['lightImpact', 'mediumImpact', 'vibrate']);
      await tester.pump(const Duration(seconds: 1));
      await publish(tester, const [ready]);
      expect(felt.last, 'lightImpact');
    });

    testWidgets('it does not need the sounds, and has its own switch', (tester) async {
      await bootFelt(tester, settings: const AppSettings(sound: false));
      await publish(tester, const [EventStarted(1, EventId('eruption'), _world)], const Duration(seconds: 2));
      expect(felt, ['mediumImpact']);
      await s.settings.update((v) => v.copyWith(haptics: false));
      await publish(tester, const [EventStarted(1, EventId('eruption'), _world)]);
      expect(felt, ['mediumImpact']);
    });
  });

  test('every sound is in the bundle and lasts what its cue says', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final files = {for (final c in SoundCue.values) ...c.files, for (final a in Ambience.values) a.file};
    for (final f in files) {
      final data = await rootBundle.load('assets/audio/${f.name}');
      expect((_seconds(data) - f.milliseconds / 1000).abs(), lessThan(0.05), reason: f.name);
    }
    final shipped = Directory('assets/audio').listSync().whereType<File>().map((f) => f.uri.pathSegments.last).toSet();
    expect({for (final f in files) f.name}, shipped, reason: 'and none is left over');
  });
}

/// The length of a WAV (its data at 44.1 kHz, 16 bits, mono) or of an MP4 (its
/// movie header).
double _seconds(ByteData data) {
  final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final text = latin1.decode(bytes);
  if (text.startsWith('RIFF')) return data.getUint32(text.indexOf('data') + 4, Endian.little) / 2 / 44100;
  final header = text.indexOf('mvhd') + 4;
  return data.getUint32(header + 16) / data.getUint32(header + 12);
}
