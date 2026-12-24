---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[app-shell]]"]
updated: 2026-12-24
---

# Settings

## Behavior

The player's preferences, applied at once and kept on the phone. Opened from the Title and from the menu of an era.

- **In order:** language (same as the phone, English, Español) · pause for offers and warnings (on) · collect bonuses automatically (off) · vibration (on) · sounds (on; effects and ambience together, [[sound]]) · reduce motion (same as the phone, on, off) · How to play · show the tutorial again · the versions of the game and its content.
- **Language** changes every text at once, without restarting. Each language is named in its own words.
- **Pause for offers and warnings off:** cards show without stopping time, and a warning closes by itself when what it warns of starts.
- **Collect bonuses automatically:** the map's bonuses go to the player by themselves, for whoever can't or doesn't want to tap them.
- **Vibration and sounds:** which moment has which is in `docs/design/09-sound.md`. Turning sounds on plays one as proof.
- **Reduce motion** applies to the whole game: panels open in place, screens change without a transition, and nothing pulses or slides.
- **Show the tutorial again** starts the tutorial over with the next era. It rests, greyed, while no tip has been seen or once it has been asked for.

## Copy

`docs/design/07-ui-copy.md` §14 (settings).

## Design

`docs/design/08-landscape-ux.md` §6.12; tokens `docs/design/06-design-system.md`.

- **Layout:** the page strip with back and «Settings»; one centered column, at most 640 wide; rows of 56, name and help at the left and the control at the right. Three options are a segmented control, two are a switch.

## Screens

iOS. In Spanish (the phone's language), then right after choosing English, with vibration off.

| Settings (Spanish) | English, at once |
|---|---|
| ![](settings-and-languages-screens/settings-es.png) | ![](settings-and-languages-screens/settings-english-en.png) |

## How to test

1. Changing the language switches every text at once, without restarting.
2. Turning off «Pause for offers and warnings» lets cards show without pausing.
3. Reduce motion removes pulses, slides and migration dots.
4. Every setting is still there after closing the game.
5. «Show the tutorial again», then a new era: the tips start over. In the era under way nothing changes.
6. Design checks: 667×375 and 932×430; 200% system text; reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Settings have no Save button; every change applies immediately.
