// Every sound of the game as data (09 §2, §3): the one place to tune levels,
// priorities and gaps. The files are all equally loud, so balance is only
// here.

import '../haptics.dart';

/// A file of `assets/audio/`.
final class SoundFile {
  const SoundFile(this.name, this.milliseconds, {this.players = 1});

  final String name;

  /// How long it sounds: low-latency players never say when they end.
  final int milliseconds;

  /// How many of it can sound at once.
  final int players;

  Duration get length => Duration(milliseconds: milliseconds);

  /// The WAV files answer a finger: loaded at launch. The rest wait for the
  /// first era.
  bool get atLaunch => name.endsWith('.wav');
}

/// Shared by two cues at different levels.
const _warning = SoundFile('warning.m4a', 1720);
const _rival = SoundFile('rival_arrives.m4a', 1720);

/// What can sound, and the vibration that goes with it.
enum SoundCue {
  // The player's hand (09 §2.1).
  tap.hand([SoundFile('ui_tap.wav', 60, players: 2)], 0.40, gapMs: 60, readerSpeaks: true),
  select.hand([SoundFile('ui_select.wav', 260)], 0.40, gapMs: 60, readerSpeaks: true),
  open.hand([SoundFile('ui_open.wav', 320)], 0.32, gapMs: 150, readerSpeaks: true),
  close.hand([SoundFile('ui_close.wav', 300)], 0.20, gapMs: 150, readerSpeaks: true),
  refused.hand([SoundFile('ui_refused.wav', 260)], 0.40, gapMs: 300, haptic: Haptic.error),
  develop.hand([SoundFile('gene_develop.m4a', 810)], 0.63, gapMs: 150, haptic: Haptic.light),
  drop.hand([SoundFile('gene_drop.m4a', 770)], 0.45, gapMs: 150, haptic: Haptic.light),

  /// Three files that take turns, so several in a row climb.
  collect.hand([
    SoundFile('bonus_collect_1.m4a', 560, players: 2),
    SoundFile('bonus_collect_2.m4a', 560, players: 2),
    SoundFile('bonus_collect_3.m4a', 560, players: 2),
  ], 0.45, gapMs: 60, haptic: Haptic.light),

  // The world (09 §2.2).
  bonusAppears.world([SoundFile('bonus_appear.m4a', 650)], 0.16, 1, gapMs: 8000, atTopSpeed: false),
  geneReady.world([SoundFile('gene_ready.m4a', 1160)], 0.56, 3, gapMs: 2000, haptic: Haptic.light),
  settled.world([SoundFile('region_settled.m4a', 1510)], 0.63, 4, gapMs: 4000),
  offer.world([SoundFile('offer.m4a', 1600)], 0.56, 4, gapMs: 4000, haptic: Haptic.light),
  rivalLands.world([_rival], 0.40, 5, gapMs: 4000),
  shift.world([SoundFile('event_shift.m4a', 1900)], 0.56, 5, gapMs: 4000),
  lost.world([SoundFile('region_lost.m4a', 1600)], 0.71, 5, gapMs: 6000, haptic: Haptic.light),
  warningNear.world([_warning], 0.40, 5, gapMs: 4000),
  warning.world([_warning], 0.79, 6, gapMs: 4000, haptic: Haptic.medium),
  impact.world([SoundFile('event_impact.m4a', 1900)], 0.89, 6, gapMs: 4000, haptic: Haptic.medium),
  cold.world([SoundFile('event_cold.m4a', 2600)], 0.79, 7),
  heat.world([SoundFile('event_heat.m4a', 2600)], 0.79, 7),
  rival.world([_rival], 0.79, 7, gapMs: 4000, haptic: Haptic.medium),

  // The era's big moments (09 §2.3).
  stage.world([SoundFile('stage_reached.m4a', 3020)], 1.00, 8, haptic: Haptic.medium),
  civilization.world([SoundFile('civilization.m4a', 6220)], 1.00, 9, haptic: Haptic.success),
  extinction.world([SoundFile('extinction.m4a', 4410)], 1.00, 10, haptic: Haptic.medium),
  eraEnd.world([SoundFile('era_end.m4a', 3810)], 0.71, 10);

  const SoundCue.hand(this.files, this.volume, {required this.gapMs, this.haptic, this.readerSpeaks = false})
      : isHand = true,
        priority = 2,
        atTopSpeed = true;

  const SoundCue.world(this.files, this.volume, this.priority, {this.gapMs = 0, this.haptic, this.atTopSpeed = true})
      : isHand = false,
        readerSpeaks = false;

  final List<SoundFile> files;

  /// What `setVolume` takes: the level of 09 §2 as amplitude.
  final double volume;

  /// Answers a touch: never waits for the world, nor silences it.
  final bool isHand;

  /// Between world sounds, and for who stops when too many sound (09 §4).
  final int priority;
  final int gapMs;

  /// The vibration of the same moment.
  final Haptic? haptic;

  /// Whether it also sounds at 4×.
  final bool atTopSpeed;

  /// Off while a screen reader runs: it makes its own.
  final bool readerSpeaks;

  /// The shortest time between two of these, in real time at every speed.
  Duration get gap => Duration(milliseconds: gapMs);

  /// The era is over: everything else of the world falls silent.
  bool get endsScene => priority == 10;
}

/// The quiet background of an era (09 §2.4).
enum Ambience {
  calm(SoundFile('ambient_calm.m4a', 72010), 0.25),
  tense(SoundFile('ambient_tense.m4a', 64020), 0.28);

  const Ambience(this.file, this.volume);

  final SoundFile file;
  final double volume;
}
