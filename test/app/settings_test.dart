import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/settings.dart';
import 'package:evolution_inc/sim/sim.dart' show Difficulty;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('settings survive a round trip, and unknown values fall back to defaults', () {
    const s = AppSettings(
      language: LanguageSetting.spanish,
      pauseForDecisions: false,
      haptics: false,
      sound: false,
      collectPickups: true,
      reduceMotion: ReduceMotionSetting.on,
      tutorialSeen: {1, 2},
      tutorialAgain: true,
      lastOrigin: 'fire',
      lastDifficulty: Difficulty.harsh,
    );
    final back = AppSettings.fromJson(s.toJson());
    expect(back.toJson(), s.toJson());
    // As saved before a setting existed.
    final odd = AppSettings.fromJson({'language': 'klingon', 'reduceMotion': 7});
    expect((odd.language, odd.reduceMotion, odd.pauseForDecisions, odd.collectPickups, odd.sound, odd.tutorialAgain),
        (LanguageSetting.system, ReduceMotionSetting.system, true, false, true, false));
  });

  test('a first era is Gentle, and the next ones Normal, unless the player picks a level', () {
    Difficulty reopened(SettingsController c) => AppSettings.fromJson(c.value.toJson()).lastDifficulty;
    SettingsController open([Map<String, Object?> saved = const {}]) =>
        SettingsController(MemorySettingsRepository(), AppSettings.fromJson(saved));

    final first = open()..update((s) => s.copyWith(haptics: false));
    expect(reopened(first), Difficulty.gentle, reason: 'saving another setting chooses nothing');
    first.eraEnded();
    expect(reopened(first), Difficulty.normal);

    final picked = open()..update((s) => s.copyWith(lastDifficulty: Difficulty.gentle));
    expect(reopened(picked..eraEnded()), Difficulty.gentle);

    // What earlier versions stored; a level this version doesn't have is still a choice.
    expect(open({'lastDifficulty': 'normal'}).value.lastDifficulty, Difficulty.normal);
    expect(open({'lastDifficulty': 'impossible'}).value.lastDifficulty, Difficulty.normal);
  });

  test('a change applies at once and is saved', () async {
    final repo = MemorySettingsRepository();
    final c = SettingsController(repo, const AppSettings());
    await c.update((s) => s.copyWith(haptics: false));
    expect(c.value.haptics, isFalse);
    expect(repo.settings.haptics, isFalse);
  });
}
