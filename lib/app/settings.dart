// App settings (05 §5.16) and their controller.

import 'package:flutter/foundation.dart';

import '../sim/sim.dart' show Difficulty, OriginId;
import 'tutorial.dart';

enum LanguageSetting { system, english, spanish }

enum ReduceMotionSetting { system, on, off }

@immutable
final class AppSettings {
  const AppSettings({
    this.language = LanguageSetting.system,
    this.pauseForDecisions = true,
    this.haptics = true,
    this.sound = true,
    this.collectPickups = false,
    this.reduceMotion = ReduceMotionSetting.system,
    this.tutorialSeen = const {},
    this.tutorialAgain = false,
    this.lastOrigin,
    this._lastDifficulty,
    this.hintsSeen = const {},
  });

  /// One-time help lines already shown (e.g. «At capacity is normal…»).
  final Set<String> hintsSeen;

  final LanguageSetting language;
  final bool pauseForDecisions;
  final bool haptics;

  /// Effects and ambience together (09 §7).
  final bool sound;

  /// Accessibility: the controller collects each fading pickup for the player
  /// at its last moment, for its full value (CR-07).
  final bool collectPickups;
  final ReduceMotionSetting reduceMotion;

  /// Tutorial beats already shown (05 §7: each shows once).
  final Set<int> tutorialSeen;

  /// The player asked for the tutorial again: it starts over with the next
  /// era ([SettingsController.beginEra]).
  final bool tutorialAgain;

  /// The origin of the last life placed, already chosen in the origin pick
  /// (08 §6.2).
  final String? lastOrigin;

  /// Life was never placed on this phone: the game advises an origin and a
  /// land.
  bool get firstEra => lastOrigin == null;

  /// Null until the player picks one, or finishes a first era
  /// ([SettingsController.eraEnded]).
  final Difficulty? _lastDifficulty;

  /// The next era's difficulty until another is picked: the last one chosen,
  /// and Gentle for a first era ever (OI-63).
  Difficulty get lastDifficulty => _lastDifficulty ?? Difficulty.gentle;

  AppSettings copyWith({
    LanguageSetting? language,
    bool? pauseForDecisions,
    bool? haptics,
    bool? sound,
    bool? collectPickups,
    ReduceMotionSetting? reduceMotion,
    Set<int>? tutorialSeen,
    bool? tutorialAgain,
    String? lastOrigin,
    Difficulty? lastDifficulty,
    Set<String>? hintsSeen,
  }) =>
      AppSettings(
        language: language ?? this.language,
        pauseForDecisions: pauseForDecisions ?? this.pauseForDecisions,
        haptics: haptics ?? this.haptics,
        sound: sound ?? this.sound,
        collectPickups: collectPickups ?? this.collectPickups,
        reduceMotion: reduceMotion ?? this.reduceMotion,
        tutorialSeen: tutorialSeen ?? this.tutorialSeen,
        tutorialAgain: tutorialAgain ?? this.tutorialAgain,
        lastOrigin: lastOrigin ?? this.lastOrigin,
        lastDifficulty: lastDifficulty ?? _lastDifficulty,
        hintsSeen: hintsSeen ?? this.hintsSeen,
      );

  Map<String, Object?> toJson() => {
        'language': language.name,
        'pauseForDecisions': pauseForDecisions,
        'haptics': haptics,
        'sound': sound,
        'collectPickups': collectPickups,
        'reduceMotion': reduceMotion.name,
        'tutorialSeen': (tutorialSeen.toList()..sort()),
        'tutorialAgain': tutorialAgain,
        'lastOrigin': lastOrigin,
        'lastDifficulty': _lastDifficulty?.id,
        'hintsSeen': (hintsSeen.toList()..sort()),
      };

  factory AppSettings.fromJson(Map<String, Object?> j) {
    T byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return AppSettings(
      language: byName(LanguageSetting.values, j['language'], LanguageSetting.system),
      pauseForDecisions: j['pauseForDecisions'] as bool? ?? true,
      haptics: j['haptics'] as bool? ?? true,
      sound: j['sound'] as bool? ?? true,
      collectPickups: j['collectPickups'] as bool? ?? false,
      reduceMotion: byName(ReduceMotionSetting.values, j['reduceMotion'], ReduceMotionSetting.system),
      tutorialSeen: {for (final b in (j['tutorialSeen'] as List?) ?? const []) b as int},
      tutorialAgain: j['tutorialAgain'] as bool? ?? false,
      lastOrigin: j['lastOrigin'] as String?,
      lastDifficulty: switch (j['lastDifficulty']) {
        null => null,
        final id => Difficulty.tryFromId('$id') ?? Difficulty.normal,
      },
      hintsSeen: {for (final h in (j['hintsSeen'] as List?) ?? const []) h as String},
    );
  }
}

/// Reduce motion: the setting when on or off, else the system's choice.
bool resolveReduceMotion(AppSettings s, {required bool system}) => switch (s.reduceMotion) {
      ReduceMotionSetting.on => true,
      ReduceMotionSetting.off => false,
      ReduceMotionSetting.system => system,
    };

abstract interface class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
}

/// Holds the settings for the whole app; changes apply at once and are
/// saved (05 §5.16: no Save button).
final class SettingsController extends ValueNotifier<AppSettings> {
  SettingsController(this._repository, AppSettings initial) : super(initial);

  final SettingsRepository _repository;

  Future<void> update(AppSettings Function(AppSettings) change) {
    value = change(value);
    return _repository.save(value);
  }

  /// The player has finished an era, now or before: without a difficulty of
  /// their own, the next ones start at Normal (OI-63).
  void eraEnded() {
    if (value._lastDifficulty == null) update((s) => s.copyWith(lastDifficulty: Difficulty.normal));
  }

  /// Life of [origin] was placed: it is the last one played, and a tutorial
  /// asked for again starts over with this era. Whether its opening beats come
  /// now, with the game paused.
  bool beginEra(OriginId origin) {
    update((s) {
      final played = s.copyWith(lastOrigin: origin.value);
      return s.tutorialAgain ? played.copyWith(tutorialSeen: const {}, tutorialAgain: false) : played;
    });
    return TutorialBeat.values.any((b) => b.opening && !b.seenIn(value.tutorialSeen));
  }
}
