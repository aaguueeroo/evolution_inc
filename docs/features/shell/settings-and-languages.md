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

The player's preferences, applied at once.

- **Settings** (`docs/design/05-ux-ui-spec.md` §5.16): language (same as the phone, English, Español), pause for offers and warnings (on), collect bonuses automatically (off), vibration (on), sounds (on; effects and ambience together, [[sound]]), reduce motion (same as the phone, on, off), show the tutorial again, about (version, content version). Stored with `SettingsRepository` (`shared_preferences`).
- **Haptics** (`docs/design/06-design-system.md` §6): light, medium, success and error patterns, off with the setting. Which moment has which: `docs/design/09-sound.md` §2, §8.
- **Reduce motion** applies to the whole game (`docs/design/05-ux-ui-spec.md` §6).
- **Decided while building:** reduce motion now also opens sheets in place, changes screens without a transition, and shows the stage moment without its slide (the map, banners, cards and title already followed it). «Show the tutorial again» clears the tutorial beats seen and rests (greyed) until a beat is seen again. The app version comes from a constant a test keeps equal to `pubspec.yaml`, so no plugin is needed. Language names show in their own language («English», «Español»).

## Copy

`docs/design/07-ui-copy.md` §14 (settings).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.12; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §5.16, §6; tokens `docs/design/06-design-system.md` §5–§6.

- **Layout:** header with back and «Settings»; «Language» (headline) with three choice chips that hug their labels and wrap (selected in accent); the switches as full-width rows, the pause and sound ones with their help in caption secondary; «Reduce motion» with three chips; «Show the tutorial again» as an accent text button; the versions in caption secondary at the end.

## Screens

iOS. In Spanish (the phone's language), then right after choosing English, with vibration off.

| Settings (Spanish) | English, at once |
|---|---|
| ![](settings-and-languages-screens/settings-es.png) | ![](settings-and-languages-screens/settings-english-en.png) |

## How to test

1. Changing the language switches every text at once, without restarting.
2. Turning off «Pause for offers and warnings» lets cards show without pausing.
3. Reduce motion removes pulses, slides and migration dots.
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Settings have no Save button; every change applies immediately.
