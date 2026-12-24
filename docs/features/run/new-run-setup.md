---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[app-shell]]", "[[world-map]]"]
updated: 2026-12-24
---

# Origin pick and start placement

## Behavior

Starting an era: choose an origin and a difficulty, then tap where life begins on the world map.

- **Origin pick:** the four origins side by side, each with its trait, its ability, when it shines and when it struggles. A tap chooses one; the bar below says its ability in full. The last origin played comes chosen.
- **Difficulty:** Gentle, Normal or Harsh, each with a line on what changes. A first era comes on Gentle; once an era has ended, however short, the picker comes on Normal. A level the player picks, before or after, is the one that stays. The score's formula is the same; Best eras keeps one list per level.
- **Placement:** only the lands where that origin can start are lit, with «Start here». A tap opens the land's panel: its conditions, how that life fits there, and «Place life here». A land it can't use shakes, and the strip says why. With a single start land, its panel is already open.
- Placing life turns the same map into the game, without a jump: paused on a first run (the tutorial), at 1× otherwise.
- **Back:** the strip's arrow leaves the step; the phone's back closes the panel first. Nothing is saved until the era has begun.
- Quick double taps never choose, place or leave anything by accident.

## Copy

`docs/design/07-ui-copy.md` §17.4, §17.5 (and §3 for the shines and struggles lines).

## Design

`docs/design/08-landscape-ux.md` §6.2, §6.3.

## Screens

| Origin pick | Difficulty |
|---|---|
| ![](new-run-setup-screens/origin-pick-667-en.png) | ![](new-run-setup-screens/difficulty-667-en.png) |

| Placement | A land's panel (Spanish) |
|---|---|
| ![](new-run-setup-screens/placement-667-en.png) | ![](new-run-setup-screens/placement-panel-667-es.png) |

## How to test

1. From New era to a placed population in under 30 s (part of E1).
2. Every origin on every one of its start lands; every other land refuses, and says so.
3. The panel's lines match what then happens there (cold, heat, reach).
4. Each difficulty: it is the one shown in the menu, the summary and Best eras, and the one offered next time.
5. Double tap on New era, on a card, on «Choose…», on a land and on «Place life here», fast and slow. Back at every step, with the panel open and while the page is sliding.
6. 667×375, 844×390 and 932×430, English and Spanish, text at 100%, 130% and 200%, notch on each side, VoiceOver and TalkBack.

---

## Context for agents

- The fit lines come from `StartRegionView`; never compute fit in the widget.
- **Placement turns into the game without leaving its route:** `PlacementScreen` keeps the map under one `GlobalKey` and hands it to `GameScreen(mapKey:)`. A second map, a `map.reset()` or a cover of zero while placing makes the world jump.
- **The map is made ready before the route is pushed** (`Routes.placement` → `showStartRegions`), never in `initState`: a placement that is still sliding away listens to it.
- `TouchesWhenShown` keeps a double tap from acting on the page it opens. `Routes` wraps the origin pick and the placement in it.
- `MapController.selected` is the only record of the chosen land; the panel, the hint and the outline are derived from it.
- The difficulty chip has no state of its own: it reads and writes `AppSettings.lastDifficulty`, which `newRun` takes. The setting stays null until the player picks a level or an era ends: null reads as Gentle, and `BestEras.onEraEnded` → `SettingsController.eraEnded` then stores Normal. A stored value is always kept, so there is no separate «has finished an era» (OI-63).
- The origins' cards are buttons behind one table with their texts, so a row starts at the same height in the four. In a test, a tap on a card's text needs `warnIfMissed: false`.
- Above 130% text: two columns of cards, and the ability's text after them instead of in the bar.
