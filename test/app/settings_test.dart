import 'package:evolution_inc/app/persistence/repositories.dart';
import 'package:evolution_inc/app/settings.dart';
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
      lastOrigin: 'fire',
    );
    final back = AppSettings.fromJson(s.toJson());
    expect(back.toJson(), s.toJson());
    // As saved before a setting existed.
    final odd = AppSettings.fromJson({'language': 'klingon', 'reduceMotion': 7});
    expect((odd.language, odd.reduceMotion, odd.pauseForDecisions, odd.collectPickups, odd.sound),
        (LanguageSetting.system, ReduceMotionSetting.system, true, false, true));
  });

  test('a change applies at once and is saved', () async {
    final repo = MemorySettingsRepository();
    final c = SettingsController(repo, const AppSettings());
    await c.update((s) => s.copyWith(haptics: false));
    expect(c.value.haptics, isFalse);
    expect(repo.settings.haptics, isFalse);
  });
}
