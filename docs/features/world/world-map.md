---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[app-shell]]"]
updated: 2026-12-24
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

`docs/design/08-landscape-ux.md` §3 (camera and gestures), §4 (what the map shows) and §5 (`map.json`); tokens in §8 and `lib/theme/map_tokens.dart`. Mockups: `docs/design/ux/landscape/` 01, 02, 03, 24, 27. Pickups (§4.8) are not built: the engine has none yet.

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

**Where things are.** `lib/app/map_controller.dart` is the only contract between the screens and the map. The camera is `lib/game/map_camera.dart` (pure math) and `map_camera_driver.dart` (motion, requests, what it publishes). What a snapshot looks like is `map_scene.dart`; where it stands on screen, `land_spots.dart`; the painters only draw. The drawing has three layers: Flame (ground, routes, migration), the labels (`map_labels.dart`), and `map_marks.dart` above them (populations, badges, hail). Pickups go at the comment in `WorldMapGame.renderMarks`, at `LandSpots.pickup`.

**What breaks easily**

- **Notify only from the ticker.** `zoom`, `layout` and `moved` are published from `MapCameraDriver.update`. Screens write `cover` and `selected` while they build, so notifying from those listeners throws. Flame also calls `update(0)` while building: it is ignored on purpose.
- **A panel never changes the zoom.** Zoom 1 fits the area without a panel, and the difference between the left and right `cover` is read as the panel's width: the side insets a screen passes must be equal when no panel is open.
- **Camera moves made for a panel or a card are undone** when it closes, unless the player moved the map meanwhile. The panel and the card each keep their own way back, because a card can come and go while a panel is open.
- **What a camera request asks wins over a finger on the map:** it ends the drag.
- **Only a one-finger drag carries on by itself.** Two fingers never leave at the same instant, so the end of a pinch looks like a fast drag.
- **A double tap goes to the map point of its first tap,** not to the place on the screen: the first tap can open a panel and move the camera.
- **A double tap is two near taps** (40 pt). Flutter's own reach (100 pt) takes two quick choices of neighboring lands as one double tap.
- **Names keep their size at every zoom,** so what fits must be checked at zoom 1 on 667 × 375, in Spanish, at 130% text: a two-line name pushes its chip and marks down. `world_map_test.dart` compares the real rectangles: run it after touching an anchor in `map.json`.
- Shapes encode species; a new species type needs a new shape.

**Performance**

- The ground (sea, lands, routes at rest) is recorded once in a `Picture` and replayed; only the camera, the scene, the selection, the highlight, a shake or a fade records it again. Anything that moves on its own must be drawn outside it.
- Textures are small tiles repeated by a shader, made once per pixel ratio. Never hatch line by line, and never make them with `toImageSync`: its GPU images aborted the engine now and then (Skia renderer) when released while a frame was drawn.
- Names and chips are widgets in a `Flow` placed while painting: moving the camera neither rebuilds nor lays them out.
- The scene is computed once per snapshot, never per frame. The engine sleeps when the game is paused and nothing moves.
- Laid-out texts are cached and dropped only between frames (`MarkPainter.startFrame`): a painter still in use must never be disposed.
