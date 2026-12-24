---
type: design
document: D9 sound and haptics
status: built; not yet heard on a phone
owner: Audio designer
date: 2026-12-24
inputs:
  - docs/design/06-design-system.md §5, §6
  - docs/design/08-landscape-ux.md §4.7, §4.8, §6.4 to §6.10
  - docs/design/03-content-catalogue.md §6 to §8
  - docs/design/07-ui-copy.md §17.12
---

# Evolution Inc. — Sound and haptics

27 files, 1.41 MB, all made in code by `tool/audio/synth.py`: no samples, nothing downloaded, nobody else's rights.

## Contents

1. Principles · 2. The sounds · 3. The files · 4. When sounds meet · 5. Ambience · 6. Pause, cards and the phone · 7. The setting · 8. Haptics · 9. For the developer · 10. How to test · 11. Only a person with a phone can judge · 12. Decisions

## 1. Principles

1. **A quiet instrument in a dark room.** Few notes, soft edges, one small shared space. No melody to get tired of: an era has about 65 moments of the world that sound, plus the player's own.
2. **One scale: D E G A C.** It holds no semitone and no tritone, so any two sounds agree when they overlap, whatever the order. D is home: big moments end there, questions don't.
3. **Sound follows shape.** The player is a circle, so their sounds are round (nearly pure tones). Rivals are triangles, so theirs is a triangle wave. Noise belongs only to the world: frost, hot air, a blow, moving ground.
4. **Up is gain, down is loss.** Developing opens upwards, dropping and losing fall. A warning rises and stops: a question.
5. **Sound never says anything alone.** Every moment here is also on the screen. Sounds off, silent switch on or hard of hearing: nothing is missed.
6. **Silence is a choice** (§2.5). What repeats, what was already announced and what the player can't act on stays silent.
7. **The player's music comes first.** We never stop, pause or lower it.

## 2. The sounds

**Level** is the volume the app plays the file at: dB, and the number for `setVolume`. **P** is the priority between world sounds (§4). **Gap** is the shortest time between two of the same, in real seconds at every speed.

### 2.1 The player's hand

These answer a touch, so they always play, at every speed and in pause. Android's own click on buttons is off: with it every touch would sound twice, and it doesn't follow our setting (§7). With a screen reader on it's back: our touch sounds are off then (§6), and it also tells TalkBack of the touch.

| Id | File | When | Level | Haptic | Gap |
|---|---|---|---|---|---|
| `tap` | `ui_tap.wav` | A button, chip, tab, switch, speed segment or gene node with no sound of its own | −8 · 0.40 | — | 0.06 |
| `select` | `ui_select.wav` | A land is selected (its panel opens with this sound only) | −8 · 0.40 | — | 0.06 |
| `open` | `ui_open.wav` | Genes, World, Species or the menu opens | −10 · 0.32 | — | 0.15 |
| `close` | `ui_close.wav` | Any panel, Genes or the menu closes by the player's hand | −14 · 0.20 | — | 0.15 |
| `refused` | `ui_refused.wav` | `CommandRejected`; a land that can't be the start | −8 · 0.40 | error | 0.3 |
| `develop` | `gene_develop.m4a` | A gene starts: bought, or accepted from a free mutation | −4 · 0.63 | light | 0.15 |
| `drop` | `gene_drop.m4a` | The player drops a gene (at the command, not when it is gone) | −7 · 0.45 | light | 0.15 |
| `collect` | `bonus_collect_1`, `_2`, `_3` `.m4a` | A bonus is collected by hand. The three take turns, so several in a row climb; after 5 s without one, back to the first | −7 · 0.45 | light | 0.06 |

### 2.2 The world

| Id | File | When | Level | Haptic | P | Gap |
|---|---|---|---|---|---|---|
| `bonusAppears` | `bonus_appear.m4a` | A bonus appears, and Mineral Bloom starts (the world's one good surprise). **Not at 4×** | −16 · 0.16 | — | 1 | 8 |
| `geneReady` | `gene_ready.m4a` | `GeneDeveloped`, the player's | −5 · 0.56 | light | 3 | 2 |
| `settled` | `region_settled.m4a` | Life is placed; a region is settled for the first time | −4 · 0.63 | — | 4 | 4 |
| `offer` | `offer.m4a` | The free mutation card shows | −5 · 0.56 | light | 4 | 4 |
| `rivalLands` | `rival_arrives.m4a` | `RivalArrived`: the triangle is on the map now | −8 · 0.40 | — | 5 | 4 |
| `shift` | `event_shift.m4a` | Land Bridge, Great Flood or Uplift starts: the map itself moves | −5 · 0.56 | — | 5 | 4 |
| `lost` | `region_lost.m4a` | `RegionLost`, the player's | −3 · 0.71 | light | 5 | 6 |
| `warningNear` | `warning.m4a` | A one-region warning (news line, no card) | −8 · 0.40 | — | 5 | 4 |
| `warning` | `warning.m4a` | A warning card shows | −2 · 0.79 | medium | 6 | 4 |
| `impact` | `event_impact.m4a` | Eruption or Burning Hail starts | −1 · 0.89 | medium | 6 | 4 |
| `cold` | `event_cold.m4a` | Long Winter starts | −2 · 0.79 | — | 7 | — |
| `heat` | `event_heat.m4a` | Warm Pulse starts | −2 · 0.79 | — | 7 | — |
| `rival` | `rival_arrives.m4a` | The rival's card shows | −2 · 0.79 | medium | 7 | 4 |

### 2.3 The era's big moments

| Id | File | When | Level | Haptic | P |
|---|---|---|---|---|---|
| `stage` | `stage_reached.m4a` | Complex life or Society, with the stage moment | 0 · 1.00 | medium | 8 |
| `civilization` | `civilization.m4a` | The Civilization card shows | 0 · 1.00 | success | 9 |
| `extinction` | `extinction.m4a` | The run ends extinct; plays while the lands lose their color | 0 · 1.00 | medium | 10 |
| `eraEnd` | `era_end.m4a` | The run ends any other way, also by the player | −3 · 0.71 | — | 10 |

### 2.4 Ambience

| Id | File | When | Level |
|---|---|---|---|
| `calm` | `ambient_calm.m4a`, 72 s | An era is open | −12 · 0.25 |
| `tense` | `ambient_tense.m4a`, 64 s | Instead of calm while a world-wide event lasts (Long Winter, Warm Pulse) | −11 · 0.28 |

### 2.5 What stays silent

| Moment | Why |
|---|---|
| Drought and Blight start | Their warning sounded an epoch earlier; if they cost a region, `lost` says so |
| Every event's end | Relief is quiet. For the two world events, tense fades back to calm: that is the sound |
| A gene is gone after a drop | The player did it and heard it |
| A bonus expires, collects itself or is collected automatically | A treat, never a reproach |
| A region is settled again; stock, routes and climate steps | Too often, and the map shows them |
| Offers declined, expired or withdrawn | `tap` for the first; nothing was lost in the others |
| Rivals evolve, spread or die out | Their news line is enough |
| Epochs passing, EP growing, warnings pulsing | They repeat |
| Drags, pinches, scrolls, camera moves, coach marks | The hand feels them |
| Title, origin pick, Best eras, Settings, How to play | Only `tap` and `refused` |

## 3. The files

- **Mono, 44.1 kHz.** The five shortest are **WAV** (they answer a finger and must start at once); the rest are **AAC in .m4a**, 96 kbps, loops 48 kbps. Both play natively on iOS and Android. Ogg doesn't on iOS.
- **Loudness:** every effect's loudest 400 ms is **−20 LUFS** (ITU-R BS.1770, momentary); loops are **−24 LUFS** integrated. All balance is in the volumes of §2, so it can be tuned without making a file again. Exception: `ui_tap` lasts 60 ms and reaches −25.4 with its peak at the limit.
- **Peaks** ≤ −1 dBFS after decoding, no DC, first and last samples silent, 95% or more of the energy between 200 and 5,000 Hz. The lowest note is A3 (220 Hz), always with overtones a phone can play.
- **Rebuild:** `python3 tool/audio/synth.py` (15 s; needs numpy and ffmpeg). `python3 tool/audio/check.py` measures what a phone would decode and fails if a rule here breaks; `--pictures DIR` adds spectrograms. The same versions of numpy and ffmpeg give the same bytes (made with numpy 2.5.3, ffmpeg 6.1.1).
- **Keep `-aac_coder fast`.** ffmpeg's default AAC coder spoiled the first 100 ms of struck tones: the error was only 13 to 23 dB under the sound, and one peak grew 5 dB. With `fast` it is 41 dB under or better, and `check.py` watches it.

| File | s | kB | LUFS | True peak | Centroid Hz | 200-5000 Hz | DC | Onset ms | First / last sample dBFS | Codec error dB |
|---|--:|--:|--:|--:|--:|--:|--:|--:|--:|--:|
| `ui_tap.wav` | 0.06 | 5 | -25.4 | -2.0 | 1448 | 100% | -78 | 1 | -120 / -120 | -83 |
| `ui_select.wav` | 0.26 | 23 | -20.0 | -2.8 | 643 | 100% | -89 | 1 | -120 / -120 | -83 |
| `ui_open.wav` | 0.32 | 28 | -20.0 | -4.4 | 582 | 100% | -90 | 1 | -120 / -120 | -82 |
| `ui_close.wav` | 0.30 | 27 | -20.0 | -2.8 | 537 | 100% | -95 | 1 | -120 / -120 | -82 |
| `ui_refused.wav` | 0.26 | 23 | -20.0 | -2.3 | 306 | 96% | -81 | 1 | -120 / -120 | -83 |
| `gene_develop.m4a` | 0.81 | 11 | -20.0 | -8.2 | 442 | 100% | -88 | 2 | -71 / -116 | -54 |
| `gene_ready.m4a` | 1.16 | 14 | -20.0 | -9.5 | 699 | 100% | -114 | 2 | -80 / -120 | -51 |
| `gene_drop.m4a` | 0.77 | 9 | -20.0 | -7.5 | 395 | 100% | -100 | 1 | -69 / -120 | -48 |
| `bonus_appear.m4a` | 0.65 | 8 | -20.0 | -10.7 | 1173 | 100% | -120 | 67 | -98 / -106 | -56 |
| `bonus_collect_1.m4a` | 0.56 | 7 | -20.0 | -7.1 | 1006 | 100% | -101 | 1 | -65 / -120 | -52 |
| `bonus_collect_2.m4a` | 0.56 | 7 | -20.0 | -7.1 | 1193 | 100% | -117 | 1 | -88 / -116 | -50 |
| `bonus_collect_3.m4a` | 0.56 | 7 | -20.0 | -6.4 | 1349 | 100% | -102 | 1 | -68 / -120 | -48 |
| `region_settled.m4a` | 1.51 | 20 | -20.1 | -11.8 | 494 | 100% | -120 | 234 | -98 / -104 | -65 |
| `region_lost.m4a` | 1.60 | 19 | -20.0 | -9.1 | 417 | 100% | -104 | 2 | -86 / -118 | -51 |
| `warning.m4a` | 1.72 | 20 | -20.0 | -7.4 | 559 | 100% | -113 | 2 | -79 / -120 | -54 |
| `event_cold.m4a` | 2.60 | 32 | -20.2 | -9.7 | 1124 | 100% | -120 | 41 | -117 / -120 | -43 |
| `event_heat.m4a` | 2.60 | 33 | -20.0 | -8.1 | 477 | 100% | -120 | 280 | -111 / -120 | -52 |
| `event_impact.m4a` | 1.90 | 23 | -20.0 | -5.6 | 564 | 100% | -109 | 2 | -72 / -120 | -46 |
| `event_shift.m4a` | 1.90 | 25 | -20.0 | -9.8 | 481 | 100% | -120 | 71 | -99 / -120 | -53 |
| `rival_arrives.m4a` | 1.72 | 20 | -20.0 | -7.5 | 359 | 100% | -108 | 2 | -100 / -120 | -53 |
| `offer.m4a` | 1.60 | 19 | -20.0 | -9.5 | 646 | 100% | -113 | 1 | -74 / -97 | -54 |
| `stage_reached.m4a` | 3.02 | 36 | -20.0 | -9.3 | 523 | 100% | -108 | 2 | -79 / -120 | -58 |
| `civilization.m4a` | 6.22 | 75 | -20.0 | -9.3 | 627 | 100% | -120 | 2 | -84 / -120 | -55 |
| `extinction.m4a` | 4.41 | 50 | -20.0 | -9.6 | 485 | 100% | -120 | 27 | -88 / -120 | -53 |
| `era_end.m4a` | 3.81 | 44 | -20.3 | -9.0 | 524 | 100% | -120 | 3 | -104 / -120 | -54 |
| `ambient_calm.m4a` | 72.01 | 444 | -24.0 | -11.4 | 542 | 100% | -120 | 2899 | -120 / -120 | -47 |
| `ambient_tense.m4a` | 64.02 | 381 | -24.0 | -8.0 | 452 | 100% | -120 | 2128 | -120 / -120 | -41 |

*Codec error: difference between the decoded file and the sound as synthesized.*

## 4. When sounds meet

At 4× an epoch lasts 15 s, and one tick can bring seven moments. Rules, in order:

1. **The hand always answers.** §2.1 only obeys its own gap. It never waits for the world nor silences it.
2. **One world sound per burst.** Of everything that happens in one publish of the controller, only the highest P plays. A tie: the first.
3. **The next world sound waits its turn or is dropped.** Within 0.7 s of the last one it plays only if its P is higher. While a sound of higher P is still sounding, anything under P 4 is dropped.
4. **Nothing is queued.** A late sound would lie about when something happened.
5. **At most 4 effects at once**, plus ambience. A fifth: the oldest with the lowest P stops (fade 60 ms); hand sounds count as P 2.
6. **P 10 ends the scene:** ambience and every other world sound fade in 300 ms, and only the hand's sounds may follow.
7. **Speed changes nothing else.** Gaps are in real seconds, so 4× thins itself; nothing is sped up or raised in pitch. Only `bonusAppears` is off at 4×.

**Checked on real eras.** Four eras of the batch simulator's competent player (seed 1 of each origin), with a bonus every 38 s of game time, mixed offline with these rules:

| | 1× | 4× |
|---|---|---|
| Sounds per minute, the player's own included | 6 | 16 to 17 |
| Time with an effect sounding | 9 to 10% | 27 to 29% |
| Most effects at once | 3 | 4 |
| Peak of the whole mix (worst era) | −4.5 dBFS | −4.5 dBFS |
| Loudest 400 ms (worst era) | −17.5 LUFS | −17.9 LUFS |

There is no need for a limiter: the sum never comes near full scale.

## 5. Ambience

- **Phrases with rests.** Calm is three phrases of 24 s, tense four of 16 s, each followed by about 3 s of near silence. The file ends in one of those rests. Neither `AVPlayer` nor Android's `MediaPlayer` loops without a gap, and here the gap falls in silence (under −100 dBFS around the seam), like any other rest. A plain `ReleaseMode.loop` is enough.
- **Calm and tense never play together** except while they cross: 4 s, one down and one up. Tense starts 1 s after `cold` or `heat` and ends when the event ends. A saved game opened in the middle of a winter starts in tense.
- **Fades:** in over 3 s when an era opens or resumes from the background, out over 2 s when it ends (0.3 s before P 10).
- **It yields.** If the phone is already playing music or a podcast, ambience doesn't start at all: two musics at once is noise. Effects still play over it. Asked when an era opens and each time the app comes back (that is when a player can have started their music).
- Only in an era: no ambience on the title, in setup or on the summary.

## 6. Pause, cards and the phone

| Situation | What happens |
|---|---|
| Paused by the player, Genes, menu, or any card open | Ambience goes to half its level (−6 dB) in 0.4 s, back in 0.8 s. A sound already playing finishes. The hand keeps its sounds |
| A card | Its sound plays when the card **shows**, not when the sim makes the event: several cards wait in a queue |
| Full-screen Genes | Time stands still, so the world is silent anyway |
| Silent switch (iPhone) | Everything is silent: ambient audio category |
| Silent mode (Android) | Games follow the media volume, not the ringer. We do as the phone does |
| Their music or podcast | Keeps playing, never lowered. No ambience; effects on top |
| A call, an alarm, Siri | The system takes the sound; ambience starts again when it ends or the app is back in front, asking first about other audio |
| App in the background, screen locked | Everything stops at once (ambience pauses, effects are cut). Nothing plays in the background |
| Headphones pulled out | The iPhone pauses the ambience; it fades in again from the speaker, like after a call. Android: nothing special, the levels are low |
| Screen reader on | `tap`, `select`, `open` and `close` are off (the reader makes its own), and so is ambience: speech needs the room. World sounds stay |
| Reduce motion | No change |

## 7. The setting

One switch, «Sounds» (`settingsSound`), on by default: effects and ambience together. Off: everything stops within 0.15 s and no player is created. On: `tap` plays as proof, and ambience comes back if an era is open. Vibration has its own switch; neither touches the other.

**Copy to change (Writer):** `settingsSoundHelp` promises only short sounds, and there is a quiet ambience now. Proposed, limit 100:

| EN | ES |
|---|---|
| Short sounds and a quiet background. Your own music keeps playing. | Sonidos breves y un fondo suave. Tu música sigue sonando. |

## 8. Haptics

The four kinds of 06 §6 stay; nothing needs a fifth. A vibration means one of two things: **your hand did something**, or **the game wants you to look up**. The kind per moment is in §2. What changes from 06:

| Kind | Today (06 and the code) | Added |
|---|---|---|
| light | Develop, drop, accept, decline, gene ready | Bonus collected by hand; free mutation card; region lost |
| medium | Stage, warning card, rival card | Eruption and Burning Hail start; extinction |
| success | Civilization | — |
| error | Rejected command | Refused start land |

- Haptics that answer the world (all but the hand's) keep **1 s** between them; the stronger wins. They don't depend on whether the sound was played or dropped.
- No haptic for `tap`, `select`, panels, bonuses appearing, news, or anything in §2.5.
- Extinction is medium, once: `error` would scold.

## 9. For the developer

### 9.1 Package

| Option | Verdict |
|---|---|
| **`audioplayers` ^6.8.1** | **Use this.** Flutter ≥ 3.44. Native players on both systems, AAC and WAV, one place to set the audio category |
| `flame_audio` 2.12.2 | A thin layer over `audioplayers`. It would tie `lib/app/` to Flame, and its `Bgm` uses the `playback` category, which ignores the silent switch |
| `flutter_soloud` 5.6.1 | Built for games: less latency, gapless loops, and it reads these files too. But it brings its own native engine and codecs into the app for 25 small sounds. Keep it for the day a phone test says taps lag |
| **`audio_session` ^0.2.4** | **Use only to ask** whether other audio is playing, and to hear when an interruption ends. Never call `configure`: `audioplayers` owns the category |

Checked on 2026-12-24 in a copy of this project: both resolve with Flame 1.38.2, `flutter analyze` is clean and the Linux build works. Neither adds an Android permission. **Not built for iOS or Android here.**

**The Linux build now needs** `apt-get install libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev` (cloud QA and CI). There is no sound card there: use the silent engine.

### 9.2 Structure

In `lib/app/sound/`, no Flame, no `BuildContext`:

| File | What it is |
|---|---|
| `sound_cue.dart` | `enum SoundCue` with files, volume, group (hand, world), priority, gap: §2 as data, in one place |
| `sound_mixer.dart` | Pure Dart. `Decision offer(List<SoundCue>, now, speed)`: the rules of §4. No player, no timers; time comes from `Clock` |
| `sound_engine.dart` | `abstract interface class SoundEngine`: `prepare`, `play(file, volume)`, `stop`, `ambience(file?, volume, fade)`, `otherAudioPlaying`, `dispose`. `AudioplayersEngine` for phones, `SilentEngine` for tests, Linux and web. The one that records calls is in the tests (`recording_engine.dart`) |
| `sound_ambience.dart` | When ambience plays and which one: the question about other audio, the wait before tense, the levels and fades of §5 |
| `sound_service.dart` | Listens to `GameController.events` and `clock`, the settings and the app's lifecycle; maps events to cues; owns ambience. For the widgets: `ui(SoundCue)`, and `card(SoundCue, show)`, which also keeps the ambience low while the card is open. In the widgets, `lib/ui/sounds.dart` gives a touch its cue |

Vibration is `lib/app/haptics.dart`: the service asks it for the kind of each cue, and widgets reach it with `haptic()` only for a touch that has no cue of its own (declining an offer).

- The service joins the other services in `AppScope`; `main.dart` chooses the engine. Tests get `SilentEngine` by default, so no existing test touches a plugin.
- **Who plays what:** the service, from sim events: `geneReady`, `settled`, `bonusAppears`, `rivalLands`, `shift`, `lost`, `warningNear`, `impact`, `cold`, `heat`, `stage`, `extinction`, `eraEnd`, `refused`, `develop`, `drop`, `collect` (only `auto: false`, and not when automatic collection sent the command). The UI, when it shows the card: `warning`, `rival`, `offer`, `civilization`. The UI, on touch: `tap`, `select`, `open`, `close`.
- `events` is synchronous and sends one event at a time. Collect them and decide in a microtask: a burst is what arrives in one publish.
- **`EventWarned`** with a region is `warningNear`; without one it gets a card, so the service ignores it. `StageReached(civilization)` is silent: the card has the sound.
- **Ambience's truth is the snapshot** (is a world-wide event active?), not the start and end events: then a resumed save and a missed event are right by themselves.
- Sound is never awaited by the game and never throws: catch everything in the engine, log once, go on in silence.

### 9.3 Traps in `audioplayers` 6.8.1 (read in its source)

1. **Set the category before anything else.** At launch the iOS plugin sets `playback`, which would ignore the silent switch and stop the player's music when the first sound activates it. `await AudioPlayer.global.setAudioContext(...)` before creating any player:

   ```dart
   AudioContext(
     iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient, options: const {}),
     android: const AudioContextAndroid(
       contentType: AndroidContentType.sonification,
       usageType: AndroidUsageType.game,
       audioFocus: AndroidAudioFocus.none,
     ),
   )
   ```

   Not `AudioContextConfig(respectSilence: true, focus: mixWithOthers)`: it fails an assertion, and alone `respectSilence` plays as a ringtone on Android and takes the focus. `ambient` mixes with other audio by nature, so `options` stays empty.
2. **Effects:** one `AudioPlayer` per file, `PlayerMode.lowLatency`, `ReleaseMode.stop`, source set once. `ui_tap` and the bonuses get two in turn. To play: `stop()`, `setVolume()`, `resume()`. The `stop()` is not optional: low-latency players on Android never report their end, and a second `resume()` alone does nothing.
3. **Don't use `AudioPool` in low-latency mode:** nobody tells it a sound ended, so its players don't come back by themselves. The mixer knows each file's length, which is how it counts voices.
4. **Ambience:** two players in the normal mode with `ReleaseMode.loop`. Fades are volume steps every 50 ms; pause a player that reaches 0.
5. **Load** the five WAV files at launch and the rest when the first era opens, one after another, after the first frame. Decoded, the effects take under 4 MB.
6. **Asking about other audio:** iOS `AVAudioSession().secondaryAudioShouldBeSilencedHint`; Android `AndroidAudioManager().isMusicActive()`, which also counts **our own** sound: ask before starting ambience, half a second after our last sound ended (the first circle has just sounded; nobody notices that ambience comes in a little later).

7. **Take the position updater away** (`player.positionUpdater = null`): by default a playing player asks the phone for its position on every frame, and a low-latency player on Android never stops «playing».
8. **Give `AudioCache` a fixed `cacheId`:** the plugin plays copies in the temporary folder, under a random name at each launch, so 1.4 MB would pile up every time the game opens.

`pubspec.yaml`: the two packages and `- assets/audio/` under `assets`. `AudioCache` looks in `assets/audio/`, so the source is `AssetSource('ui_tap.wav')`.

## 10. How to test

**Automatic**
- Mixer: a burst of seven gives one; the gap per cue; higher P inside 0.7 s; under P 4 dropped behind a higher one; the hand is never refused; a fifth voice; `bonusAppears` off at 4×; P 10 closes the scene.
- Service with `SilentEngine`: every event of `sim_events.dart` gives its cue or, on purpose, none (an exhaustive `switch`, so a new event forces a decision); card cues come from the card; Drought and Blight are silent; `collect` climbs and starts over; automatic collection is silent.
- Ambience: calm → tense → calm from snapshots; a save opened in a winter; half level in pause; none with other audio; stops in the background; returns.
- Setting off: no player is created and none plays; switching back restores ambience. A throwing engine never breaks the game.
- Every `SoundCue` has its file in the bundle. `check.py` passes after any change to `synth.py`.

**On a phone (QA), iOS and Android**
1. Start music in another app, open the game, play a minute: the music never stops, dips or restarts. No ambience, effects audible.
2. iPhone silent switch: all silent. Back: sound returns.
3. A call and an alarm (in a banner and full screen), Siri, and headphones pulled out in the middle of an era; lock the screen; switch apps. Nothing plays behind, and ambience returns.
4. A whole era at 4×: no pile-ups, no stutter in the map when sounds play.
5. Tap the speed control fast ten times: ten sounds, none late.
6. Bluetooth headphones: taps will lag; check that nothing is cut.
7. Android with TalkBack: buttons, tabs, switches and gene nodes click once when activated, with none of our touch sounds. Without TalkBack: only ours, never both.

## 11. Only a person with a phone can judge

Everything above was measured and looked at, never heard. In this order:

1. **Do the sounds fit the world?** Calm and a little strange, or a meditation app? If it's too sweet, start with `ui_open`, `bonus_collect` and `stage_reached`.
2. **`warning` and `gene_ready`** at 4×: about 12 and 16 an era, the most frequent of the world's. Do they invite or nag?
3. **`event_impact`** on the phone's own speaker: does it weigh enough without bass?
4. **`ambient_tense`:** quiet tension, or annoying? Its pulse is 0.8 per second. And after ten minutes, does calm's 72 s loop show?
5. **`event_cold`:** frost, or hiss?
6. **The balance** of §2: ambience against taps, taps against genes. Change the volumes, not the files.
7. **Delay of `ui_tap`** after the finger, on an older Android phone.
8. **Vibration** beside sound: the same moment, or two?

## 12. Decisions

| # | Decision | Why |
|---|---|---|
| SND-1 | One scale without semitones | Sounds overlap at random; this way they can't clash |
| SND-2 | Four event families, not one sound per event | Cold, heat, blow and moving ground are what a player can tell apart. Drought and Blight stay silent: §2.5 |
| SND-3 | A rival sounds on its card and, lower, when it lands | They are an epoch apart; the second is when the triangle is really there |
| SND-4 | Ambience belongs to the same switch | One «Sounds» switch was approved. The help text needs a new line: §7 |
| SND-5 | No ambience over the player's own audio | Sittings are short and often have music on |
| SND-6 | Rests instead of a gapless loop | No common player loops without a gap; silence hides it on all of them |
| SND-7 | `audioplayers`, not `flame_audio` | §9.1 |
| SND-8 | All files equally loud, balance in code | The founder can ask for «warnings a little lower» and it's one number |
