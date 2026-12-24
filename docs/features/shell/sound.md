---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[app-shell]]", "[[settings-and-languages]]", "[[hud-and-speed]]", "[[event-cards-and-offers]]"]
updated: 2026-12-24
---

# Sound

## Behavior

Short sounds answer the player's hand and the moments of the world, over a quiet ambience while an era is open. The whole design, sound by sound, is `docs/design/09-sound.md`.

- **The world** (events, genes ready, regions settled and lost, rivals landing, stages, the end of the era) sounds by itself, one sound per burst, with its vibration (§2, §4, §8).
- **Ambience** plays only in an era: tense in a Long Winter or a Warm Pulse, half as loud while the game waits, and not at all over the player's own music or a screen reader (§5, §6).
- **The setting** «Sounds» turns off effects and ambience together; vibration has its own (§7).
- **Still to come:** the sounds that only a widget can give (touches, panels, cards). Their call sites are listed on `SoundService.ui` and `SoundService.card`.

## Copy

`docs/design/07-ui-copy.md` §17.12 (`settingsSound`, `settingsSoundHelp`).

## Design

`docs/design/09-sound.md`. Nothing on screen but the switch in [[settings-and-languages]].

## How to test

`docs/design/09-sound.md` §10, on real phones, and §11 for what only a person can judge. The Linux build is silent.

---

## Context for agents

- **The audio category goes first** (09 §9.3): without it iPhones would ignore the silent switch and stop the player's music. `sound_engine_test.dart` checks it against the plugin's channels, because no phone runs in the tests.
- **A new event needs a decision:** a new kind in `sim_events.dart` doesn't compile until `cueOf` has it, and a new one in `events.json` fails a test until `eventStartCues` does.
- **Vibrations asked for in one go are one, the strongest,** so a widget's `haptic()` beside a cue of the same moment doesn't double it.
- **Automatic collection is silent** although its events look like a tap: `GameController.answeringPlayer` tells them apart.
- Levels are tuned in `sound_cue.dart`, never in the files, which are all equally loud.
