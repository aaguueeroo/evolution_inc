---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[app-shell]]"]
updated: 2026-12-06
---

# World map

## Behavior

The schematic world, drawn by Flame from the latest snapshot: the player's home screen.

- **Regions** (`docs/design/05-ux-ui-spec.md` §4): 106 × 88 pt rounded shapes on the three-column grid (`layout`, CR-05) between the HUD and the dock; fill and stroke from the temperature color, frost or heat texture, name label, temperature and terrain chips (moved dials with ▲/▼ and a warning outline), food bar whose track length is the Food dial.
- **Routes:** 3 pt lines; closed routes dashed with ✕; warned changes pulse.
- **Populations:** player circles with the origin glyph and the fed-band ring; Drifters as up triangles, Stalkers as down triangles; area by log₁₀(1 + size); 2 pt dark halo; sizes interpolate between ticks.
- **Migration** dots along routes above the report threshold (arrows with reduce motion); warned-event badges and active-event effects on regions.
- **Selection:** tapping a region sets `SelectionController.selectedRegion` (the map never submits commands); the selected region lifts with an accent outline.
- **Accessibility:** the map is also a list of region buttons in content order with the labels of `docs/design/07-ui-copy.md` §6.

## Copy

`docs/design/07-ui-copy.md` §6 (dial and band labels, region and route labels).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §3–§5; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §4; components `RegionShape`, `PopulationMark`, `RouteLine`, `DialChip`, `FoodBar` (`docs/design/06-design-system.md` §2.3, §8).

## Screens

Epoch 15 of a Water run during the Long Winter (debug preview).

| iOS, Spanish | Android, English |
|---|---|
| ![](world-map-screens/map-ios-es.png) | ![](world-map-screens/map-android-en.png) |

## How to test

1. All seven regions, names and chips fit on a 375 pt phone without overlap; nothing is cut at a 130% text cap.
2. A Long Winter shows Glacial on Pale Crown and moved-dial arrows everywhere.
3. Rendering holds 60 fps at 4×; rendering throttles while paused (E9).
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- **No pinch or pan, ever** (UX-01): if something doesn't fit, shrink chips or margins.
- Shapes encode species; a new species type needs a new shape.
