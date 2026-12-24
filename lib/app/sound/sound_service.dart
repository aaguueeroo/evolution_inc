// Turns the game into sound (09): the sim's events, what the widgets report,
// the era's ambience, the setting and the app's lifecycle. The game never
// waits for a sound, and a failing engine never reaches it.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;

import '../../sim/sim.dart';
import '../game_controller.dart';
import '../haptics.dart';
import '../services.dart';
import '../settings.dart';
import 'sound_ambience.dart';
import 'sound_cue.dart';
import 'sound_engine.dart';
import 'sound_mixer.dart';

/// How each event of the content sounds when it starts; null on purpose: its
/// warning sounded an epoch before (09 §2.5). A test keeps it complete.
@visibleForTesting
const Map<String, SoundCue?> eventStartCues = {
  'long_winter': SoundCue.cold,
  'warm_pulse': SoundCue.heat,
  'land_bridge': SoundCue.shift,
  'great_flood': SoundCue.shift,
  'uplift': SoundCue.shift,
  'eruption': SoundCue.impact,
  'burning_hail': SoundCue.impact,
  'mineral_bloom': SoundCue.bonusAppears,
  'drought': null,
  'blight': null,
};

/// The sound of a simulation event, or null for what stays silent on purpose
/// (09 §2.5) or sounds with its card ([SoundService.card]).
@visibleForTesting
SoundCue? cueOf(SimEvent e) => switch (e) {
      LifePlaced() => SoundCue.settled,
      RegionSettled(:final species, :final firstTimeForPlayer) =>
        species == SpeciesId.player && firstTimeForPlayer ? SoundCue.settled : null,
      RegionLost(:final species) => species == SpeciesId.player ? SoundCue.lost : null,
      GeneDevelopmentStarted() => SoundCue.develop,
      GeneDeveloped(:final species) => species == SpeciesId.player ? SoundCue.geneReady : null,
      GeneDropStarted() => SoundCue.drop,
      PickupAppeared() => SoundCue.bonusAppears,
      PickupCollected(:final auto) => auto ? null : SoundCue.collect,
      // Without a region it gets a card.
      EventWarned(:final target) => target.region == null ? null : SoundCue.warningNear,
      EventStarted(:final event) => eventStartCues[event.value],
      RivalArrived() => SoundCue.rivalLands,
      // The Civilization card has its own.
      StageReached(:final stage) => switch (stage) {
          Stage.complexLife || Stage.society => SoundCue.stage,
          _ => null,
        },
      CommandRejected() => SoundCue.refused,
      RunEnded(:final outcome) => outcome == RunOutcome.extinct ? SoundCue.extinction : SoundCue.eraEnd,
      // Cards.
      OfferMade() || RivalWarned() || CivilizationReached() => null,
      // Silent.
      EpochStarted() ||
      PopulationChanged() ||
      GeneRevealed() ||
      GeneDropped() ||
      OfferResolved() ||
      EpBonus() ||
      PickupExpired() ||
      EventEnded() ||
      ConditionsChanged() ||
      RouteChanged() ||
      RivalEvolved() ||
      SocietyStateChanged() ||
      SpeciesExtinct() =>
        null,
    };

/// The ambience of an era: tense while a world-wide event lasts.
Ambience _ambienceOf(Snapshot s) => s.events.any((e) =>
        e.phase == EventPhase.active &&
        switch (eventStartCues[e.event.value]) { SoundCue.cold || SoundCue.heat => true, _ => false })
    ? Ambience.tense
    : Ambience.calm;

final class SoundService {
  SoundService({
    required this.engine,
    required this.controller,
    required this.settings,
    required this.clock,
    required this.haptics,
  });

  final SoundEngine engine;
  final GameController controller;
  final SettingsController settings;
  final Clock clock;
  final HapticsService haptics;

  static const _settingOffFade = Duration(milliseconds: 150);
  static const _leaveEraFade = Duration(seconds: 2);

  final SoundMixer _mixer = SoundMixer();
  late final AmbienceDirector _ambience = AmbienceDirector(
    send: (ambience, volume, fade) => _safely(() => engine.ambience(ambience?.file, volume, fade)),
    otherAudioPlaying: _otherAudioPlaying,
    untilQuiet: () => _mixer.untilQuiet(clock.now(), AmbienceDirector.silenceBeforeAsking),
  );

  StreamSubscription<SimEvent>? _events;
  StreamSubscription<void>? _interruptions;
  final List<SoundCue> _burst = [];
  int _openCards = 0;
  bool _front = true;
  bool _screenReader = false;
  bool _failed = false;

  /// The setting and the era as last heard, to notice when they change.
  bool _soundOn = false;
  RunStatus? _status;

  final Set<SoundFile> _prepared = {};
  Future<void> _preparing = Future.value();

  bool get _started => _events != null;

  /// Starts listening. Call it after the first frame, so loading never delays
  /// it.
  void start() {
    if (_started) return;
    _events = controller.events.listen(_onEvent);
    controller.snapshot.addListener(_onSnapshot);
    controller.clock.addListener(_updateAmbience);
    settings.addListener(_onSettings);
    _safely(() async => _interruptions = engine.interruptionsOver.listen((_) => _startOver()));
    _soundOn = settings.value.sound;
    _prepare(all: false);
    _onSnapshot();
  }

  /// Everything stops; [start] works again after it.
  void dispose() {
    if (_started) {
      _events!.cancel();
      _events = null;
      _interruptions?.cancel();
      controller.snapshot.removeListener(_onSnapshot);
      controller.clock.removeListener(_updateAmbience);
      settings.removeListener(_onSettings);
    }
    _ambience.cut(Duration.zero);
    _mixer.clear();
    _prepared.clear();
    _status = null;
    _safely(engine.dispose);
  }

  /// A sound of the player's own hand that only the widget knows about; the
  /// rest (develop, drop, collect, a rejected command) come from the
  /// simulation, so a button that submits a command stays silent here.
  ///
  /// Call sites still to add (09 §2.1):
  /// - [SoundCue.tap]: any button, chip, tab, switch or speed segment with no
  ///   sound of its own; a gene node; declining an offer. Best inside the
  ///   shared components (`widgets/buttons.dart`, the settings' chips and
  ///   switches, the speed control), never screen by screen.
  /// - [SoundCue.select]: a land is selected, instead of [SoundCue.open] for
  ///   its panel.
  /// - [SoundCue.open]: Genes, World, Species or the menu opens.
  /// - [SoundCue.close]: any panel, Genes or the menu closes by the player's
  ///   hand; not when the game closes it.
  /// - [SoundCue.refused]: a land that can't be the start is tapped (where the
  ///   map shakes); its vibration comes with it.
  ///
  /// `haptic()` calls to remove then: the simulation's own sounds vibrate too,
  /// so today these come twice.
  /// - `game_screen.dart`: under `GeneDeveloped`, `CommandRejected` and
  ///   `StageReached`.
  /// - `gene_sheet.dart`: after developing and after dropping a gene.
  void ui(SoundCue cue) {
    assert(cue.isHand, '$cue belongs to the world');
    _feel(cue);
    _play([cue]);
  }

  /// Shows a card with its sound and its vibration, and keeps the ambience low
  /// until [show] completes.
  ///
  /// Call sites still to add, around the call that shows each card when its
  /// turn in the queue comes (09 §6): [SoundCue.warning] (events without a
  /// region), [SoundCue.rival], [SoundCue.offer], [SoundCue.civilization].
  /// They replace the `haptic()` calls next to them; the calls that [ui] lists
  /// are to be removed too.
  Future<T> card<T>(SoundCue cue, Future<T> Function() show) async {
    assert(!cue.isHand, '$cue belongs to the hand');
    _feel(cue);
    _play([cue]);
    _openCards++;
    _updateAmbience();
    try {
      return await show();
    } finally {
      _openCards--;
      _updateAmbience();
    }
  }

  /// Out of the foreground everything stops at once; back, ambience returns.
  void onLifecycle(AppLifecycleState state) {
    final front = state == AppLifecycleState.resumed;
    if (front == _front) return;
    _front = front;
    if (!front) _silence(Duration.zero);
    _updateAmbience();
  }

  /// Like leaving and coming back: what plays now is forgotten, and ambience
  /// asks again before it returns.
  void _startOver() {
    _silence(Duration.zero);
    _updateAmbience();
  }

  /// VoiceOver or TalkBack is running: its speech needs the room.
  set screenReader(bool on) {
    if (on == _screenReader) return;
    _screenReader = on;
    _updateAmbience();
  }

  void _onEvent(SimEvent e) {
    final cue = cueOf(e);
    // Automatic collection taps for the player, who did nothing.
    if (cue == null || (cue == SoundCue.collect && !controller.answeringPlayer)) return;
    _feel(cue);
    // Events come one by one; what arrives in one publish is one burst.
    if (_burst.isEmpty) scheduleMicrotask(_playBurst);
    _burst.add(cue);
  }

  void _playBurst() {
    final burst = [..._burst];
    _burst.clear();
    if (_started) _play(burst);
  }

  /// The vibration of [cue]: it doesn't depend on whether the sound plays.
  void _feel(SoundCue cue) {
    final kind = cue.haptic;
    if (kind != null) cue.isHand ? haptics.hand(kind) : haptics.world(kind);
  }

  void _play(List<SoundCue> cues) {
    if (!settings.value.sound || !_front) return;
    final audible = [for (final c in cues) if (!(_screenReader && c.readerSpeaks)) c];
    final decision = _mixer.offer(audible, clock.now(), speed: controller.clock.value.speed);
    for (final v in decision.stop) {
      _safely(() => engine.stop(v, decision.fade));
    }
    for (final v in decision.play) {
      _safely(() => engine.play(v));
    }
  }

  void _onSnapshot() {
    final status = controller.snapshot.value?.status;
    if (status != _status) {
      _status = status;
      if (status != null) _prepare(all: true);
      if (status == RunStatus.running) _mixer.openScene();
    }
    _updateAmbience();
  }

  void _onSettings() {
    final on = settings.value.sound;
    if (on == _soundOn) return;
    _soundOn = on;
    if (on) {
      // Heard at once, as proof.
      _prepare(all: false).then((_) => ui(SoundCue.tap));
      if (_status != null) _prepare(all: true);
    } else {
      _silence(_settingOffFade);
    }
    _updateAmbience();
  }

  /// The truth is the snapshot, so a resumed era is right from the start.
  void _updateAmbience() {
    if (!_started) return;
    final snap = controller.snapshot.value;
    final playing = snap?.status == RunStatus.running;
    _ambience.update(
      wanted: playing && settings.value.sound && _front && !_screenReader ? _ambienceOf(snap!) : null,
      low: controller.clock.value.paused || _openCards > 0,
      // The era's last sound comes in a moment; without one, no hurry.
      fadeOut: snap?.status == RunStatus.ended ? SoundMixer.sceneFade : _leaveEraFade,
    );
  }

  void _silence(Duration fade) {
    for (final v in _mixer.clear()) {
      _safely(() => engine.stop(v, fade));
    }
    _ambience.cut(fade);
  }

  /// Loads the effects, one file after another: those that answer a touch at
  /// launch, [all] with the first era. With the sounds off, nothing.
  Future<void> _prepare({required bool all}) {
    final missing = {
      for (final cue in SoundCue.values)
        for (final f in cue.files)
          if ((all || f.atLaunch) && !_prepared.contains(f)) f,
    };
    if (!settings.value.sound || missing.isEmpty) return _preparing;
    _prepared.addAll(missing);
    return _preparing = _preparing.then((_) async {
      for (final f in missing) {
        if (_started && settings.value.sound) {
          await _safely(() => engine.prepare(f));
        } else {
          _prepared.remove(f);
        }
      }
    });
  }

  /// Without an answer, as if there were: never two musics at once.
  Future<bool> _otherAudioPlaying() async {
    var playing = true;
    await _safely(() async => playing = await engine.otherAudioPlaying());
    return playing;
  }

  /// Runs [call] and never throws: the first failure is logged, and the game
  /// goes on in silence.
  Future<void> _safely(Future<void> Function() call) async {
    try {
      await call();
    } on Object catch (e) {
      if (!_failed) debugPrint('sound failed: $e');
      _failed = true;
    }
  }
}
