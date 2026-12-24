---
type: design
document: D8 landscape UX and world map
status: ready to build (CR-06, accepted by Julia 2026-12-22)
owner: Designer
date: 2026-12-22
inputs:
  - docs/design/change-log.md CR-06
  - docs/design/05-ux-ui-spec.md, 06-design-system.md, 07-ui-copy.md
  - assets/data/world.json, assets/data/map.json (this document's geometry)
---

# Evolution Inc. — Landscape and the world map

The game is played in landscape, on a map of a world that isn't ours. This document says how every screen looks and works in landscape. It **replaces the layouts** of `05-ux-ui-spec.md`; what 05 says about behavior, numbers and causes stays unless §9 lists it. Tokens and components come from `06-design-system.md`; new ones are in §8.

Mockups: `docs/design/ux/landscape/*.png`, drawn from the real `map.json` and `world.json` (`node docs/design/ux/landscape/render.cjs`). Where a mockup and this text differ, the text wins. Texts in mockups that aren't in the ARB files yet are placeholders (§10).

## Contents

1. [Who plays, and what follows](#1-who-plays-and-what-follows) · 2. [The frame](#2-the-frame) · 3. [Camera](#3-camera) · 4. [The map language](#4-the-map-language) · 5. [Map data](#5-map-data-mapjson) · 6. [Screens](#6-screens) · 7. [Rules for every screen](#7-rules-for-every-screen) · 8. [New tokens and components](#8-new-tokens-and-components) · 9. [What changes in 05](#9-what-changes-in-05) · 10. [Copy needed](#10-copy-needed) · 11. [Decisions](#11-decisions) · 12. [How to test](#12-how-to-test) · 13. [Context for agents](#13-context-for-agents)

---

## 1. Who plays, and what follows

*A player on the sofa, phone held in both hands, looks over a small world they started, notices the one place that needs them, and acts with a thumb without losing sight of the map.*

1. **The map is the game's home** and is never fully covered while time runs.
2. **Two thumbs:** the two main actions, Genes and World, sit in the bottom corners. What is read, or touched now and then, sits on top.
3. **The whole world in one glance** by default. Zoom adds detail; it is never needed to notice something.
4. **At most five live numbers** on the main screen: epoch, stage, population, EP and, from Society on, the society meter. Everything else opens beside the map.

## 2. The frame

All sizes in pt. **I** = side inset, the larger of the left and right safe-area insets, used on **both** sides, so nothing moves when the phone is turned round. **B** = bottom inset. **M** = side margin = I when there is an inset, otherwise 8.

```
┌ strip 48, full width ──────────────────────────────────────────────────┐
│ 9/24  [Complex life]  640k▼  142 EP            [❚❚ 1× 2× 4×]   [☰]    │
├ era line 3 ────────────────────────────────────────────────────────────┤
│ [Long Winter]                                          ┌───────────────┤
│                                                        │ panel, only   │
│                     THE MAP                            │ when open:    │
│                                                 [⊕]    │ 300 or 340    │
│ [Genes 116×56]     (news line)      [World 116×56]     │ + I           │
└────────────────────────────────────────────────────────┴───────────────┘
```

| Zone | 667×375 (I 0, B 0) | 844×390 (I 47, B 21) | 932×430 (I 59, B 21) |
|---|---|---|---|
| Strip | 0–48, content from x 12 to 659 | 48, content 47–797 | 48, content 59–873 |
| Era line | y 48–51, edge to edge | same | same |
| Free map area (lands fit here) | x 8–659, y 52–367 | x 47–797, y 52–361 | x 59–873, y 52–401 |
| Map scale at zoom 1 (pt per map unit) | 0.65 | 0.66 | 0.74 |
| Genes / World buttons | 116×56, 8 from the bottom, at x 8 / right 8 | bottom 29, side 47 | bottom 29, side 59 |
| Map view button | 48×48, 8 above World | same | same |
| News line | 36 high, 6 from the bottom, centered between the corner buttons, as wide as its text, max 420 (403 here) | bottom 27 | bottom 27 |
| Side panel | 300 | 340 + I | 340 + I |
| Panel height | 51 to bottom | same | same |

- The **sea is drawn edge to edge**, under the notch and the home indicator. Nothing interactive and no label sits in the insets at zoom 1. Panels paint their surface through the inset; their content stops before it.
- **Panel width:** 300 when the screen is under 740 wide, 340 from there on. **Tablets:** 380; the map scale is capped at 1.4; full-screen pages keep their content in a centered 900.
- **Strip:** opaque `surface`, no shadow. It never hides: every place that shows time running has it.

### 2.1 What the strip holds

Left group, in this order, 10 apart (18 from 740 wide): **epoch** (`number`, «/24» in `numberSmall`, secondary), **stage chip** (36 high, `surfaceRaised`, icon 18 + `label`), **population** (`number` + trend arrow 12: up `accent`, down `danger`, flat none), **EP** (`number` + «EP» in `label`). Right group: **speed control** (4 segments of 48×40, touch height 48) and **menu** (48×48).

- **Society meter (stage 3+):** two bars of 34×4 under the stage name, inside the stage chip: cohesion (accent, with the needed-level tick; `warning` below it) and knowledge (`textPrimary`). No second row.
- **Taps:** stage chip → World panel, Stage tab (Society tab from stage 3). Population and EP → Species panel. Epoch is not a button.
- **Speed control:** pause/play · 1× · 2× · 4×. **Pause only pauses**; the segment turns into Play with the `accent` fill. Play resumes at the last speed. Tapping a speed while paused resumes at that speed. The menu is its own button (LX-02).
- **EP gain:** when EP arrive in one go (pickup, stage), a light tag «+5» (`textPrimary` fill, `canvas` text, `numberSmall`) shows right of «EP» for 1.6 s. It is laid over empty space: nothing in the strip moves.
- **If it doesn't fit** (130% text, long Spanish): first the stage chip drops its name and keeps the icon and the meter; then the gaps go to 6. Never smaller text, never a cut number.

### 2.2 The corner buttons

`CornerButton`: 116×56, radius 16, `surface`, 1.5 `outline` border, elevation 1, icon 26 + `label` semibold.

- **Genes:** icon in `accent`. Under the label, two **slot bars** 22×4, one per development slot: empty track = free, filled = progress. Badge (22 high, `accent`): how many genes became affordable since Genes was last opened, when a slot is free; no slot free → a dot without a number.
- **World:** globe icon. Badge: unseen Log entries, cap «9+».
- Pressed: `surfaceRaised`, 120 ms. At 130% text the button grows to 132 wide.

### 2.3 News line

`AppBanner` in a new place: one line of news at a time between the corner buttons, 4 s (8 s above 130% text), icon 20 + `label`, up to two lines (then 48 high); warnings have the 4 pt `warning` left edge. Tap (touch height 48) → the place it names; swipe down → dismiss. It is transient: nothing on the map depends on what's under it, and no name or temperature chip lies there at zoom 1. With a panel open it centers in the space left of the map view button; under 200 pt of room it takes two lines.

### 2.4 World condition chip

While a **world-wide** event is active (Long Winter, Warm Pulse), a chip sits at top left, 10 under the strip: event icon + name, 28 high, `warning` border. Tap (48 target) → Log. It explains at a glance why every temperature shows ▼ or ▲. It holds no number.

## 3. Camera

| Thing | Rule |
|---|---|
| Zoom 1 (default) | The world rectangle of `map.json` fits the **free map area** and is centered: `scale = min(freeWidth / world.width, freeHeight / world.height)` |
| Range | 1 to 3 by hand. Cards may use 0.8–1 for a moment (§6.8) |
| Drag | Pans 1:1, with inertia. The free area can't leave the world rectangle grown by 80 units. At zoom 1 the world gives up to 24 pt and springs back |
| Pinch | Zooms round the fingers |
| Double tap | Zooms to 2 at that point; from any zoom above 1.2, back to 1 |
| Map view button | Always there. At zoom 1 it shows a magnifier «+» and zooms to 2 on the selected region, or the player's largest population; above 1 it shows the whole-world icon and returns to 1. It makes zoom possible with one finger and with a screen reader |
| Tap | On a land → selects it. On the sea → closes the panel and clears the selection. A tap selects at touch-up without waiting for a second tap |
| Touch area of a land | Its outline grown by 8 pt; where two overlap, the nearer outline wins. Every land is at least 64×64 pt at zoom 1 |
| Opening a panel | The free area shrinks to the left of the panel. If the selected land (its bounds + 16 pt) isn't fully inside, the camera **pans** just enough, sideways first; it never changes the zoom by itself. If the land is wider than the free area, its label goes to the center |
| Closing a panel | If the player didn't move the map meanwhile, the camera returns to where it was |
| Turning the phone round | Nothing moves (I is the same on both sides) |
| Motion | `motionMedium`; with reduce motion the camera jumps |
| A new era, or Continue | Zoom 1 |

## 4. The map language

Order from bottom to top: sea → chart grid → shallows → islets → land bridge → lands (fill, texture, event effect, relief, coast) → routes → migration → names and chips → populations → badges → pickups → selection of the active land above its neighbors.

### 4.1 Sea and coast

| Element | Look |
|---|---|
| Sea | Radial gradient from `sea` (#151A33) at the center to `canvas` at the edges |
| Chart grid | 1 pt lines every 100 map units, `outline` at 13%. The page of a field notebook |
| Shallows | Two soft rings round every coast: 20 and 11 pt wide strokes, `shallows` (#7F8CD0) at 10% and 16%, drawn **under all lands together**, so a shared border shows no water |
| Islets | `outline` at 28% over `canvas`, 1 pt coast. No name, no tap |

### 4.2 Lands

- **Fill, coast and texture:** the temperature tokens and textures of 06 §2.3, unchanged: fill 40%, coast 1.5 pt at 85%, texture clipped to the land. The texture keeps its size in pt when zooming.
- **Relief:** at each `relief` anchor, as many peaks as the Terrain dial says (0 to 3): 12×9 pt, 1.5 pt line, `textPrimary` at 50%, up to 1.5× when zoomed. Uplift adds a peak. Decoration that tells the truth: the number is in the panel and, zoomed in, in the chip.
- **Borders:** neighbors on the same continent run side by side with a gap of about 5 units: an ink line, like countries on a map.

### 4.3 What a land shows, by zoom

| | Zoom under 1.5: the whole world | Zoom 1.5 and more |
|---|---|---|
| Name | `mapName` 12, semibold, one line | 14 |
| Temperature | Chip: thermometer + band name; ▲/▼ and `warning` border when moved from normal | same |
| Terrain | Peaks only | Peaks + chip with the number |
| Populations | Shape + fed ring + glyph | 1.25× larger, with the size under each («310k», `chip` 11) |
| Food | — (panel) | Food bar, 5 pt high: track 16 pt per Food step, fill = stock ÷ capacity in `textPrimary` on `canvas` |
| Event badge, pickup, route state, migration | Yes | Yes |

- **Labels keep their size in pt.** Only positions scale. Under the label anchor, the chip sits at its own anchor or 17 pt under the name's center, whichever is lower; marks at theirs or 28 pt under the chip (except where `marks` and `chip` are side by side, as in Furnace Spires).
- **Names (≤ 20 characters):** every land keeps ≥ 116 pt free at its label at zoom 1 on 667×375, and every shipped name fits in one line in both languages (the longest takes about 112). A name wider than its land (a new one, or 130% text) takes two lines, centered on the anchor, and pushes chip and marks down 14 pt; at that size the chip drops its thermometer.
- Name halo: 3 pt `canvas` at 55%, so it reads over textures. Only `textPrimary` on lands.

### 4.4 Populations

Circle = the player, with the origin glyph; triangle up = Pale Drifters; triangle down = Cinder Stalkers (06 §2.2). Radius `min(13, 4 + 3.7 · log₁₀(1 + units))` pt, 3 pt `canvas` halo. Marks stand in a row centered on the `marks` anchor, 9 pt apart, player first. With three species in one land, marks and gaps are 80%, so the badge and the pickup fit too.

**Fed ring** (player): 2 pt, 3.5 pt outside the circle, on a `canvas` track. Full = thriving, ¾ = at capacity, ¼ in `danger` = starving. The length carries the meaning; the ring is `textPrimary`, not teal, so it stands off the circle.

### 4.5 Routes

A route is a line with a **port** (ring, 3.5 radius) at each end, inside the two lands it joins.

| State | Look |
|---|---|
| Open | Solid 2.5 pt line, `routeOpen` (#C3C8E4), on a 6 pt `canvas` casing |
| Open, touching the selected land | 3 pt, `textPrimary` |
| Closed | Dashed 3/5 in `outline`, and a ✕ in a 16 pt `canvas` disc with a `danger` ring at the middle |
| Closes or opens next epoch | Line and ring in `warning`; the disc shows ✕ if it opens, a clock if it closes; pulses (static with reduce motion) |

| Kind (`map.json`) | What the player sees |
|---|---|
| `border` | The two lands touch. **Closed:** the shared border floods: `seam` painted 14 pt wide in `sea`, so the lands visibly come apart (Great Flood on Basin–Flats) |
| `strait` | Narrow water. When the **Land Bridge** opens Drift–Basin, the `bridge` shape rises between the coasts, in `outline` at 55% over `canvas`, under both lands |
| `crossing` | A curved sea lane. All crossings are the costly routes (cost 2), all borders and straits the cheap ones: distance on the map tells the truth |

Lands close to each other without a line are not connected. Routes aren't tappable; the region panel lists them.

**Migration:** three small shapes of the species (4.5 radius, its color, 2 pt halo) travel along the path in the direction of the flow, one trip per 1.6 s. Reduce motion: one still arrowhead at the middle. Air's spores use the same marks on a closed route.

### 4.6 Selection, highlight, dimming

| State | Look |
|---|---|
| Selected land | 3 pt `accent` outline on a 7 pt `canvas` casing, elevation 2 (drawn above its neighbors), its open routes brighter |
| Can start here | 2.5 pt dashed `accent` outline + «Start here» chip (24 high, `accent`) 6 units above the `food` anchor; the rest at 40% |
| Named by a card | Full brightness, 3 pt `warning` outline (offer: none); the rest at 40% |
| Helped or hurt by a gene | The map isn't visible from Genes; the gene pane names the regions instead (§6.6) |
| Refused tap | The land shakes sideways 0.35 s, 6 pt; reduce motion: the hint text changes color once |

### 4.7 Events on the map

**Badge:** 26 pt disc at the `badge` anchor with the event's icon. **Warned** = filled `warning`, icon `onAccent`, pulsing. **Active** = `surface` fill, `warning` ring and icon, still. Two events: the badge shows the newest, with a small «2».

| Active event | Whole-land effect (besides the badge) |
|---|---|
| Drought | Desaturated 55%, crack lines in `canvas` 70% |
| Mineral Bloom | Sparkles, `textPrimary` 38% |
| Eruption | Red-orange glow from the center; chip shows the hotter band |
| Blight | Small rings, `textPrimary` 35% |
| Uplift | One more peak, for good |
| Burning Hail | Streaks fall over the whole map for 1.2 s; reduce motion: badges on all lands for 4 s |
| Long Winter, Warm Pulse | Fills, textures and chips change band; world condition chip (§2.4) |
| Great Flood, Land Bridge | §4.5 |

Fills cross-fade in `motionSlow` when a band changes.

### 4.8 Pickups

A **light diamond in a ring**: neither a circle, nor a triangle, nor a yellow badge. Diamond 24 pt in `pickup` (= `textPrimary`), dark sign inside, on a 34 pt ring that empties clockwise as its time runs out. At the `pickup` anchor of its land. Touch area 48×48, above the land's own.

| Kind | Sign |
|---|---|
| Evolution Points | Plus |
| New region settled | Small teal circle (your species) |

| State | Look | Reduce motion |
|---|---|---|
| Appear | Scales 0.6 → 1.08 → 1 in 220 ms; one soft ring spreads once | Fades in |
| Idle | Still. Only the ring empties | Same |
| Last quarter of its time | 85% size, 55% opacity | Same |
| Collect | Diamond pops (120 ms) and turns into a light «+5 EP» tag that rises 24 pt and fades at 900 ms; the strip shows «+5» at EP for 1.6 s; `hapticLight` | The tag shows in place for 1.2 s |
| Expire (points) | Fades out in 400 ms. No message, no loss | Same |
| Expire (new region) | Collects itself: same tag, no haptic. **This bonus is never lost** (LX-09) | Same |

- While the game is paused the ring stands still, and pickups can still be collected.
- One pickup per land; a new-region pickup replaces a points one, which is collected for the player.
- They never appear on a land under an open card, and never move the camera. If a pickup is off-screen when zoomed in, nothing points to it: pickups are a treat, not a chore.
- Screen reader: §7.3.

## 5. Map data: `map.json`

Display only; no rule reads it. `world.json` stays the source for names, dials, route ends, cost and state. The old `layout` values of `world.json` are no longer read.

```jsonc
{
  "schemaVersion": 1,
  "world": { "width": 1000, "height": 470 },   // map units; origin top left, y down
  "regions": [{
    "id": "pale_crown",                         // same ids and order as world.json
    "outline": [[x, y], …],                     // clockwise points of a closed smooth shape
    "anchors": {
      "label": [x, y],   // center of the name
      "chip": [x, y],    // center of the dial chips
      "marks": [x, y],   // center of the row of populations
      "food": [x, y],    // center of the food bar (drawn 10 pt under it when zoomed)
      "badge": [x, y], "pickup": [x, y],
      "relief": [[x, y], …]                     // 1–4 spots for the terrain's peaks
    }
  }],
  "routes": [{
    "id": "drift_basin",                        // same ids and order as world.json
    "kind": "border" | "strait" | "crossing",
    "path": [[x, y], …],                        // 2 or 3 points, from land a to land b; ends are the ports
    "seam": [[x, y], …],                        // borders only: the shared border
    "bridge": [[x, y], …]                       // only where a land bridge can rise: a closed shape
  }],
  "islets": [{ "outline": [[x, y], …] }]
}
```

- **Smooth shapes:** a uniform Catmull–Rom spline through the points, as cubic Béziers. For points p₀ p₁ p₂ p₃, the piece p₁→p₂ has controls `p₁ + (p₂ − p₀) / 6` and `p₂ − (p₃ − p₁) / 6`. Outlines, bridges and islets wrap round; paths and seams repeat their end points.
- **The loader checks** (and a content test keeps): ids and order equal `world.json`; no outline crosses itself; no two lands overlap (gap ≥ 3 units); each path starts inside `a` and ends inside `b`; every anchor is inside its land; every `border` has a `seam`. The shipped file passes all of them, sampled at 12 points per curve.
- **Reserved corners:** no land enters x < 205 or x > 800 below y 385, where the corner buttons are at 667×375. Names, chips and marks keep above y 410, clear of the news line.

## 6. Screens

### 6.1 Title

*Goal: get back into the era, or start one.* Mockups 17, 18.

- **Background:** the world map without names, chips or populations, 1.15× of zoom 1, drifting sideways ±40 units over 60 s (`titleDrift`; still with reduce motion). Over it, a gradient from `canvas` (left 0–38%) to 15% `canvas` on the right.
- **Left column**, x = 20 (or I + 8), width 292 (320 from 740 wide), centered vertically:
  1. Wordmark (`display`, dot in `accent`) · 2. `titleTagline` (`body`, secondary) · 3. save card (origin glyph 28 in `accent` + `titleSaveCard`, `label`, two lines) · 4. **Continue** (primary, 48) · 5. **New era** (secondary, 48; primary with no save) · 6. row of 48: Best eras · Settings (icon + text).
- **States:** no save (no card, no Continue; the column centers); save; **save error** or **incompatible save**: the message in `body` `warning` with a warning icon takes the card's place, New era is primary. The background never shows the saved world's state.
- **Large text:** the column scrolls, wordmark first. At 200% the tagline stays; the map keeps still.
- **Replace dialog** (`dialogReplaceSave*`): centered `AppCard`, 360 wide, buttons side by side: «Keep playing it» left (secondary), «Start new era» right (destructive).
- **Reader:** wordmark, tagline, save card (one element), Continue, New era, Best eras, Settings. The map is decoration.

### 6.2 Origin pick, with difficulty

*Goal: compare four beginnings and take one.* Mockups 08, 09, 26.

```
[‹  Choose your origin                      (Difficulty  Normal ⌄)]   strip
[ Air ]  [ Fire ✓ ]  [ Earth ]  [ Water ]                            four cards
[Heat Feeding: what it does, 2–3 lines]        [ Choose Fire ]       68 + B
```

- **Cards** (`OriginCard`, new layout): equal columns, 8 apart, side margin 12 (or I), from y 56 to 72 + B above the bottom. Inside, 10 padding (14 from 740 wide): glyph 28 + name (`headline`), trait icon + short name «Heat +1» (`label`), ability icon + name (`label` semibold), **Shines when** and **Struggles when** (heading `caption` semibold secondary, text `caption` in `textPrimary`). Same rows at the same height in the four, so eyes compare across.
- **Selected:** 2 pt `accent` border, `accent` 10% fill, ✓. The whole card is the button. First time: Air is selected; later, the last origin played.
- **Bottom bar:** the selected origin's ability, name in semibold + description (`label`, up to 3 lines); on the right the primary button «Choose Fire», 180 wide (220).
- **Difficulty:** a chip in the strip, `Difficulty` + the current level + ⌄, 36 high in a 48 target. It opens a 320-wide card under it over the scrim: three rows of 60 (name, one line that explains it, ✓ on the current). Tapping a row chooses and closes. Default Normal; it remembers the last one. A setting with a good default stays out of the way of the real choice (LX-06).
- **Flavor and start regions** leave the cards: the next screen shows the regions on the map; flavor is in the Species panel.
- **Overflow** (Spanish on 667, large text): the four cards scroll together vertically under a 16 pt fade; above 130% they become a 2×2 grid.
- **Reader:** back, title, difficulty («Difficulty, Normal, button»), cards («Fire, 2 of 4, selected», then its texts), ability, Choose.

### 6.3 Placement

*Goal: choose where life begins, on the world itself.* Mockups 10, 11.

- **Strip:** back · `placementTitle`; at the right the hint `placementHint` (`label`, secondary).
- **Map** at zoom 1 from the first frame. Eligible lands bright, dashed `accent` outline and «Start here»; the rest at 40%. Pan and zoom work. No corner buttons, no populations.
- **Tap an eligible land →** selected outline; side panel: name (`title`), dial chips, **fit line** (`body` semibold: `accent` when good, `warning` with the cold or heat icon when not), reach line if under 100%, the region's description; pinned at the bottom the primary button `placementPlace` («Place life here»).
- **Only one eligible land:** it is already selected and its panel open.
- **Tap another land:** it shakes and the hint becomes `placementNotStart` in `warning` with an icon, for 4 s; the panel closes.
- **Place:** the panel leaves, the first circle grows in the land (`motionSlow`), the strip changes to the game's. The world doesn't jump: it's the same map.
- **Reader:** back, title, hint, eligible regions first («Cinder Terraces, you can start here, Hot, Broken, food 3»), then the panel. Other regions are read as «not available».

### 6.4 Game

*Goal: see the world, notice what needs a decision, act.* Mockups 01, 02, 03, 25, 27. Frame in §2, map in §4.

| State | What shows |
|---|---|
| Running | As drawn |
| Paused by the player | Play segment filled; a «Paused» chip (`hudPaused`, 28 high, `surface`) centered 10 under the strip; migration and pulses stand still. The map isn't dimmed: pausing to look is normal play |
| Card open | §6.8 |
| First seconds of an era | One circle, 50 EP, Genes badge |
| Extinct | The lands lose color over 2 s (reduce motion: at once), then Summary |
| Era over | The era line reaches the end, `motionSlow` fade, Summary |
| Continue | Opens paused, zoom 1 |

- **Era line:** 3 pt; done in `accent`, the rest `outline` 40%; warned climate events as 3×9 `warning` ticks.
- **Stage moment** (mockup 28): a card 400 wide (440), 8 under the strip, slides down, 3 s, `accent` border: stage icon 32, name (`title`), what opened (`label`). Tap → World panel, Stage tab. It covers only the north of the map and never the corners.
- **Back** (Android gesture or button): closes card → panel → selection → opens the menu.

### 6.5 Region panel

*Goal: understand one place: its conditions, who lives there and why numbers move.* Mockups 04, 05.

One scrolling page, no detents: what matters most is on the first screenful.

1. **Header** (stays while scrolling): name (`title`, up to 2 lines) · close (48).
2. **Warned or active event:** line with icon and `warning` edge: «Drought next epoch» / «Drought · ends in 1.2 epochs».
3. **Dial chips** (28 high, wrap): temperature, terrain, food; `warning` border and ▲/▼ when moved.
4. **Food bar** 6 pt + «Food 62%».
5. **Who lives here:** a card per population, the player's first: shape · name · size · trend; fed band (ring + word) · «Why?». **The player's «Why?» is open by default**, its causes signed and adding up; rivals' closed. Under the causes: fit, reach, food received (`caption`).
6. **Conditions**, only dials moved from normal: now, normal, cause.
7. **Routes:** a 48 row per neighbor: name · «open» / «closed» / «closes next epoch» · chevron → selects that region (the camera follows).

- **States:** nobody of yours (`regionEmpty`); you left it (`regionLost` + causes); rivals only; at capacity (help line the first time); moved dials; long Spanish names.
- **Another land tapped with the panel open:** the panel stays, its content cross-fades (120 ms), the scroll returns to the top.
- The panel is not modal: map, strip and Genes keep working, time keeps running. It slides in from the right (`motionMedium`; reduce motion: fades).

### 6.6 Genes

*Goal: decide the next gene, seeing the tree and what the gene does at once.* Mockups 06, 07.

```
[‹  Genes          Developing: 1 of 2   [Survival | Body | Mind]   142 EP]
[tier 1 → tier 2 → tier 3 → tier 4            ]│ gene pane 264 (300 + I)
[one chain per row                            ]│ [Develop for 92 EP]
```

- **Full screen. The game pauses while Genes is open** and resumes at the previous speed (LX-01).
- **Tree:** tiers are **columns, left to right**; chains are rows. Node 114–144 wide (`(width − 36) / 3`), 70 high (76 from 400 high), 18 between columns, 8 between rows. Four rows fit without scrolling.

  | Tree | Rows, top to bottom |
  |---|---|
  | Survival | Ember Skin → Heat Vents → Furnace Core · Tempered Hide (tier 2, from both sides) · Frost Lattice → Ice Mantle → Glacier Core · Slow Burn → Thrift Cells → Quiet Metabolism |
  | Body | Rowing Cilia → Stride Frame → Cliff Grip · Trail Song (tier 3, from Stride Frame; chip «+ Signal Glow») · Stone Sinew → Basalt Bulk → Crag Plates |
  | Mind | Echo Loops → Thought Web → Far Mind · Kin Bonds → Rooted Kin · Common Larder (tier 3, from Kin Bonds; chip «+ Thrift Cells») · Signal Glow → (gap) → Chorus. Spark Nodes sits in column 1, centered over the rows, linked to the three tier 2 genes |

  Mind has four columns: under 740 wide the tree scrolls sideways, opens showing the last revealed column, and a 16 pt fade marks the cut side.
- **Node** (`GeneNode`, new layout): name (13/16, up to 2 lines) on top; bottom row: status left (11/14), trait icon 14 + level right.

  | State | Look | Status |
  |---|---|---|
  | Affordable | `outline` border | «46 EP», `accent`, semibold |
  | Not affordable | same | «46 EP», secondary |
  | Blocked | name and status secondary, lock | «Locked» (the pane says why) |
  | Unknown | dashed, «?» | — |
  | Developing | 22 pt progress ring round the trait icon | «0.4 epochs» |
  | Developed | `accent` 20% fill and border, ✓ | «Developed» |
  | Dropping | ring in `warning`, emptying | «0.3 epochs» |
  | Combination | double border | as its state |
  | Selected | 2 pt `accent` ring, 2 pt away | — |

- **Pane** (`surface`, scrolls; action pinned):
  1. Name (`headline`) · 2. effects card (icon + signed text; food need secondary) · 3. **fit now:** ▲ Helps 3 · ● No change 1 · ▼ Hurts 0 (12, semibold); tapping it opens the names of the regions under it · 4. event line when a climate event is warned («Ready before Long Winter starts») · 5. **Good when**, **Bad when** · 6. permanent line (combinations) · 7. flavor (italic) last.
  - **Action, by state:** affordable → primary, two lines: `geneDevelop` + «Ready in 1.0 epochs» (11). Not possible → the same button disabled, its label is the reason. Developing or dropping → 6 pt progress bar + «Ready in 0.4 epochs», no button. Developed → secondary `geneDrop`; required by another → `geneRequiredBy` as text. Unknown → «Not found yet» + one line on how genes are revealed.
  - After Develop the player **stays here**: the node's ring starts, the pane shows the progress, EP drop, `hapticLight`.
- **Nothing selected** (on opening): the pane shows **Your species**: origin and ability, the 8 traits with pips, upkeep, EP income. Same content as the Species panel. Tapping empty tree space returns to it. `genesNextAffordable` or `genesSlotsBusy` sits on top of it.
- «See genes» on a card opens the right tree with the first useful gene selected.
- **Large text:** nodes follow text up to 130% and grow in height (the tree scrolls); the pane goes to 200%.
- **Reader:** back, title, slots, tabs, EP; nodes by row then column («Thrift Cells, Efficiency level 2, 92 EP, affordable, needs Slow Burn»); then the pane. Focus moves to the pane's name when a node is activated.

### 6.7 World panel and Species panel

Same slot and width as the region panel; one panel at a time.

**World** (mockups 15, 16): tabs `Stage · Society · Log` (40 high in 48) + close. The World button opens Log when it has a badge, otherwise the last tab used. A dot on the Log tab marks unseen entries.

- **Stage:** current stage (icon, `headline`); «Next: Society»; checklist from `stageProgress`, 48 rows: ✓ or an empty ring, what is needed, what you have, chevron → Genes on that trait. Civilization reached: `stageCivSince`.
- **Society:** status (icon + `headline`); cohesion line, bar with the needed mark, signed terms; knowledge bar and rate; the tip. **Before stage 3:** what a society needs, with a link to the Stage tab.
- **Log:** as today: groups by epoch, `LogTile` cards. A line about a region selects it and swaps to its panel. Empty: `logEmpty`.

**Species** (from population or EP): origin and ability, traits, upkeep, income, developing now (05 §5.8), as one scrolling column.

### 6.8 Cards that point at the map

Mockups 12, 13, 14.

- **Place:** card at the right, 290 wide (330), 12 from the edge (I + 16), centered between the strip and the bottom, max height = that space less 16; the text scrolls, the buttons don't. Two buttons side by side: secondary left, **primary right**, under the thumb.
- **Pointing:** no full scrim. Lands the card is about stay bright with a `warning` outline; everything else drops to 40%. The camera brings them into the space left of the card (zoom 0.8–1 if needed), then returns when it closes. For a route, a 16 pt `warning` ring marks its middle. Map, strip and corner buttons don't react while a card is open.

| Card | Bright on the map | Content |
|---|---|---|
| Route event (Great Flood, Land Bridge) | Its two lands + the route | «Next epoch», icon + name, text, `warning.genes` · `warning.ok` |
| World event (Long Winter, Warm Pulse, Burning Hail) | Every land, no outline; the camera doesn't move | Same + the tutorial's tip the first time |
| Rival arrives | Lands its kind can enter, when the snapshot says so; otherwise every land | Its triangle, name, description · one button |
| Free mutation | Your regions it helps | Gene, effects, fit now, «Comes with», timer · Decline · Accept. Blocked: the reason + Close |
| Civilization | Your lands | Centered, 420 wide, `accent` border, society icon 48, text · End the era now · **Keep going** |

- `motionMedium`: slides 24 pt from the right and fades in; reduce motion: fades.
- With «Pause for offers and warnings» off, the same card shows while time runs; the offer's timer moves.
- One-region warnings stay as news + badge; tapping opens the region panel.
- **Reader:** focus goes to the card's title; it reads which regions («Brimming Basin, Glare Flats»).

### 6.9 Menu

Mockup 21. Opened with ☰: pauses. Centered card 520 wide (560) over the 60% scrim, two columns. Left: «Paused», origin · difficulty, epoch · stage; at the bottom «End this era» (`danger` text, 48), far from the thumb's path. Right: **Resume**, How to play, Settings, Save and quit (48 each, 8 apart). A tap outside, back or ✕ closes the menu and returns to the state before it: a game the player had paused stays paused. Only **Resume** plays a paused game (LX-02). Confirmations as in 6.1.

### 6.10 Summary

Mockups 19, 20. The map behind at 16%, as the era left it.

- **Left** (0.8 of the width): tier icon 30 + name (`display`; `danger` for Extinct), story (`body`, secondary), «Score», the number (`score`, 48/54), rank note (`accent`).
- **Right** (1): card with the three parts (rows of 36–40), the 24-epoch timeline (cells 14 high, climate epochs in their temperature color **and** marked with the event's icon above), facts (`caption`: origin · difficulty · seed · genes).
- **Bottom bar** 64 + B: «Back to title» (text) at the left; Best eras (secondary, 150) and **New era** (primary, 180/220) at the right.
- **Large text:** both columns become one scrolling page; the bar stays.
- **Read only** (from Best eras): strip with back and the tier's name; no rank note, no bar.

### 6.11 Best eras

Mockup 22. Strip: back, title, filters (All + 4 origins; icon only under 740 wide; 36 high in 48 targets, selected in `accent`). Rows of 60 on `surfaceRaised`, full width, max 900: rank · tier icon · «4,862 · Civilization» over «Epoch 24 · peak 812k» · origin glyph · date · chevron. Tap → read-only summary. Empty: text and «Start an era», centered. **One difficulty at a time** (spec DIFF-4): a three-segment switch Gentle · Normal · Harsh at the right of the strip (segments 36 high in 48 targets, selected in `accent`), opening on the level of the last era played; the origin filters apply inside it, and the empty state names the level. Records without a difficulty (older ones) are Gentle (DIFF-5).

### 6.12 Settings and How to play

- **Settings:** strip with back; one column centered, max 640; rows of 56, label and help left, control right. Choices with three options are segmented controls (Language, Reduce motion). Order: Language · Pause for offers and warnings · Vibration · (Sound, when it ships) · Reduce motion · Show the tutorial again · version.
- **How to play:** strip with back; six cards in a 3×2 grid (2×3 under 740 wide or above 130% text), each: 40 icon tile, bold lead-in, text. Scrolls.

### 6.13 Coach marks

Mockup 23. `CoachMark` 270 wide, `accent` border, pointer toward its target, «Skip tutorial» left, **Next** right (48 targets). It never covers its target, the corner buttons, or the land it speaks of. Preferred side: right of the target; left if there isn't room; above for the corner buttons; below for the strip.

| # | Points at | Side | While it shows |
|---|---|---|---|
| 1 | The first circle | Right (left for Flats, Terraces) | Paused, zoom 1 |
| 2 | Genes button | Above, aligned left | Paused |
| 3 | The new population | Right or left | Running |
| 4 | Stage chip | Below | Running |
| 5 | Inside the first climate card, above its buttons | — | Paused |
| 6 | Stage chip (its meter) | Below | Running |

Pickups need no beat: the first one ever shows its tag «Tap to collect» under it, once.

### 6.14 Errors

- **Content error:** `canvas`, centered column of 420: warning icon 32, title, text (existing copy), no map.
- **Save error while playing:** a news line in warning style, for 8 s, repeated on the next failed autosave: «Your era couldn't be saved.» Playing goes on. After «Save and quit» fails, a dialog: try again, or quit without saving.
- **Save that can't be opened:** on the Title (6.1).

## 7. Rules for every screen

### 7.1 Layout

- Full-screen pages use the same 48 strip: back (48×48 at M) and title. Confirming actions are at the bottom right.
- Nothing loads visibly: the map's geometry is parsed at start. No spinners.
- Nothing scrolls sideways except the Mind tree on small phones.

### 7.2 Text size

Strip, corner buttons, map labels and gene nodes follow the system's size up to 130%; everything else to 200%. A panel keeps its width and scrolls; pinned buttons may take two lines. The region panel's name can take two lines.

### 7.3 Accessibility

- **Targets:** 48×48 minimum; lands 64. 36-high chips have 48 of touch height.
- **Contrast (checked):** `routeOpen` on sea 10.3, on every land ≥ 3.3; `accent` and `warning` on every land ≥ 3.2, always on a `canvas` casing or halo; coasts on sea 3.3–10.5; `outline` on sea 3.4; texts on lands ≥ 5.0; `canvas` sign on `pickup` 17.0; `onAccent` on `warning` 10.0.
- **Never color alone:** temperature (texture + word), routes (dash + ✕), species (shape), fed (ring length + word), events (icon + effect), pickups (diamond + sign), selection (thickness + lift).
- **Screen reader order on the game:** epoch, stage (with society), population, EP, speed, menu, world condition, **map** (regions in `world.json` order, each followed by its pickup if any), Genes, World, map view, news (live region, polite). With a panel open, the panel comes right after the region that opened it.
- A pickup is announced once, politely: «Bonus in Chill Drift, 5 Evolution Points». It is a button with that label.
- Gestures always have a one-tap way: zoom (map view button), pan (selecting a region from the reader or from the panel's routes brings it into view), dismiss (close, or the news leaves alone).

### 7.4 Motion

06 §5, plus: camera moves and panels `motionMedium`; with reduce motion nothing slides, pulses, drifts, flies or zooms: only fades of 120 ms, or instant changes.

## 8. New tokens and components

| Token | Value | Use |
|---|---|---|
| `sea` | #151A33 | Center of the sea; flooded borders |
| `shallows` | #7F8CD0 | Coast rings (10%, 16%) |
| `routeOpen` | #C3C8E4 | Open routes and ports |
| `pickup` | = `textPrimary` | Pickups, gain tags |
| `score` | Space Grotesk 48/54, 600 | The score on the summary |
| `stripHeight` / `eraLine` | 48 / 3 | Replace `hudHeight`, `hudHeightSociety`, `dockHeight` |
| `cornerButton` | 116 × 56, radius 16 | Genes, World |
| `panelWidth` | 300 · 340 (≥ 740) · 380 tablets | Side panels |
| `cardWidth` | 290 · 330 (≥ 740) | Cards that point |
| `buttonHeight` | 48 (was 52) | Landscape height is scarce |
| `geneNode` | 114–144 × 70 · 76 | §6.6 |
| `motionPickup` | 900 ms | Collected tag |

| Component | What it is |
|---|---|
| `GameStrip` | §2.1; replaces the HUD |
| `CornerButton` | §2.2; replaces `DockButton` |
| `SidePanel` | §2, §6.5; replaces `AppSheet` in the game |
| `PointingCard` | §6.8; `AppCard` docked right |
| `MapViewButton`, `WorldConditionChip` | §3, §2.4 |
| `LandShape`, `CoastRings`, `ReliefMarks`, `RoutePath`, `PickupMark` (Flame) | §4; the first replaces `RegionShape`, the fourth `RouteLine` |
| `DifficultyPicker` | §6.2 |
| Icons | World (globe with two bands), Menu (three lines), Zoom in, Whole world (frame with a dot) |

Reused: `SpeedControl`, `StageChip` (now holds `SocietyMeter`), `EraBar`, `DialChip`, `FoodBar`, `FedBandChip`, `PopulationRow`, `CauseList`, `EffectList`, `FitPreview`, `GeneNode`, `TreeConnector`, `AppBanner`, `StageMoment`, `CoachMark`, `OriginCard`, `TimelineStrip`, `LeaderboardRow`, `LogTile`.

## 9. What changes in 05

| 05 | Now |
|---|---|
| §1 one thumb, portrait; §2 orientation | Two thumbs, landscape both ways |
| §3 sheets with three heights; cards in the lower half | Side panels; cards at the right that point |
| §4 rounded rectangles, food bar and terrain chip always shown | §4 here |
| §4 layout, §5.4 «pinch and pan are not used», §11 «never add zoom» | §3 here. The whole world is still the default view |
| §5.1–§5.17 layouts | §6 here; their states and data stay |
| §5.4 pause opens the menu | Pause only pauses; menu has its button |
| §5.7 Gene sheet closes after Develop | The pane stays |
| §7 where coach marks point | §6.13 |
| §8 gene nodes 104×76; UX-07, UX-17 | §6.6 |
| UX-01 no tab bar, the map is the only place | Stays; Genes is now a full screen |
| UX-15 three-column grid (CR-05) | Replaced by `map.json` |
| UX-16 meter in a second row | Meter inside the stage chip |

Unchanged: UX-02 to UX-06, UX-08 to UX-14, and 05 §6.

## 10. Copy needed

New or changed texts, for the writer; both languages. Limits in characters. All other texts use their existing keys.

| Key (proposed) | Where | Purpose | Limit |
|---|---|---|---|
| `dockWorld` | Corner button, World | The panel with stage, society and log | 9 |
| `a11yWorldBadge` | World button | «World, 3 new entries» | — |
| `a11yGenesSlots` | Genes button | «1 of 2 genes developing, 60%» | — |
| `worldTabStage`, `worldTabSociety`, `worldTabLog` | World panel tabs | Tab names | 9 |
| `societyNotYet` | Society tab before stage 3 | What a society needs, one line | 90 |
| `societySeeStage` | Same | Link to the Stage tab | 24 |
| `placementPlace` (changed) | Placement button | Place life here, without the region's name | 24 |
| `placementHint` (check) | Placement strip | Now beside the title | 40 |
| `placementNotStart` (check) | Same place | Why that land can't be used | 44 |
| `difficultyLabel` | Origin strip chip | The word «Difficulty» | 11 |
| `difficultyGentle`, `difficultyNormal`, `difficultyHarsh` | Picker, menu, summary, Best eras | Names | 10 |
| `difficultyGentleHelp`, `difficultyNormalHelp`, `difficultyHarshHelp` | Picker | What changes in each | 60 |
| `a11yDifficulty` | Chip | «Difficulty, Normal» | — |
| `geneLockedNode` | Gene node, blocked | One word | 10 |
| `geneUnknownHelp` | Pane of an unknown gene | How genes are found | 90 |
| `geneHelpsIn`, `geneHurtsIn` | Pane, fit now, opened | The regions helped and hurt | 90 |
| `a11yMenu` | ☰ | «Menu» | — |
| `a11yZoomIn`, `a11yWholeWorld` | Map view button | What the tap does | — |
| `a11yWorldCondition` | Condition chip | «Long Winter over the whole world» | — |
| `pickupGain` | Collected tag, strip | «+5 EP» | 8 |
| `pickupFirstTip` | Under the first pickup ever | Tap to collect | 20 |
| `a11yPickup`, `a11yPickupSettled` | Pickup | Bonus in {region}, {ep}; new-region bonus | — |
| `bannerSettled` (changed) | News | New region, without the EP: the pickup gives them | 60 |
| `tutorial3` (check) | Beat 3 | «A new region gives EP» now comes as a pickup | 90 |
| `tutorial4`, `tutorial6` (check) | Beats 4, 6 | «Tap here» points up, at the stage chip | 90 |
| `saveFailed` | News, when an autosave fails | What happened, calm | 60 |
| `saveFailedTitle`, `…Body`, `…Retry`, `…Quit` | Dialog after Save and quit fails | Try again, or quit and lose what's since the last save | 28 / 110 / 22 / 22 |
| `summaryFacts` (changed) | Summary | Add {difficulty} | — |
| `howto1`–`howto6` (check) | How to play | Mention dragging, zooming and pickups | 120 |

No longer used: `dockLog`, `a11yLogBadge`, `a11yOriginPager`, `genesYourSpecies` as a link, `blockedNeedsNode`, `blockedStageNode`, `blockedMaxedNode`, `blockedSlotsNode`, `blockedEpNode`, `a11yHudSociety` as its own element (joins the stage chip).

## 11. Decisions

| ID | Decision | Why |
|---|---|---|
| LX-01 | The game pauses while Genes is open | It is the only place that hides the whole map; events can't happen unseen. Commands already apply while paused, so no rule changes; development progress shows but doesn't move until you leave |
| LX-02 | Pause only pauses; the menu has its own button | Pausing to look around is the commonest move in the genre; a menu over the map defeats it |
| LX-03 | The whole-world view shows name, temperature, populations, badges, pickups, routes. Terrain as peaks; food and numbers only zoomed or in the panel | Seven lands stay readable at 667×375; nothing that needs a decision hides behind zoom |
| LX-04 | Panels always at the right | One place to learn; the camera moves the map, not the panel |
| LX-05 | One map view button, always there | Zoom needs a one-finger way; a permanent button doesn't pop in and out |
| LX-06 | Difficulty is a chip on the origin screen, not a step | No extra screen per era; each level is explained where it's chosen |
| LX-07 | The society meter lives in the stage chip | One row, five numbers, and both open the same panel |
| LX-08 | Cards point by lighting lands and moving the camera, without a scrim or a line | A line crossed names; light is enough |
| LX-09 | Points pickups fade; the new-region bonus collects itself when its time ends | Settling is earned: today it is paid at once, and players who can't tap in time mustn't lose it. **The rules (01, EP-2) must say so** |
| LX-10 | Node status is one short line; the reasons are in the pane beside it | They are on screen together; short Spanish nodes |
| LX-11 | Pickups are light diamonds | Circles, triangles and yellow are taken |
| LX-12 | Costly routes are sea crossings, cheap ones borders or a strait | The map teaches the rule |
| LX-13 | The larger side inset on both sides | Turning the phone moves nothing |
| LX-14 | A world condition chip under the strip | Explains why every land shows ▼ (pillar P2); it holds no number |
| LX-15 | The player's «Why?» is open by default | The panel has room; the answer is what the player came for |

## 12. How to test

1. At 667×375 and 932×430, in both languages: compare every screen with its mockup. No text cut, nothing interactive in the insets, turning the phone moves nothing.
2. Whole world at 667×375 with 3 populations in the Basin, a badge and a pickup on the same land: every name and temperature reads; nothing overlaps a name.
3. Drag, pinch, double tap, map view button; the world can't be lost. Tap each land near its coast and near a border.
4. Select every region with the panel: the land ends fully visible, or its label centered; closing returns the camera.
5. Epoch 8 (Land Bridge) and 15 (Great Flood): warned, then the bridge rises, then the border floods and comes back after four epochs.
6. Each event of §4.7 warned and active, also in a color-blind simulation (three kinds).
7. Pickups: collect, let one expire, collect while paused, a new-region one left alone (its EP arrive).
8. Genes: all node states; Develop keeps you there; time resumes at the earlier speed on leaving. Mind with four tiers at 667.
9. Cards: each kind lights its lands; setting «Pause for offers» on and off; the longest Spanish warning (110).
10. Text at 130% and 200%; reduce motion; VoiceOver and TalkBack orders of §7.3.
11. Difficulty: chosen, remembered, shown in the menu, the summary and Best eras.
12. In one glance at a running game, can you say who is where, what is coming and what you can buy?

## 13. Context for agents

- **`map.json` is display only.** If a rule ever needs distance or area, it goes to `world.json`, not here.
- **Labels never scale with the map**; only anchors do. Scaling the canvas would blur text and shrink targets.
- **The coast rings are one stroke under all lands.** Drawn per land, water shows up inside the continent.
- **The Basin is meant to be big and central:** five routes meet there.
- **The region panel isn't modal; cards are.** A panel must never stop the map from answering.
- Moving a land means moving its neighbor's border, the `seam`, the ports and the anchors: run the checks of §5.
