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
- **A touch** sounds once: a tap, a land selected, something opened or closed, or what the touch caused (a gene, a bonus). A card comes with the sound of what it tells (§2.1, §6).
- **Still to come:** the touches that don't go through the shared buttons in Title, the choice of an origin, start placement (a land chosen, or refused), the tutorial's tips, How to play and Settings.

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
- **Where a touch gets its sound** (`lib/ui/sounds.dart`): the shared buttons and `LabelledButton` play a tap unless told another cue, or none when what they do sounds by itself (a command, a land selected). A new control uses them, or `context.withSound`.
- **What has several ways in** (a land selected, a panel, the menu or Genes closed) sounds in `GameScreen`, not in the button.
- **Cues bring their vibration.** `haptic()` is only for a touch whose sound has none: declining an offer.
- **Android's own click** at each touch is off: `TapInk` instead of `InkWell`, and the theme for buttons.
- **Automatic collection is silent** although its events look like a tap: `GameController.answeringPlayer` tells them apart.
- Levels are tuned in `sound_cue.dart`, never in the files, which are all equally loud.
