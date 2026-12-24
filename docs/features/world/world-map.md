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

The world, drawn as a map in landscape: the player's home screen. It is our own invented world, not Earth.

- **Seven lands on a sea** fill the screen, under the strip and round the corner buttons. Each land shows its name, its temperature (color, texture and label, with ▲/▼ when moved from normal), its terrain as peaks and who lives there. Closer in, it also shows the terrain number, the food bar and the size of each population.
- **Moving around:** drag to pan, pinch or double tap to zoom (1 to 3), or use the map view button to zoom in and back to the whole world. The world can't be lost off the screen. A new era and Continue start on the whole world.
- **Tapping a land** selects it and opens its panel ([[region-sheet]]); tapping the sea closes it. The map never changes the world or submits commands. When a panel or a card covers part of the map, the camera moves so the land in question stays in view, and goes back afterwards unless the player moved the map meanwhile.
- **Routes** show how lands connect: a shared border, a strait or a sea crossing. Crossings are the costly ones. Closed routes are dashed with ✕; a route about to change pulses. A flood visibly parts two lands; a land bridge visibly rises.
- **Populations:** circles are the player (with the origin's sign and a ring that tells how well fed they are), triangles up the Pale Drifters, triangles down the Cinder Stalkers. Bigger population, bigger shape. Migration travels along the routes.
- **Bonuses:** a light diamond on a region where the player lives gives a few EP when tapped. One appears when a new region is settled and collects itself if ignored; the others fade. They never change the world. Settings can collect them automatically.
- **Events:** a badge on each land warned or hit, and an effect on the land itself (drought cracks, bloom, eruption glow, blight…).
- **Bonuses:** Evolution Points wait on a land as a light diamond in a ring that empties as their time runs out; a tap takes them, paused too, and they turn into «+5 EP». Those with a plus fade if nobody takes them; those of a region just settled pay themselves. Taking one selects nothing and closes nothing. The first one ever says «Tap to collect». A setting collects them all at their last moment.
- **Accessibility:** the map is also a list of region buttons in content order, each followed by its bonus, which is announced once when it comes and again when it is collected. Reduce motion replaces everything that travels or pulses with still marks.

## Copy

`docs/design/07-ui-copy.md` §6 (dial and band labels, region and route labels), §17.3 (bonuses).

## Design

`docs/design/08-landscape-ux.md` §3 (camera and gestures), §4 (what the map shows) and §5 (`map.json`); tokens in §8 and `lib/theme/map_tokens.dart`. Mockups: `docs/design/ux/landscape/` 01, 02, 03, 24, 27.

## Screens

| First epoch, 667×375 | Zoomed in |
|---|---|
| ![](world-map-screens/map-start.png) | ![](world-map-screens/map-zoom.png) |

| Late in an era | The same on a large phone, 932×430 |
|---|---|
| ![](world-map-screens/map-late.png) | ![](world-map-screens/map-late-en.png) |

## How to test

1. Whole world at 667×375 and 932×430, English and Spanish, text at 100% and 130%: every name and temperature reads, nothing covers a name, no land under the corner buttons.
2. Drag, pinch, double tap (on every land, with and without reduce motion), map view button: the point under the fingers stays there; ending a pinch doesn't throw the map; the world can't be lost.
3. Tap each land near its coast, near a border and at zoom 3; tap the sea.
4. Select every land with its panel: it stays in view; closing returns the camera, unless the map was moved meanwhile. The same with a card, also with the World panel open.
5. Epoch 8 (Land Bridge) and 15 (Great Flood): warned, then the bridge rises; the border floods and comes back.
6. The Long Winter shows Glacial on Pale Crown and ▼ everywhere. Each event of 08 §4.7, warned and active.
7. Bonuses (§4.8): take one while running, paused, at 4×, zoomed and beside a panel; tap it twice fast; put two fingers on it; start a drag on it; lift the finger just as it runs out; let one fade and a new-region one pay itself; three species, a badge and a bonus on one land. The tip shows only the first time ever.
8. A whole era zoomed in, at 4×: nothing flickers, no error in the log.
9. 60 fps at 4× on a mid-range phone; the map sleeps while paused (E9).
10. Reduce motion, a color-blind simulation, VoiceOver and TalkBack.

---

## Context for agents

**Where things are.** `lib/app/map_controller.dart` is the only contract between the screens and the map. The camera is `lib/game/map_camera.dart` (pure math) and `map_camera_driver.dart` (motion, requests, what it publishes). What a snapshot looks like is `map_scene.dart`; where it stands on screen, `land_spots.dart`; the painters only draw. The drawing has three layers: Flame (ground, routes, migration), the labels (`map_labels.dart`), and `map_marks.dart` above them (populations, badges, bonuses, hail). The bonuses (in code, «pickups») are `pickup_marks.dart`: the snapshot says which there are, the events how each one went. The map reports a tapped one in `MapController.pickup` and the game screen submits `CollectPickup`.

**What breaks easily**

- **Notify only from the ticker.** `zoom`, `layout` and `moved` are published from `MapCameraDriver.update`. Screens write `cover` and `selected` while they build, so notifying from those listeners throws. Flame also calls `update(0)` while building: it is ignored on purpose.
- **A panel never changes the zoom.** Zoom 1 fits the area without a panel, and the difference between the left and right `cover` is read as the panel's width: the side insets a screen passes must be equal when no panel is open.
- **Camera moves made for a panel or a card are undone** when it closes, unless the player moved the map meanwhile. The panel and the card each keep their own way back, because a card can come and go while a panel is open.
- **What a camera request asks wins over a finger on the map:** it ends the drag.
- **Only a one-finger drag carries on by itself.** Two fingers never leave at the same instant, so the end of a pinch looks like a fast drag.
- **A double tap goes to the map point of its first tap,** not to the place on the screen: the first tap can open a panel and move the camera.
- **The second tap of a double tap is the map's,** also where the first one has just opened a panel or moved a button. Whatever opens or moves over the map after a tap on it goes inside `MapFirst` (`lib/ui/widgets/map_first.dart`), which leaves that one touch, there, to the map; the rest of the panel works at once. The news line passes over the map by itself, so its `MapFirst` (`bonuses: true`) also leaves a touch on a bonus to it.
- **Show a Flame game with `QuietGame`,** never `GameWidget`: Flame's widget takes the focus and keeps every key, so Tab would never reach a button.
- **What a tap means is settled when its finger lands,** and a double tap is told by the touches' own times (first up to second down), never by a timer: on a busy phone timers run late. In tests, `tapAt` says time zero every time: use `touchAt` (`test/ui/test_app.dart`) on the map.
- **A touch that had two fingers is never a tap,** whichever lifts last.
- **A double tap is two near taps** (40 pt). Flutter's own reach (100 pt) takes two quick choices of neighboring lands as one double tap.
- **Names keep their size at every zoom,** so what fits must be checked at zoom 1 on 667 × 375, in Spanish, at 130% text: a two-line name pushes its chip and marks down. `world_map_test.dart` compares the real rectangles: run it after touching an anchor in `map.json`.
- **A bonus's touch area (48 × 48) wins over its land's,** and more quick taps on one just taken do nothing: they must not open the land or zoom. Nor must a touch on one that ends under the finger or is still fading out.
- **A screen reader is told of a bonus once, when it comes** (`_say`), not by a live region on its button: that is read again each time the map comes back from under another screen.
- **No bonus stands under the news line at zoom 1** (M-07: anchors above y 363). `map_bonuses_test.dart` checks it with the real line, on three phones.
- **The camera's limits** are in `MapFrame.clamp`: the world's box with a margin of sea, and the middle of the view inside `MapWorld.heartland`. Every hand movement goes through it, so it must stay continuous: a limit that depends on more than the pose makes the map jump.
- **Three species draw at 80%** (`crowdScale`). Cinder Terraces and Furnace Spires have no room to spare: moving any of their anchors breaks the overlap test.
- Shapes encode species; a new species type needs a new shape.

**Performance**

- The ground (sea, lands, routes at rest) is recorded once in a `Picture` and replayed; only the camera, the scene, the selection, the highlight, a shake or a fade records it again. Anything that moves on its own must be drawn outside it.
- Textures are small tiles repeated by a shader, made once per pixel ratio. Never hatch line by line, and never make them with `toImageSync`: its GPU images aborted the engine now and then (Skia renderer) when released while a frame was drawn.
- Names and chips are widgets in a `Flow` placed while painting: moving the camera neither rebuilds nor lays them out.
- The scene is computed once per snapshot, never per frame. The engine sleeps when the game is paused and nothing moves.
- Laid-out texts are cached and dropped only between frames (`MarkPainter.startFrame`): a painter still in use must never be disposed.
