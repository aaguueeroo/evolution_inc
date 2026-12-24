// App settings (05 §5.16) and their controller.

import 'package:flutter/foundation.dart';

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
    this.lastOrigin,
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

  /// The origin of the last run, shown first in the origin pick (05 §5.2).
  final String? lastOrigin;

  AppSettings copyWith({
    LanguageSetting? language,
    bool? pauseForDecisions,
    bool? haptics,
    bool? sound,
    bool? collectPickups,
    ReduceMotionSetting? reduceMotion,
    Set<int>? tutorialSeen,
    String? lastOrigin,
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
        lastOrigin: lastOrigin ?? this.lastOrigin,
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
        'lastOrigin': lastOrigin,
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
      lastOrigin: j['lastOrigin'] as String?,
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
}
