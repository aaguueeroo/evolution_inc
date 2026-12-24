---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[app-shell]]", "[[world-map]]"]
updated: 2026-12-06
---

# Origin pick and start placement

## Behavior

Starting an era: choose an origin, then tap where life begins.

- **Origin pick** (`docs/design/05-ux-ui-spec.md` §5.2): a pager of four origin cards (glyph, name, flavor, trait bias, ability, shines / struggles, start regions); the button follows the visible card; the last origin played shows first.
- **New run:** `GameController.newRun(origin, difficulty)` with a seed from `SeedSource`; the snapshot lists the start regions with their fit (CR-04 `StartRegionView`).
- **Start placement** (`docs/design/05-ux-ui-spec.md` §5.3): the map dims all but the start regions; tapping one opens a peek sheet with its dials, the fit lines and «Place life in {region}»; tapping another region shakes it with a hint. Placing submits `PlaceLife`; the game opens paused on a first run (tutorial beat 1) or running at 1× otherwise.

## Copy

`docs/design/07-ui-copy.md` §3 (origin pick, including the shines / struggles lines) and §4 (placement).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §6.2, §6.3; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §5.2, §5.3; components `OriginCard`, `AppSheet`, `PrimaryButton` (`docs/design/06-design-system.md` §8).

## Screens

iOS, Spanish phone: Fire chosen, then Agujas del Horno (heat and rough ground warned), then the first population.

| Origin pick | Start placement | Placed |
|---|---|---|
| ![](new-run-setup-screens/origin-pick-es.png) | ![](new-run-setup-screens/placement-sheet-es.png) | ![](new-run-setup-screens/placed-es.png) |

## How to test

1. From New era to a placed population in under 30 s (part of E1).
2. Only the origin's start regions accept placement.
3. The fit lines match the snapshot (cold, heat, reach).
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- The fit lines come from `StartRegionView`; never compute fit in the widget.
- **Placement turns into the game without leaving its route:** `PlacementScreen` keeps the map under one `GlobalKey` and hands it to `GameScreen(mapKey:)`. A second map, a `map.reset()` or a cover of zero while placing makes the world jump.
- **The map is made ready before the route is pushed** (`Routes.placement` → `showStartRegions`), never in `initState`: a placement that is still sliding away listens to it.
- `TouchesWhenShown` keeps a double tap from acting on the page it opens. `Routes` wraps the origin pick and the placement in it.
- `MapController.selected` is the only record of the chosen land; the panel, the hint and the outline are derived from it.
- The difficulty chip has no state of its own: it reads and writes `AppSettings.lastDifficulty`, which `newRun` takes.
- The origins' cards are buttons behind one table with their texts, so a row starts at the same height in the four. In a test, a tap on a card's text needs `warnIfMissed: false`.
- Above 130% text: two columns of cards, and the ability's text after them instead of in the bar.
