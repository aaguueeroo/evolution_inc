import 'package:evolution_inc/app/sound/sound_cue.dart';
import 'package:evolution_inc/app/sound/sound_mixer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late SoundMixer mixer;
  final start = DateTime.utc(2026, 12, 24);
  MixerDecision offer(List<SoundCue> cues, int ms, {int speed = 1}) =>
      mixer.offer(cues, start.add(Duration(milliseconds: ms)), speed: speed);
  List<SoundCue> cues(List<SoundCue> cues, int ms, {int speed = 1}) => [for (final v in offer(cues, ms, speed: speed).play) v.cue];

  setUp(() => mixer = SoundMixer());

  test('of a burst only the most important world sound plays, and the hand always', () {
    expect(
      cues([
        SoundCue.bonusAppears,
        SoundCue.geneReady,
        SoundCue.lost,
        SoundCue.cold,
        SoundCue.heat,
        SoundCue.impact,
        SoundCue.settled,
      ], 0),
      [SoundCue.cold],
      reason: 'the first of a tie',
    );
    expect(cues([SoundCue.stage, SoundCue.develop], 5000), [SoundCue.develop, SoundCue.stage]);
  });

  test('each cue keeps its own gap', () {
    expect(cues([SoundCue.geneReady], 0), [SoundCue.geneReady]);
    expect(cues([SoundCue.geneReady], 1999), isEmpty);
    expect(cues([SoundCue.geneReady], 2000), [SoundCue.geneReady]);
    expect(cues([SoundCue.tap], 3000), [SoundCue.tap]);
    expect(cues([SoundCue.tap], 3059), isEmpty);
    expect(cues([SoundCue.tap], 3060), [SoundCue.tap]);
  });

  test('a cue that waits for its gap does not silence the rest of its burst', () {
    cues([SoundCue.lost], 0);
    expect(cues([SoundCue.lost, SoundCue.geneReady], 5000), [SoundCue.geneReady]);
  });

  test('within 0.7 s of a world sound only a more important one plays', () {
    cues([SoundCue.lost], 0);
    expect(cues([SoundCue.shift], 600), isEmpty, reason: 'the same priority');
    expect(cues([SoundCue.warning], 600), [SoundCue.warning]);
    expect(cues([SoundCue.shift], 1300), [SoundCue.shift]);
  });

  test('small sounds are dropped while a more important one still sounds', () {
    cues([SoundCue.cold], 0);
    expect(cues([SoundCue.geneReady], 2500), isEmpty);
    expect(cues([SoundCue.settled], 2500), [SoundCue.settled], reason: 'priority 4 may overlap');
    expect(cues([SoundCue.geneReady], 4100), [SoundCue.geneReady], reason: 'both over');
  });

  test('a fifth voice stops the oldest of the lowest priority', () {
    offer([SoundCue.stage], 0);
    offer([SoundCue.develop], 100);
    offer([SoundCue.drop], 200);
    offer([SoundCue.collect], 300);
    final d = offer([SoundCue.refused], 400);
    expect([for (final v in d.play) v.cue], [SoundCue.refused]);
    expect([for (final v in d.stop) v.cue], [SoundCue.develop], reason: 'the stage moment is older but matters more');
    expect(d.fade, const Duration(milliseconds: 60));
  });

  test('bonuses appear in silence at 4×', () {
    expect(cues([SoundCue.bonusAppears], 0, speed: 4), isEmpty);
    expect(cues([SoundCue.bonusAppears], 0, speed: 2), [SoundCue.bonusAppears]);
    expect(cues([SoundCue.warning], 1000, speed: 4), [SoundCue.warning]);
  });

  test('the end of the era silences the world until the next one', () {
    offer([SoundCue.cold], 0);
    offer([SoundCue.develop], 100);
    final d = offer([SoundCue.extinction, SoundCue.lost], 200);
    expect([for (final v in d.play) v.cue], [SoundCue.extinction]);
    expect([for (final v in d.stop) v.cue], [SoundCue.cold]);
    expect(d.fade, const Duration(milliseconds: 300));
    expect(cues([SoundCue.stage], 20000), isEmpty);
    expect(cues([SoundCue.tap], 20000), [SoundCue.tap]);
    mixer.openScene();
    expect(cues([SoundCue.settled], 30000), [SoundCue.settled]);
  });

  test('bonuses collected in a row climb, and start over after 5 s', () {
    List<String> files(int ms) => [for (final v in offer([SoundCue.collect], ms).play) v.file.name];
    expect([for (final ms in [0, 1000, 2000, 3000]) ...files(ms)],
        ['bonus_collect_1.m4a', 'bonus_collect_2.m4a', 'bonus_collect_3.m4a', 'bonus_collect_1.m4a']);
    expect(files(4000), ['bonus_collect_2.m4a']);
    expect(files(9000), ['bonus_collect_1.m4a']);
  });

  test('a clock set back blocks nothing', () {
    offer([SoundCue.cold, SoundCue.develop], 0);
    expect(cues([SoundCue.geneReady, SoundCue.develop], -3600000), [SoundCue.develop, SoundCue.geneReady]);
  });
}
