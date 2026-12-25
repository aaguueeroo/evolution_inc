---
type: design
document: D8 landscape UX and world map
status: ready to build (CR-06, accepted by Julia 2026-12-22; §6.10, §6.11 and §6.15 completed for CR-20, 2026-12-24; choices you can read in §6.2, §6.3 and §6.6, 2026-12-25)
owner: Designer
date: 2026-12-22
inputs:
  - docs/design/change-log.md CR-06
  - docs/design/05-ux-ui-spec.md, 06-design-system.md, 07-ui-copy.md
  - assets/data/world.json, assets/data/map.json (this document's geometry)
  - docs/design/10-achievements.md, assets/data/achievements.json (§6.15)
---

# Evolution Inc. — Landscape and the world map

The game is played in landscape, on a map of a world that isn't ours. This document says how every screen looks and works in landscape. It **replaces the layouts** of `05-ux-ui-spec.md`; what 05 says about behavior, numbers and causes stays unless §9 lists it. Tokens and components come from `06-design-system.md`; new ones are in §8.

Mockups: `docs/design/ux/landscape/*.png`, drawn from the real `map.json` and `world.json` (`node docs/design/ux/landscape/render.cjs`; it needs Playwright; `&lang=es` and `&t=1.3` in a shot give Spanish and text at 130%). Where a mockup and this text differ, the text wins. Texts in mockups that aren't in the ARB files yet are placeholders (§10).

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
- **EP gain:** when EP arrive in one go (pickup, stage), a light tag «+5» (`textPrimary` fill, `canvas` text, `numberSmall`) shows right of «EP» for 1.6 s. It is laid over empty space: nothing in the strip moves. With no room beside «EP» it takes the place of «EP», never of the number; the stage's name gives way if that needs it.
- **If it doesn't fit** (130% text, long Spanish): first the stage chip drops its name and keeps the icon and the meter; then the gaps go to 6. Never smaller text, never a cut number.

### 2.2 The corner buttons

`CornerButton`: 116×56, radius 16, `surface`, 1.5 `outline` border, elevation 1, icon 26 + `label` semibold.

- **Genes:** icon in `accent`. Under the label, two **slot bars** 22×4, one per development slot: empty track (`barTrack`, as in the stage chip's meter) = free, filled = progress. Badge (22 high, `accent`): how many good picks (§6.6) can be developed now and weren't there when Genes was last closed; with none, or no free slot, no badge: it only calls when there is something good to do.
- **World:** globe icon. A dot while the Log has unseen entries; how many, only the screen reader says. Only Genes shows a number: it is the one that asks to act.
- Pressed: `surfaceRaised`, 120 ms. At 130% text the button grows to 132 wide.

### 2.3 News line

`AppBanner` in a new place: one line of news at a time between the corner buttons, 4 s (8 s above 130% text), icon 20 + `label`, up to two lines (then 48 high), and as many as it needs beside a panel, for it is never cut; warnings have the 4 pt `warning` left edge. Tap (touch height 48) → the place it names; swipe down → dismiss. A touch on a bonus under it takes the bonus. It is transient: nothing on the map depends on what's under it, and at zoom 1 no bonus lies there, not even with two lines at 130%. An event that happens at once and stays has a line when it starts and none when it «ends». The species collapsing is a warning line whose tap opens the Species panel (§6.7); it goes before the rest, also before one already showing, and is dropped if the fall ends first. A lost land goes next, the same way. **No line is told once it isn't true:** a warning whose event has started, a start or an end of an earlier epoch, a land settled and lost since. One that is interrupted comes back, unless it showed for half its time. With a panel open it centers in the space left of the map view button; with less than 240 pt there, as on a small phone, it goes over the corner buttons, 4 above them, across the free map.

### 2.4 World condition chip

While a **world-wide** event is active (Long Winter, Warm Pulse), a chip sits at top left, 10 under the strip: event icon + name, 28 high, `warning` border. Tap (48 target) → Log. It explains at a glance why every temperature shows ▼ or ▲. It holds no number.

## 3. Camera

| Thing | Rule |
|---|---|
| Zoom 1 (default) | The world rectangle of `map.json` fits the **free map area** and is centered: `scale = min(freeWidth / world.width, freeHeight / world.height)` |
| Range | 1 to 3 by hand. Cards may use 0.8–1 for a moment (§6.8) |
| Drag | Pans 1:1, with inertia. The free area can't leave the world rectangle grown by 80 units, at least half of it always shows that rectangle, and its center stays among the lands (inside the convex shape round all of them), so land is always in view. At zoom 1 the world gives up to 24 pt and springs back |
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
- **Relief:** at each `relief` anchor, as many peaks as the Terrain dial says (0 to 3): 12×9 pt, 1.5 pt line, `textPrimary` at 50%, up to 1.5× when zoomed. Uplift adds a peak. They keep clear of the row of populations (M-08), where they would read as rivals. Decoration that tells the truth: the number is in the panel and, zoomed in, in the chip.
- **Borders:** neighbors on the same continent run side by side with a gap of about 5 units: an ink line, like countries on a map.

### 4.3 What a land shows, by zoom

| | Zoom under 1.5: the whole world | Zoom 1.5 and more |
|---|---|---|
| Name | `mapName` 12, semibold, one line | 14 |
| Temperature | Chip: thermometer + band name; ▲/▼ and `warning` border when moved from normal | same |
| Terrain | Peaks only | Peaks + chip with the number |
| Populations | Shape + fed ring + glyph | 1.25× larger, with the size under each («310k», `chip` 11) |
| Food | — (panel) | Food icon 11 + bar, 5 pt high, on a plate like the temperature chip's, 16 high: track in `outline`, 16 pt per Food step; fill = stock ÷ capacity in `textPrimary` |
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
| Closes or opens next epoch | Line and ring in `warning`; the disc shows a clock either way (✕ only means closed now); pulses (static with reduce motion). While its card is open, a 16 pt radius disc filled with `canvas`, with a `warning` ring, hides the line under it |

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
| Can start here | 2.5 pt dashed `accent` outline + a start tag (§6.3), a plate that informs and isn't a button; the rest at 40% |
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
- They never move the camera. If a pickup is off-screen when zoomed in, nothing points to it: pickups are a treat, not a chore.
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
- **Peaks:** no `relief` anchor within 88 units of `marks` sideways, 35 above or 47 below.
- **Reserved corners:** no land enters x < 205 or x > 800 below y 385, where the corner buttons are at 667×375. Names, chips and marks keep above y 410, clear of the news line; bonuses above y 363, clear of two lines of news at 130% text.

## 6. Screens

### 6.1 Title

*Goal: get back into the era, or start one.* Mockups 17, 18, 44.

- **Background:** the world map without names, chips or populations, 1.15× of zoom 1, drifting sideways ±40 units over 60 s (`titleDrift`; still with reduce motion). Over it, a gradient from `canvas` (left 0–38%) to 15% `canvas` on the right.
- **Left column**, x = 20 (or I + 8), width 292 (320 from 740 wide), centered vertically:
  1. Wordmark (`display`, dot in `accent`) · 2. `titleTagline` (`body`, secondary) · 3. save card (origin glyph 28 in `accent` + `titleSaveCard`, `label`, two lines) · 4. **Continue** (primary, 48) · 5. **New era** (secondary, 48; primary with no save) · 6. three equal tiles, 8 apart: **Notebook · Best eras · Settings** (`TitleTile`: 52 high, radius 12, `surface` at 80%, icon 20 over `label`).
- **The notebook's new mark:** a 10 pt `accent` dot at the icon's top right while something was added since the notebook was last opened. No number: what is new is for the player to find.
- **States:** no save (no card, no Continue; the column centers); save; **save error** or **incompatible save**: the message in `body` `warning` with a warning icon takes the card's place, New era is primary. The background never shows the saved world's state.
- **Large text:** the column scrolls, wordmark first. At 200% the tagline stays; the map keeps still. A tile whose name doesn't fit in one line takes two and the three grow together.
- **Replace dialog** (`dialogReplaceSave*`): centered `AppCard`, 360 wide, buttons side by side: «Keep playing it» left (secondary), «Start new era» right (destructive).
- **Reader:** wordmark, tagline, save card (one element), Continue, New era, Notebook («Notebook, new entries» when marked), Best eras, Settings. The map is decoration.

### 6.2 Origin pick, with difficulty

*Goal: tell four beginnings apart at a glance and take one.* Mockups 08, 09, 49 (first era), 50 (later), 59 (text at 130%), 26.

```
[‹  Choose your origin                      (Difficulty  Gentle ⌄)]   strip
[ Air ]  [ Fire ]  [ Earth ✓ ]  [ Water ]                            four cards
[≡ Strength +1 · Rock Feeding: 2–3 lines]      [ Choose Earth ]      68 + B
```

- **Cards** (`OriginCard`): equal columns, 8 apart, side margin 12 (or I), from y 56 to 4 above the bar, 10 padding (14 from 740 wide). Three rows and nothing else, each starting at the same height in the four, however many lines the others take:
  1. Glyph 40 (48 from 740 wide), and under it, 8 apart, the name (`headline`).
  2. **Its one strength:** icon 18 + ▲ (`accent`) + a few words (`label`, or `body` from 400 high; `textPrimary`, at most two lines).
  3. **Its one weakness:** the same with ▼ (`danger`). 10 above each line (12).

  | Origin | Strength: icon | Weakness: icon |
  |---|---|---|
  | Air | Mobility | Food |
  | Fire | Heat resistance | Long Winter |
  | Earth | Terrain | Mobility |
  | Water | Temperature | Strength |

- **Selected:** 2 pt `accent` border, drawn inward so that nothing in the card moves, `accent` 10% fill, glyph in `accent`, ✓ at the top right. The whole card is the button.
- **Which comes selected:** on a **first era** (no life was ever placed) the origin that `origins.json` marks as good for a first era: Earth. Later, the last origin played.
- **Good first start:** only on a first era, that card says so on its bottom edge: bookmark 14 in the column of the icons above it, + `firstStart` (`caption` semibold, `accent`). It stays on its card when another one is chosen.
- **Bottom bar:** the selected origin's trait icon 15, then «Strength +1 · Rock Feeding» in semibold and the ability's whole description (`label`, up to 3 lines); on the right the primary button «Choose Earth», 180 wide (220). The bar is as tall as the longest of the four abilities asks for at that text size (68 at 100%, 84 at 130%), so the cards never resize as the choice changes.
- **Difficulty:** a chip in the strip, `Difficulty` + the current level + ⌄, 36 high in a 48 target. It opens a 320-wide card under it over the scrim: three rows of at least 60 (name, one or two lines that explain it, ✓ on the current). Tapping a row chooses and closes. It remembers the last one picked; until then, Gentle for a first era and Normal once an era has ended (OI-63). A setting with a good default stays out of the way of the real choice (LX-06).
- **Not here:** the long «shines / struggles» lines, flavor and start regions. The next screen shows the regions on the map; flavor is in the Species panel.
- **When the height doesn't allow it:** the four stay whole and side by side, «Good first start» included, up to 130% text and on phones 360 high. They take the first of these that fits: the sizes of their width; the narrow sizes (glyph 40, 10 padding); the glyph (28) beside the name, with the two lines without their icon, never without their ▲ or ▼: the words say the same.
- **Large text:** from 115%, always with the glyph beside the name: the lines need the width of their icon. Above 130%, a 2×2 grid that scrolls under a 16 pt fade, with the ability after it, not in the bar; it opens with the selected card in sight, down to its mark, and then the top edge fades too.
- **Reader:** back, title, difficulty («Difficulty, Gentle, button»), cards («Earth, 3 of 4, selected, good first start, strong: rock feeds it, weak: needs Mobility soon»), ability, Choose.

### 6.3 Placement

*Goal: choose where life begins, on the world itself.* Mockups 10, 11, 51, 60 (text at 130%).

- **Strip:** back · `placementTitle`; at the right the hint `placementHint` (`label`, secondary).
- **Map** at zoom 1 from the first frame. Eligible lands bright with a dashed `accent` outline and a start tag; the rest at 40%. Pan and zoom work. No corner buttons, no populations.
- **Start tag** (`StartTag`): what tells the start lands apart, before opening any. A plate like the temperature chip's (`surface` at 92%, radius 10, 8 beside, 5 above and below), **never filled with `accent`: it isn't a button, the whole land is what you tap**. Two lines, the same in every land, so that they compare:
  1. **How the life fits** (16 high, icon 12, text `MapType.startHere` in `textPrimary`): ✓ (`accent`) `placementTagFits`, or the heat or cold icon (`warning`) with `placementTagHot` or `placementTagCold`. On the best land of a first era, bookmark + `firstStart`, in `accent`, take the place of the ✓. If even the best one is hot or cold, the bookmark's line goes over that one.
  2. **Food within reach:** the food icon 11 and the map's food bar (§4.3), 5 high, 14 per Food step. The track's length is the region's Food; its fill, the share this life reaches there. The longer the white, the more it eats.
  - It goes on the `marks` anchor, where the first circle will be, and moves the least it needs, sideways or up and down, never more than half its width or its height, to: cover no name, chip, other tag or ✕ of a closed route; keep 4 from the chips and the other tags; and stay on its land. A name is its letters, not the empty top of its line. It may cover a peak or a port. If everything can't be, staying clear comes first, and what hangs over the coast last.
  - The selected land hides its tag: its panel says all of it.
  - **Zoomed in**, the start lands don't show the map's own food plate (§4.3): it would be a second food bar, without the reach. The other lands do.
- **The best land of a first era**, for whichever origin was chosen: the start land with the fewest steps of heat or cold against that life; among equals, the one with the most food within reach (Food × reach); then the first in `world.json`. No mark if there is only one start land.
- **Tap an eligible land →** selected outline; side panel, top to bottom: name (`title`); on the best land of a first era, bookmark 14 + `firstStart` (`label` semibold, `accent`), aligned with the fit line's icon and text; dial chips; **fit line** (`bodyStrong`: ✓ and `accent` when good, the cold or heat icon and `warning` when not); reach line if under 100%; the region's description. With text over 100%, the fit line and the reach line go before the dial chips, so that both are read without scrolling. The list fades at its bottom edge while there is more. Pinned at the bottom the primary button `placementPlace` («Place life here»): the only thing on this screen that places life, and the only thing that looks like it.
  - **Why it is the best** takes the fit line's place on that land: `placementBestClimate` if fewer steps of heat or cold set it apart from the next best (`placementBestHeat` or `placementBestCold` if the land isn't Mild: its chip says «Hot», so the line can't deny the heat), `placementBestFood` if it was the food and no start land reaches more. Otherwise, or if it has stress itself, the fit line stays.
- **Only one eligible land:** it is already selected and its panel open.
- **Tap another land:** it shakes and the hint becomes `placementNotStart` in `warning` with an icon, for 4 s; the panel closes.
- **Place:** the panel leaves, the first circle grows in the land (`motionSlow`), the strip changes to the game's. The world doesn't jump: it's the same map.
- **Large text:** the tag's text follows the map's up to 130%; its bar doesn't grow. There it is often wider than its land and goes over the coast.
- **Reader:** back, title, hint, eligible regions first («Folded Ridges, you can start here, good first start, Mild, Rugged, fits well, food 4 of 5, 50% within reach»), then the panel. Other regions are read as «not available».

### 6.4 Game

*Goal: see the world, notice what needs a decision, act.* Mockups 01, 02, 03, 25, 27. Frame in §2, map in §4.

| State | What shows |
|---|---|
| Running | As drawn |
| Paused by the player | Play segment filled; a «Paused» chip (`hudPaused`, 28 high, `surface`) at the bottom, where the news comes: a news line takes its place while it shows; migration and pulses stand still. The map isn't dimmed: pausing to look is normal play |
| Card open | §6.8 |
| First seconds of an era | One circle, 50 EP, Genes badge |
| Extinct | The lands lose color over 2 s (reduce motion: at once), then Summary |
| Era over | The era line reaches the end, `motionSlow` fade, Summary |
| Continue | Opens paused, zoom 1 |

- **Era line:** 3 pt; done in `accent`, the rest `outline` 40%; warned climate events as 3×9 `warning` ticks.
- **Stage moment** (mockup 28): a card 400 wide (440), 8 under the strip, slides down, 3 s, `accent` border: stage icon 32, name (`title`), what opened (`label`). Tap → World panel, Stage tab. It covers only the north of the map and never the corners; a touch on a bonus under it takes the bonus.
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

*Goal: see what each gene would do now, and decide the next one or keep the EP.* Mockups 06, 52, 55, 56 (on opening), 07, 53 (a gene), 54 (nothing helps), 57, 58 (text at 130%).

```
[‹  Genes          Slots busy: 1 of 2   [Survival | Body | Mind]   142 EP]
[tier 1 → tier 2 → tier 3 → tier 4            ]│ gene pane 264 (300 + I)
[one chain per row                            ]│ [Develop for 92 EP]
```

- **Full screen. The game pauses while Genes is open** and resumes at the previous speed (LX-01).
- **Tree:** tiers are **columns, left to right**; chains are rows. Node 114–144 wide (`(width − 36) / 3`), 73 high (80 from 400 high), 18 between columns, 6 between rows and above the first (8 from 400 high). Four rows fit without scrolling at 100% text.

  | Tree | Rows, top to bottom |
  |---|---|
  | Survival | Ember Skin → Heat Vents → Furnace Core · Tempered Hide (tier 2, from both sides) · Frost Lattice → Ice Mantle → Glacier Core · Slow Burn → Thrift Cells → Quiet Metabolism |
  | Body | Rowing Cilia → Stride Frame → Cliff Grip · Trail Song (tier 3, from Stride Frame; chip «+ Signal Glow») · Stone Sinew → Basalt Bulk → Crag Plates |
  | Mind | Echo Loops → Thought Web → Far Mind · Kin Bonds → Rooted Kin · Common Larder (tier 3, from Kin Bonds; chip «+ Thrift Cells») · Signal Glow → (gap) → Chorus. Spark Nodes sits in column 1, centered over the rows, linked to the three tier 2 genes |

  Mind has four columns: under 740 wide the tree scrolls sideways, opens showing the last revealed column, and a 16 pt fade marks the cut side.
- **Node** (`GeneNode`): name (13/16, up to 2 lines) on top; then, on a gene the player could get, its **mark** (11/14); bottom row: status left (11/14), trait icon 14 + level right. Padding 5 above and below (6 from 400 high). The chip of a parent in another tree (11/12, 14 high) sits over its top edge, 2 clear of the card above, never wider than the node (on a good pick, 20 less, clear of its disc): a longer name is cut with «…» and is whole in the pane. The node's name starts under it. Its touch area goes 8 on at the sides and below, never up: the card above takes its own taps to its edge.

  | State | Look | Status |
  |---|---|---|
  | Affordable | `outline` border | «46 EP», `accent`, semibold |
  | Not affordable | same | «46 EP», secondary |
  | Blocked | name and status secondary, lock | «Locked», or «Slots busy» when no development slot is free (the pane says why) |
  | Unknown | dashed, «?» | — |
  | Developing | 22 pt progress ring round the trait icon | «0.4 epochs» |
  | Developed | `accent` 20% fill and border, ✓ | «Developed» |
  | Dropping | ring in `warning`, emptying | «0.3 epochs» |
  | Combination | double border | as its state |
  | Selected | 2 pt `accent` ring, 2 pt away | — |
  | Good pick now | `accent` border without fill, and a filled `accent` disc, 20, on the top right corner and 4 outside it, with the bookmark 13 in `canvas` and a 2 pt `canvas` ring. The name keeps 10 free at its right and takes its second line sooner | as its state |

- **The mark: what the gene would do now.** On every revealed gene that is free to develop or only waits for EP or a slot; one per card, the first of these that is true. Icon 12 in its color, 3, text `nodeStatus` semibold in `textPrimary` (`textSecondary` for «No change»). A stage-locked or unknown gene has none.

  | | When | Icon | Text |
  |---|---|---|---|
  | 1 | It brings the next stage closer (`society.requirement`), before the stage would come without it and before the era ends | society, `accent` | `geneMarkStage`; short, `geneMarkStageShort` |
  | 2 | It helps some population now, and no fewer than it hurts | ▲ `accent` | `genePreviewHelps` |
  | 3 | In the event that is coming (`during`) it helps some population, and no fewer than it hurts | the event's, `accent` | `geneMarkSoon` |
  | 4 | It opens regions (`opens`) | world, `accent` | `geneMarkOpens`: how many; short, `geneMarkOpensShort` |
  | 5 | It hurts some population now | ▼ `danger` | `genePreviewHurts` |
  | 6 | None of them | ● `textSecondary` | `geneMarkSame` |

  - **The price is never hidden:** when marks 1 to 4 also hurt someone, «▼ 2» (`danger`, 2 between them) follows the text, 4 after it: now, and for mark 3, in its event, so that both numbers are of the same moment. When mark 5 also helps someone, «▲ 1».
  - **What doesn't fit** in the node's width shrinks by up to a tenth. If that isn't enough, marks 1 and 4 take their short text («Etapa ▼ 2», «Abre 3 ▼ 1»), and the others shrink as they need. Its icon and «▼ 2» always stay. The list always has the long one, and there the only region a gene opens has its name (`geneMarkOpensOne`).
- **Best picks:** at most three over the three trees, chosen by the rule in the spec ([[gene-trees-ui]], «The best picks»). A pick has the state above. Each tab whose tree has one shows a bookmark 14, `accent`, hanging from its top edge, over the end of its name, so that it is never taken for the next tab's: tabs don't change width.
- **Pane** (`surface`, scrolls; action pinned):
  1. Name (`headline`), with × (48) at its right, which goes back to what shows with nothing selected; on a best pick, under the name, bookmark 13 + when it pays (`caption` semibold, `accent`): `genePick`, `genePickEvent` or, while it can't be paid for, `genePickSave`, as on the list · then why it is worth it, before anything else: **the regions it opens**, if any: world icon 14 + `geneOpensIn` with their names (`caption` semibold, `accent`), and, for a gene the next stage needs, what it does for the society; and the permanent line of a combination (`caption` semibold, `warning`), so it is read before developing · 2. effects card (icon + signed text, whose number never goes alone to the next line; before a modifier, ▲ in `accent` when it is good news and ▼ in `danger` when it is bad, none for migration; food need last, `label`, with its ▼) · 3. **fit now:** ▲ Helps 3 · ● No change 1 · ▼ Hurts 0 (12, semibold; a count of 0 in `textSecondary`, so what is true stands out); tapping it opens the names of the regions under it; a second row, «During Long Winter», with the counts under the climate that is coming, if they differ (CR-13); and under them what the gene does for the society: its icon and at most two facts (CR-09), if they aren't at the top; what those say of knowledge isn't repeated in the effects · 4. event line («Ready before the Long Winter starts», counting the EP and the slot it still waits for), only for a gene that helps more populations in the event that is coming · 5. **Good when**, **Bad when** · 6. flavor (italic) last.
  - **Action, by state:** affordable → primary, two lines: `geneDevelop` + «Ready in 1.0 epochs» (11). Not possible → the same button disabled, its label is the reason. Developing or dropping → 6 pt progress bar + «Ready in 0.4 epochs», no button. Developed → secondary `geneDrop`; required by another → `geneRequiredBy` as text. Unknown → «Not found yet» + the genes that lead to it, by name. A price is whole EP, and the EP shown are rounded down: with a price reached, the button develops. A free mutation's gene that is developing says it takes no slot.
  - After Develop the player **stays here**: the node's ring starts, the pane shows the progress, EP drop, `hapticLight`.
- **Nothing selected** (on opening): the pane starts with the advice, then **Your species** (`headline`, 12 above): origin and ability, the 8 traits with pips, upkeep, EP income. Tapping empty tree space returns to it. The advice is one of these:

  | When | What shows |
  |---|---|
  | There are picks | Bookmark 16 + when the first ones pay (`headline`); a row per pick, 6 apart; `genesPicksNote` (`caption`, secondary). When they pay: `genesPicks`, those that can be developed and pay now; `genePickEvent`, those for the event that is coming; `genePickSave`, those that can't be paid for yet. Each one after the first is a pane heading over its rows |
  | No gene at all can be paid for yet | The same, with `genesNextAffordable` over the note |
  | There are genes to get and no pick | Heading (`headline`) and one line that says why (`label`, secondary), the first that is true: none would be ready before the era ends (`genesNone`, `genesNoneEraEnds`); the species shrinks (`genesNone`, `genesNoneCollapse`); it is a civilization (`genesNoneCivilization`, `genesNoneCivilizationBody`); each would hurt more than it gives today (`genesNone`, and `genesNoneCells` while the species is cells or `genesNoneCosts`) |
  | Both slots busy | `genesSlotsBusy`, as today. No picks: nothing can start |
  | No gene left to get | Nothing: the pane starts with the species |

  **Pick row:** the row of «What can help» (§6.7): `surfaceRaised`, radius 12, 48 high, padding 10; trait icon 20 in `accent` (genes icon for a combination), 10, the gene in `bodyStrong` over its mark and its price (`accent` semibold if it can be paid for, secondary if not; they wrap if they must), chevron 16. Tap → its tree, with the gene selected and its card whole in view: the tree scrolls to it (medium; at once with reduce motion). So does a chip and «See genes».
- **What the marks mean** (from «?» in the strip): the same pane, one row per mark, 12 apart: the mark as the tree draws it, in a 24 box, 12, then its text (`label`). Marks: a dashed 20×16 frame with «?»; lock 16; the ring, 20, at 60%; ✓ 16 in `accent`; a double 20×16 frame; the bookmark disc, 20; and the icons of the marks: society, world, the Warm Pulse's (for any event that is coming), ▲ and ▼, 16; and a trait's icon with a level, as a node ends.
- «See genes» on a card opens the gene that answers it, selected in its tree (§6.8).
- **Large text:** nodes follow text up to 130%. They keep their width and grow in height, to 91 at 130%: at 667×375 the fourth row then shows only its top, which says that the tree scrolls. Names shrink rather than break a word or lose their end. The pane goes to 200%; a heading of two lines keeps its bookmark on the first, and a pick row grows as its name or price wrap.
- **Reader:** back, title, slots, tabs, EP; tabs say their picks («Mind, 2 good picks»); nodes by row then column («Thrift Cells, Efficiency level 2, good pick now (or «worth saving for», or «good for the Long Winter»), helps 3 of your populations, hurts 1, 92 EP, you can develop it, needs Slow Burn»); then the pane. Focus moves to the pane's name when a node is activated.

### 6.7 World panel and Species panel

Same slot and width as the region panel; one panel at a time.

**World** (mockups 15, 16): tabs `Stage · Society · Log` (40 high in 48) + close. The World button opens Log when it has a badge, otherwise the last tab used. A dot on the Log tab marks unseen entries.

- **Stage:** current stage (icon, `headline`); «Next: Society»; checklist from `stageProgress`, 48 rows: ✓ or an empty ring, what is needed, what you have, chevron → Genes on that trait. Under knowledge: when it will be full at this pace, that it is too slow for the era, or why it stopped (CR-09). In Cells, under the regions, how life spreads. Then the later stages in order, in short: «Then: Society» and what they ask for, each trait a chip (`surfaceRaised`, radius 8, 32 high in its 48 of touch, 8 apart) with its icon 16 in `textSecondary`, or ✓ in `accent` when met, and `label` in `textPrimary`; a trait → Genes on it. Civilization reached: `stageCivSince`.
- **Society:** status (icon + `headline`); cohesion line, bar with the needed mark, signed terms and, while cohesion isn't yet what they add up to, where it is heading (`caption`, secondary); knowledge bar and rate; the tip. **Before stage 3:** what a society needs, with a link to the Stage tab.
- **Log:** as today: groups by epoch, `LogTile` cards. A line about a region selects it and swaps to its panel. Empty: `logEmpty`.

**Species** (from population or EP, or the news that it shrinks): while the species collapses, first «What hurts it» (a sentence: how many fewer than an epoch ago, and the main cause when it is sure) and «What can help»: up to 2 rows, `surfaceRaised`, radius 12, 48 high, the trait's icon 20 in `accent`, the gene in `bodyStrong` over its cost in `accent` (or what is missing, in `textSecondary`; or when it will be ready), chevron → Genes on it; or one row to drop a gene; or a sentence. A divider, then origin and ability, traits, upkeep, income, developing now (05 §5.8), as one scrolling column.

### 6.8 Cards that point at the map

Mockups 12, 13, 14.

- **Place:** card at the right, 290 wide (330), 12 from the edge (I + 16), centered between the strip and the bottom, max height = that space less 16; the text scrolls, the buttons don't. While there is more text below, its bottom edge fades out (16 pt). Under 740 wide, 12 above and below instead of 16, and 8 over the buttons. Two buttons side by side: secondary left, **primary right**, under the thumb.
- **Pointing:** no full scrim. Lands the card is about stay bright with a `warning` outline; everything else drops to 40%. The camera brings them into the space left of the card (zoom 0.8–1 if needed), then returns when it closes. For a route, a 16 pt `warning` ring marks its middle. Map, strip and corner buttons don't react while a card is open.

| Card | Bright on the map | Content |
|---|---|---|
| Route event (Great Flood, Land Bridge) | Its two lands + the route | «Next epoch», icon + name, text, `warning.ok` |
| World event (Long Winter, Warm Pulse, Burning Hail) | Every land, no outline; the camera doesn't move | Same + the tutorial's tip the first time a gene answers it in time. «See genes» only when one does: never for hail |
| Rival arrives | Lands its kind can enter, when the snapshot says so; otherwise every land | Its triangle, name, description · `warning.ok`; for a hunter, while there is Strength to develop, also `warning.genes` |
| Free mutation | Your regions it helps | «A free mutation» and the time left, always in sight; gene, its main effect, «Comes with» and the drawback (▼ in `danger` before its name), fit now (under 400 high, with a change of climate coming whose counts differ, only the counts then; a tap opens today's, CR-13), what it does for the society (CR-09), its other effects, upkeep · Decline · Accept. Blocked: the reason + Close |
| Civilization | Your lands | Centered, 420 wide, `accent` border, civilization icon 48 (06 §7), text · End the era now · **Keep going** |

- `motionMedium`: slides 24 pt from the right and fades in; reduce motion: fades.
- **No touch goes to the wrong card:** a card (also the menu and the confirmations) takes no touches for 350 ms after it opens (`AppMotion.cardHold`), whatever the motion setting, so a double tap on the one before it, or a tap as that one closes by itself, answers nothing. Nor does what was under the last one, but the strip, for as long after it closes. A screen reader's actions aren't held.
- With «Pause for offers and warnings» off, the same card shows while time runs; the offer's timer moves, and a warning's card closes by itself when what it warns of starts (one still waiting is never shown: the news and the Log tell it).
- **The drawback is read whole before Accept:** at 667 × 375 and 100% text everything down to «fit now» is in sight without scrolling, for every drawback and in both languages; so is the whole climate warning with its tip. If it doesn't fit, tighten what comes after the drawback.
- One-region warnings stay as news + badge; tapping opens the region panel.
- **Reader:** focus goes to the card's title; it reads which regions («Brimming Basin, Glare Flats»).

### 6.9 Menu

Mockup 21. Opened with ☰: pauses. Centered card 520 wide (560) over the 60% scrim, two columns. Left: «Paused», origin · difficulty, epoch · stage; at the bottom «End this era» (`danger` text, 48), far from the thumb's path. Right: **Resume**, How to play, Settings, Save and quit (48 each, 8 apart). A tap outside, back or ✕ closes the menu and returns to the state before it: a game the player had paused stays paused. Only **Resume** plays a paused game (LX-02). Back from How to play or Settings returns to the menu, which was under them. Confirmations as in 6.1.

### 6.10 Summary

*Goal: take in how the era went, see what it left you, and start another.* Mockups 19, 20 (Civilization), 40, 41 (Society), 42 (Extinct), 43 (too short). The map behind at 16%, as the era left it, under a `canvas` gradient on the left column and at the bottom, so no line crosses a text.

```
[era record: 24 cells, edge to edge, its events above]                 32
[tier                    ]   ┌ card ────────────────────────────┐
[story · what was missing]   │ New in this era                  │
[4,862  Score            ]   │ How the score adds up            │
[       rank             ]   │                                  │
[what shaped it          ]   └──────────────────────────────────┘
                              (nudge: one still to do          ›)      52
[Back to title] [Best eras]            [Water again]  [New era]        64 + B
```

| Part | Content |
|---|---|
| **Era record** (`EraRecordStrip`, replaces `TimelineStrip` here) | The era line of the game, grown: 24 cells 8 high, 2 apart, 32 in all with the marks (16) above them; from y 8 (14 from 740 wide), side margin 16 (I). Lived in `accent` 75%, climate epochs in their temperature color **and** marked with the event's icon, the extinct epoch in `danger` with ✕, not lived in `surfaceRaised`. Rivals as their triangles. One mark per epoch, as built |
| **Left column** | Tier icon 30 + name (`display`; 28/36 under 740 wide; `danger` for Extinct) · **story** (`body`, `textPrimary`) · **what was missing** (`label`, secondary; 07 §17.10; none on Civilization; under 740 wide it goes under the card, at the right, except with large text) · the score (`score`) with, at its right, «Score» (`caption`) over the **rank note** (`label` semibold, `accent`), or, when the era is too short to rank, why (`label`, secondary) · **what shaped it** (07 §17.10): heading (`caption`, secondary; under 740 wide only the screen reader has it) and up to two lines (`label`) with an 18 icon, ✓ in `accent` for the best recovery, the cause's (or the warning) in `warning` for the hardest. Centered vertically; when it doesn't fit it scrolls, with a 24 fade at the edge |
| **Card** (318 wide; 420), one scrolling column | 1. **New in this era**, only if something is: a 40 mark, name (`bodyStrong`) and description (`caption`) per achievement, **newest first**; then a 44 row (48 of touch), notebook icon + «5 new entries in your notebook» + chevron → the notebook. With achievements but no other entries, the row stays and only opens the notebook. 2. **How the score adds up:** the three parts and the facts line (origin · difficulty · seed · genes). Rows of 30 (32), or 38 (40) when nothing is new and the card is all theirs. A 24 fade marks the cut edge |
| **Nudge** (`NudgeRow`) | Right above the two play buttons, 52 high: the hollow mark 36, «Still to do: {name}.» in `textPrimary` semibold + the description, `caption`, up to three lines, then its progress when it has any, on a line of its own (the row grows); chevron → that entry in the notebook. None left: the card takes the room |
| **Bar** | «Back to title» and «Best eras» (icon + text) as quiet buttons at the left; at the right **«Water again»** (secondary, origin glyph, 156–200) and **New era** (primary, 140 · 190) |

- **Playing again in one tap:** «Water again» goes straight to Placement (§6.3) with the same origin and difficulty and a new world seed. Back from there leads to Origin pick with that origin selected. New era goes to Origin pick, as always.
- **What gives way at 667×375:** the card scrolls, so the score's parts slip under the edge when there is news; the score itself never does. What was missing leaves the left column for the right one, so tier, story, score, rank and what shaped it are whole on the left; only a civilization that died out, with every line at its longest, scrolls a few points. The bar is always whole.

**How it comes in.** The era replays, the score grows with it, and what it left lands last. The layout is final from the first frame: nothing moves to make room.

| From | What |
|---|---|
| 0 ms | The map dims from full to 16% (`motionSlow`); tier and story fade in. **The bar is there and works at once** |
| 400 | The era record fills left to right for `motionEraReplay` (1,200 ms); each mark pops in (120 ms) as the fill reaches it; the score counts up in step with it. An extinct era stops at its epoch |
| 1600 | What was missing and the rank note fade in (220 ms) |
| 1800 | The card fades in; each new mark turns from hollow to filled (scale 1.12 → 1, 160 ms), 120 ms apart, up to four; the rest are already filled. One `hapticLight` with the first |
| last | The nudge fades in (220 ms) |

A tap anywhere, or any scroll, jumps to the end. Reduce motion or a screen reader: everything at once. It plays once, when the era ends; coming back from the notebook or Best eras shows it finished.

- **Large text:** from 130%, one scrolling page: record, left column, card, nudge; the bar stays, and under 740 wide its quiet buttons keep only their icons (Back, Best eras).
- **Read only** (from Best eras): strip with back and the tier's name; the record under it, no replay, no rank or «too short» note, no New in this era, no nudge, no bar. What was missing stays, if the era stored it.
- **Reader:** tier (heading), story, what was missing, «Score, 4,862» and the rank, new achievements («Far Voices, noted. Reach Civilization…»), entries row, score parts, facts, the record as one list, the nudge, Back to title, Best eras, «Water again, Normal», New era.

### 6.11 Best eras

Mockups 22, 45, 46. Strip: back, title, origin filters, then the **difficulty switch** at the right.

- **Difficulty switch:** the segmented control of §6.7, three segments (Gentle · Normal · Harsh), one list at a time (DIFF-4). It opens on the level of the last era played. Records without a level are Gentle (DIFF-5).
- **Origin filters** apply inside the level: «All», then the four origins as 36×36 glyphs in 48 targets, 6 apart (8); the chosen one in `accent` border and icon and, from 740 wide, with its name.
- **Rows** of 60 on `surfaceRaised`, full width, max 900: rank · tier icon · «4,862 · Civilization» over «Epoch 24 · peak 812k» · origin glyph and name · date · chevron. **No difficulty on the row:** the switch says it. Tap → read-only summary.
- **Empty:** icon, the text that names the level (and the origin, with a filter on) and «Start an era», centered.
- **Large text:** above 130% the filters move under the strip as a row of their own.

### 6.12 Settings and How to play

- **Settings:** strip with back; one column centered, max 640; rows of 56, label and help left, control right. Choices with three options are segmented controls (Language, Reduce motion). Order: Language · Pause for offers and warnings · Collect bonuses automatically · Vibration · Sounds · Reduce motion · How to play · Show the tutorial again · version.
- **How to play:** strip with back; eight cards in a 4×2 grid (2×4 under 740 wide or above 130% text), each: 40 icon tile, bold lead-in, text. Scrolls.

### 6.13 Coach marks

Mockup 23. `CoachMark` 270 wide, `accent` border, pointer toward its target, «Skip tutorial» left, **Next** right (48 targets). It never covers its target, the corner buttons, a population, or the name of the land it speaks of, and covers as little of that land as it can. If the map is zoomed in, that land is framed first. While a side panel is open, the marks that speak of the map (1, Map, 3) wait, unlit, until it closes (3 is dropped unseen if its land was lost meanwhile: the next one settled brings it); those of Genes and the stage stand beside it. A mark's light on a land goes when a card or the stage moment hides it, and when the era ends. The marks of the corner buttons (Map, Genes) stand where their button is and may cover a population when nothing else fits. Preferred side: right of the target; left if there isn't room, then above the land pointing down; above for the corner buttons; below for the strip.

| # | Points at | Side | While it shows |
|---|---|---|---|
| 1 | The first circle | Right (left for Flats, Terraces) | Paused, zoom 1 |
| Map | Map view button (zoom) | Left | Paused; ends with Next, or when the player moves the map or opens a region. A drag that springs back, with the whole map in view, isn't moving it |
| 2 | Genes button | Above, aligned left | Paused; only while a good pick (§6.6) can be paid for |
| 3 | The new population | Right or left | Running |
| 4 | Stage chip | Below | Running; ends with Next, or when the player opens Stage or Society in World |
| 5 | Inside the first card of a change of the world's climate that a gene answers in time, above its buttons | — | Paused |
| 6 | Stage chip (its meter) | Below | Running; the same |

Pickups need no beat: the first one ever shows its tag «Tap to collect» under it, once.

### 6.14 Errors

- **Content error:** `canvas`, centered column of 420: warning icon 32, title, text (existing copy), no map.
- **Save error while playing:** a news line in warning style, for 8 s, repeated on the next failed autosave: «Your era couldn't be saved.» Playing goes on. After «Save and quit» fails, a dialog: try again, or quit without saving.
- **Save that can't be opened:** on the Title (6.1).

### 6.15 Notebook

*Goal: leaf through what my species has met, and find something I haven't tried.* Mockups 29–38 (screens), 47, 48 (marks). Rules: `10-achievements.md` §4, §7.4.

A page of the same chart the world is drawn on, that fills in as you play. What is there is lit; what is missing is an outline waiting, in its place. No paper, no shelves, no totals to beat, no «completed %».

```
[‹  Notebook        [Achievements 9/24 • | Genes 11/26 • | World 10/16]]
[ page: chart grid, entries                      ]│ reading pane 264 (300 + I)
[                                                ]│ mark · name · status
[                                                ]│ text
[                                                ]│ ── specimen label ──
```

- **Strip:** back, title, the three sections as tabs with their counts (`numberSmall` 13, secondary) and an `accent` dot 8 on a section with something new.
- **Page:** the chart grid of the sea (§4.1), `outline` at 13% over `canvas`. On Achievements its lines are the cells; on Genes and World, squares of 44. Margins 4 (I and 8 from 740 wide).
- **Pane:** same place, width and look as the pane of Genes (§6.6). Tapping an entry reads it there; the page never leaves and never scrolls by itself. Content cross-fades (120 ms). It has no button: nothing here is spent or chosen.
- **What is selected on opening:** the newest entry added since the last visit, in its section; else the achievement last nudged, if still not earned; else the first not earned, else the first. From the summary's nudge: that achievement. From its entries row: the newest of this era.
- **New:** the dot stays on its entry for the whole visit, and leaves the tab when the section is opened. «New» compares with the `openedAt` **before** this visit.

**Achievements** (mockups 29, 30, 31). The 24 at once, 6 × 4, in content order: a row to begin with, two in the middle, the hard one last. Cell: `AchievementMark` 42 (46) + name (11/13; 12/14 from 740 wide; semibold when earned). A name over ten letters with a space breaks into its two most even lines, so neighbors never touch; names use the full width of the cell. Rows 80 (88).

| Entry | On the page | In the pane |
|---|---|---|
| Earned | Filled mark, name in `textPrimary` | Mark 56, name (`headline`), ✓ «Noted» (`accent`; «· new»), description, **specimen label**: date · origin · difficulty · epoch |
| Earned, from records | Same | The label says «from your earlier eras» instead of the epoch |
| Not earned | Hollow mark, name secondary | Empty ring «Not yet», description; progress for the `notebook` ones: the four origins as circles, lit or hollow; or count + 6 pt bar |
| Hard | Six rays round the frame | «· hard» after the status |
| Hidden | Dashed frame with «?», no name | «Hidden until it happens» |

**Genes** (mockups 32, 33, 34). A second switch, 40 high, under the strip: Survival · Body · Mind, each «6/10». Under it the tree of §6.6 in the same places, so the player knows where they are; it opens on the tree of the selected gene. Node 59 high (68), 12/14 text under 740 wide; Mind has four columns that fit at every size, without sideways scroll.

| State (NOTE-2) | Node | In the pane |
|---|---|---|
| Developed | As in §6.6: `accent` fill 20% (opaque, over `canvas`) and border, ✓, trait icon | Name, trait, flavor (italic), Good when, Bad when, label: first time · origin |
| Seen | `canvas` fill, `outline` border, name secondary, empty ring instead of ✓ | Name, trait, «Not developed yet». Nothing else |
| Unknown | Dashed, «?» | «Not found yet», «Grows from **Kin Bonds** and another gene» |
| Hidden | **Nothing**, no gap marked, no line toward it, nothing for the reader | — |

Combinations keep the double border. No EP, no level, no lock: this is not the shop.

**World** (mockups 35, 36). One page, three groups with their counts (`caption` semibold): **Origins** (4) and **Rivals** (2) in one row of six, **Events** (10) in two rows of five. Same cell as Achievements with a `SpecimenMark`:

| | Met | Not met |
|---|---|---|
| Origin | `accent` circle with the glyph | Hollow circle with the glyph, its name (origin pick shows all four) |
| Rival | Its triangle, its color | Dashed triangle, «?», the word «Rival» |
| Event | `surfaceRaised` disc, `textSecondary` ring, icon in `textPrimary`; never yellow, which means a warning | Dashed disc, «?», its category |

In the pane: origin: flavor + **farthest stage** per difficulty (three rows of 28, ✓ or empty ring). Rival and event: description + label. Not met: «?», the category and when it can come.

**States**

- **First launch** (mockup 37): the page as it is, all outlines, counts at 0. The pane, with nothing selected, says what the notebook is and to tap a mark. Any tap replaces it.
- **After an unreadable file** (mockup 38): one `AppBanner` in warning style across the top of the page, 48 high, with ✕; the page starts 54 lower and scrolls. It shows on the first opening only and stays until ✕ or until the player leaves.
- **Everything filled:** no message; a page full of light says it.
- **Loading:** none. The notebook is in memory from the start.
- **Large text:** page text follows the system up to 130%: from 115% the achievements go to four columns and the page scrolls, events to four; names may take three lines, and the row grows. The pane goes to 200% and scrolls. The tabs drop their counts before they cut a name (the counts then open each page).
- **Reader:** back, title, sections («Achievements, 9 of 24, new entries, selected»), entries by row («Nowhere Empty, noted, new» · «Lighter Again, not yet» · «Hidden achievement» · «Unknown gene»), then the pane. Activating an entry moves focus to the pane's name. The grid lines and rays are decoration; «hard» is said.

### 6.16 Achievements while playing

Mockup 39. `AppBanner` of §2.3, normal style: the filled `AchievementMark` at 28 instead of the 20 icon (6 from the left edge), «Noted: » + the name in semibold. The hexagon tells it from the world's news at a glance.

- 4 s, like the rest. No sound, no haptic, no pause, not tappable; swipe down dismisses.
- Last in the queue: after warnings, the world's news, the stage moment and any card.
- Several in one observation: the first one's mark, «Noted: {name} and {n} more», where {n} counts the others.

## 7. Rules for every screen

### 7.1 Layout

- Full-screen pages use the same 48 strip: back (48×48 at M) and title. Confirming actions are at the bottom right.
- Nothing loads visibly: the map's geometry is parsed at start. No spinners.
- Nothing scrolls sideways except the Mind tree on small phones.

### 7.2 Text size

Strip, corner buttons, map labels and gene nodes follow the system's size up to 130%; everything else to 200%. A panel keeps its width and scrolls; pinned buttons may take two lines. The region panel's name can take two lines.

### 7.3 Accessibility

- **Targets:** 48×48 minimum; lands 64. 36-high chips have 48 of touch height.
- **Contrast (checked):** `routeOpen` on sea 10.3, on every land ≥ 3.3; `accent` and `warning` on every land ≥ 3.2, always on a `canvas` casing or halo; coasts on sea 3.3–10.5; `outline` on sea 3.4; texts on lands ≥ 5.0; `canvas` sign on `pickup` 17.0; `onAccent` on `warning` 10.0. Advice: bookmark on its disc 10.8, `accent` on a card, a pane or a start tag ≥ 8.1; ▼ in `danger` on a node 5.5, on the selected origin ≥ 5.1; the food bar's track on a start tag ≥ 3.1, its fill on the track 4.5.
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
| `geneNode` | 114–144 × 73 · 80 (from 400 high); rows 6 · 8 apart | §6.6. The notebook's nodes keep their own sizes |
| `motionPickup` | 900 ms | Collected tag |
| `motionEraReplay` | 1,200 ms, easeInOut | The era record and the score at the end of an era |
| `notebookCell` | row 80 · 88; mark 42 · 46 | §6.15 |
| `achievementMark` | 56 pane · 42/46 page · 40 summary · 36 nudge · 28 news | Sizes of the mark |

| Component | What it is |
|---|---|
| `GameStrip` | §2.1; replaces the HUD |
| `CornerButton` | §2.2; replaces `DockButton` |
| `SidePanel` | §2, §6.5; replaces `AppSheet` in the game |
| `PointingCard` | §6.8; `AppCard` docked right |
| `MapViewButton`, `WorldConditionChip` | §3, §2.4 |
| `LandShape`, `CoastRings`, `ReliefMarks`, `RoutePath`, `PickupMark` (Flame) | §4; the first replaces `RegionShape`, the fourth `RouteLine` |
| `DifficultyPicker` | §6.2 |
| `AdviceMark` | The game's advice, everywhere the same: a bookmark in `accent`, bare beside a text (12–16) or in `canvas` on an `accent` disc of 20 on a node. Bare, its box is as wide as its shape (10 of the 24 of the grid), so that it lines up with the text's edge; under other icons, it is centered in their column. Beside a text it grows with it. Always with its words nearby, or in the legend. For advice only: never for something new, chosen or earned |
| `StartTag` | §6.3; replaces the «Start here» pill |
| `ScrollFade` | §6.2: the last 16 of a list fade while there is more below; the first 16 too in a list that may open already scrolled |
| `GeneMark` | §6.6: icon + short text + what it hurts. On the node, where it gives way to fit, and in the pick rows, where it wraps |
| `AchievementMark` | A mark in its hexagon. Earned: `accent` fill, `onAccent` mark. Not earned: `canvas` fill, 1.5 `outline` border, `textSecondary` mark. Hidden: dashed border, «?». Hard: six short rays. New: `accent` dot 10, 2.5 `canvas` ring, top right. Filled or hollow, dashed and rays carry the meaning without color |
| `SpecimenMark` | Origin, rival or event in the notebook, met or not (§6.15) |
| `NotebookCell` | Mark + name in a cell; the whole cell is the button. Selected: `surfaceRaised` fill, 2 pt `accent` ring, radius 12 |
| `SpecimenLabel` | Top rule and rows of 22: name (`caption`) 66 wide (74 in Spanish), value (`label`). When and as what an entry was first met |
| `EraRecordStrip`, `NudgeRow`, `TitleTile` | §6.10, §6.1 |
| Icons | Bookmark (24 grid, filled: `M7,3.5H17V20.5L12,16L7,20.5Z`), World (globe with two bands), Menu (three lines), Zoom in, Whole world (frame with a dot), Notebook (book with a hexagon), the 24 achievement marks. SVG masters and how to turn them into `GameIcon`s: `ux/notebook/icons/README.md` |

Reused: `SpeedControl`, `StageChip` (now holds `SocietyMeter`), `EraBar`, `DialChip`, `FoodBar`, `FedBandChip`, `PopulationRow`, `CauseList`, `EffectList`, `FitPreview`, `GeneNode`, `TreeConnector`, `AppBanner`, `StageMoment`, `CoachMark`, `OriginCard`, `LeaderboardRow`, `LogTile`.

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
| `blockedSlotsNode` | Gene node, no free slot | Why | 14 |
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

**Notebook, achievements and the finished summary (CR-20).** Names and descriptions of the achievements are in `achievements.json`; no name over 20 characters, and each must split into two lines of at most 11 letters («El cuaderno / entero»).

| Key (proposed) | Where | Purpose | Limit |
|---|---|---|---|
| `titleNotebook` | Title tile, notebook's title | The notebook, one word | 10 |
| `a11yNotebook` | Title tile | «Notebook», «Notebook, new entries» | — |
| `notebookAchievements`, `notebookGenes`, `notebookWorld` | Section tabs | Section names | 12 / 8 / 8 |
| `a11yNotebookTab` | Section and tree tabs | «Genes, 11 of 26, new entries, selected» | — |
| `notebookOrigins`, `notebookRivals`, `notebookEvents` | World, group headings | Group names, before the count | 12 |
| `notebookNoted`, `notebookNew` | Pane, status | It is written; added since the last visit | 12 / 8 |
| `notebookNotYet` | Pane, status | Not earned, or stage not reached there | 14 |
| `notebookHard` | Pane, status | One of the six hard ones | 10 |
| `notebookHidden`, `notebookHiddenHelp` | Pane, hidden one | Its name for now; hidden until it happens | 20 / 50 |
| `notebookDate`, `notebookOrigin`, `notebookDifficulty`, `notebookEpoch` | Specimen label, achievements | Row names | 11 |
| `notebookFirst` | Specimen label, genes, rivals, events | Row name: when first met | 12 |
| `notebookFromRecords` | Specimen label | From your earlier eras | 28 |
| `notebookProgressOrigins`, `notebookProgressGenes`, `notebookProgressHarsh` | Pane, nudge | «3 of 4 origins», «11 of 26 genes», «1 of 2 origins on Harsh» | 28 |
| `notebookGeneSeen` | Pane, seen gene | Not developed yet | 24 |
| `notebookGeneUnknown` | Pane, unknown gene | Its name for now | 24 |
| `notebookGrowsFrom`, `notebookGrowsFromMore` | Same | Grows from {genes}; … and another gene | 80 |
| `notebookCombination` | Pane, under the name of a combination with no trait of its own | A combination gene | 22 |
| `notebookFarthest` | Pane, origin | Heading: farthest stage reached per difficulty | 24 |
| `notebookNotPlayed` | Pane, origin | Not played yet | 24 |
| `notebookRivalUnknown`, `notebookRivalUnknownHelp` | Page and pane, unmet rival | «Rival»; arrives when your species has grown | 10 / 60 |
| `notebookCategoryClimate`, `…Food`, `…Disaster`, `…Route`, `…Disease`, `…Cosmic` | Page and pane, events | Kind of event | 11 |
| `notebookEventUnknownHelp` | Pane, unmet event | It hasn't happened in an era of yours | 60 |
| `notebookEmptyTitle`, `notebookEmptyBody` | Pane, first launch | Nothing written yet; what is kept here and to tap a mark | 28 / 110 |
| `notebookRecovered` | Banner | The notebook couldn't be read; this is what was recovered | 70 |
| `a11yAchievement` | Entry | «{name}, noted, new, hard», «{name}, not yet» | — |
| `a11yNotebookUnknownGene` | Entry | An unknown gene of this tree | — |
| `newsNoted`, `newsNotedMore` | News line | «Noted: {name}», «… and {n} more» | 45 |
| `summaryNewHere` | Summary, card | Heading: what this era wrote | 24 |
| `summaryNewEntries` | Summary, row | «{n} new entries in your notebook» | 36 |
| `summaryOpenNotebook` | Same row, achievements but no other entries | Open the notebook | 30 |
| `summaryPartsTitle` | Summary, card | Heading: how the score adds up | 30 |
| `summaryNudge` | Nudge | «Still to do: {name}.», then the description | 32 |
| `summaryTooShort` | In place of the rank | Too short for Best eras; an era counts from epoch {n} | 70 |
| `summaryAgain` | Secondary button | Play again as {origin}: one tap, same origin and difficulty | 16 |
| `a11ySummaryAgain` | Same | The same, with the difficulty and that it goes to placement | — |

`summaryMissing*` (07 §17.10) goes under the story, one line of data in up to three of text: limit 120 checked at 667 wide.

No longer used: `dockLog`, `a11yLogBadge`, `a11yOriginPager`, `genesYourSpecies` as a link, `blockedNeedsNode`, `blockedStageNode`, `blockedMaxedNode`, `blockedEpNode`, `a11yHudSociety` as its own element (joins the stage chip).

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
| LX-16 | The notebook is a page on the chart grid with a reading pane, not a list | All 24 at once show how much is left to find; a list of rows reads as trophies to tick |
| LX-17 | Achievements live in a hexagon, filled when earned | Circle, triangle, diamond and yellow disc are taken; a cell of a comb belongs to a page that fills. Filled against hollow reads without color |
| LX-18 | Hard ones have six rays, not another color, metal or star | Rank by gold and silver is a trophy shelf; a double border already means combination |
| LX-19 | The first line of the page is what to begin with; tiers have no headings | The order is the curve; «hard» is said in the pane |
| LX-20 | Genes in the notebook keep the places of the tree and drop prices, levels and locks | One map to learn; the notebook remembers, it doesn't sell |
| LX-21 | A specimen label (date, origin, difficulty, epoch) closes each entry | It is what a field notebook writes under a find, and makes each entry the player's own |
| LX-22 | The era line becomes the era record across the top of the summary | The line the player watched for 20 minutes turns out to be their era's history, and frees the card |
| LX-23 | On the summary the story and the score come before what is new, and the score's parts give way | First what happened, then what it left; the parts are for the curious |
| LX-24 | New achievements newest first | Those of the end of the era were never announced, and on a small phone the first two or three are what shows |
| LX-25 | New era stays primary; «Water again» beside it | The nudge usually asks for something else than the same again; repeating is one tap all the same |
| LX-26 | The replay never holds the buttons | It is there to be enjoyed, not waited for |
| LX-27 | The way into the notebook from the summary is the entries row and the nudge | A fifth button in the bar would make the end of an era a menu |
| LX-28 | Three equal tiles on the Title | Three icon-and-word buttons don't fit in 292 in Spanish |
| LX-29 | An origin filter shows its name only when chosen, from 740 wide | With the difficulty switch, five named chips run into the title in Spanish |
| LX-30 | A bookmark is the one sign of the game's advice: origin, first land, genes | It is what a field notebook uses to say «look here». Star, medal and yellow are taken or read as a prize; ✓ means chosen or developed |
| LX-31 | Origin cards hold one strength and one weakness; trait and ability go to the bar | Four cards of five rows were read one by one. Two lines each are compared across, and the detail is one tap away |
| LX-32 | On the map, a filled `accent` shape is always a button; what a land is like goes on a dark plate | «Start here» looked like the button and only opened the panel |
| LX-33 | Tapping a start land opens its panel; it doesn't place life | Placing can't be undone, and the panel is where the land is understood |
| LX-34 | Food within reach is a bar, not a word | «Little» or «plenty» would need limits nobody has set; lengths compare by themselves |
| LX-35 | One mark per gene; the society's disc of CR-09 becomes one of them | Two marks on a node of 114 compete. The corner is now only for advice |
| LX-36 | What it hurts follows the mark on the same line | A recommendation that hides its price would be an order |
| LX-37 | The picks are also a list in the pane, with nothing selected | One look and one tap, without going through three tabs |
| LX-38 | On the best start land, «Good first start» takes the place of «Fits well» | Three lines went over the coast at 667×375 and, with text at 130%, over the next land's name. Two lines everywhere also compare better; the panel says the fit |
| LX-39 | From 115% text, the origins' lines lose their icon, not their size | With it, Spanish at 130% took three lines and the cards scrolled: the four beginnings no longer fitted in one look |
| LX-40 | A mark that doesn't fit takes a shorter text before it shrinks more than a tenth | At 8 pt, «▼ 2» was there but couldn't be read, and it is the price of the advice |
| LX-41 | The gene for the event that is coming has its own heading on the list, last | It saves people but delays the next stage: two headings make it a choice, where one order would decide for the player |
| LX-42 | With no good pick, the pane says why | «Nothing helps» beside a card that says «Helps 1» or «Next stage» reads as a mistake, and praising saving in a collapse, as mockery |

## 12. How to test

1. At 667×375 and 932×430, in both languages: compare every screen with its mockup. No text cut, nothing interactive in the insets, turning the phone moves nothing.
2. Whole world at 667×375 with 3 populations in the Basin, a badge and a pickup on the same land: every name and temperature reads; nothing overlaps a name.
3. Drag, pinch, double tap, map view button; the world can't be lost. Tap each land near its coast and near a border.
4. Select every region with the panel: the land ends fully visible, or its label centered; closing returns the camera.
5. Epoch 8 (Land Bridge) and 15 (Great Flood): warned, then the bridge rises, then the border floods and comes back after four epochs.
6. Each event of §4.7 warned and active, also in a color-blind simulation (three kinds).
7. Pickups: collect, let one expire, collect while paused, a new-region one left alone (its EP arrive).
8. Genes: all node states, and each of the six marks with and without «▼ n»; Develop keeps you there; time resumes at the earlier speed on leaving. Mind with four tiers at 667.
9. Cards: each kind lights its lands; setting «Pause for offers» on and off; the longest Spanish warning (110).
10. Text at 130% and 200%; reduce motion; VoiceOver and TalkBack orders of §7.3.
11. Difficulty: chosen, remembered, shown in the menu, the summary and Best eras.
12. **Summary:** each tier; too short; nothing new; one, four and seven new achievements; no nudge left. Play it to the end, tap during the replay, press New era at once, reduce motion. «Water again» lands on Placement with that origin and difficulty.
13. **Notebook:** first launch, half filled, full; each entry state; the dot appears on the Title, on the tab and on the entry, and is gone the next time; no trace of a hidden gene, also with the reader. Longest Spanish names («Levantamiento», «Ningún lugar vacío», «Firme como una roca») at 667 wide: no cut, no overlap.
14. Marks in grayscale: earned, not earned, hidden and hard are told apart at 28 and 42.
15. In one glance at a running game, can you say who is where, what is coming and what you can buy?
16. Spanish at 667×375 with text at 130%: the four origin cards whole, no start tag over a name or a chip, every mark on a gene at least as big as at 100%.
17. First-ever era, without reading a text twice: which origin and which land would you take, and what does the first gene do? Then the same in Spanish at 667 wide.

## 13. Context for agents

- **`map.json` is display only.** If a rule ever needs distance or area, it goes to `world.json`, not here.
- **Labels never scale with the map**; only anchors do. Scaling the canvas would blur text and shrink targets.
- **The coast rings are one stroke under all lands.** Drawn per land, water shows up inside the continent.
- **The Basin is meant to be big and central:** five routes meet there.
- **The region panel isn't modal; cards are.** A panel must never stop the map from answering.
- Moving a land means moving its neighbor's border, the `seam`, the ports and the anchors: run the checks of §5.
- **The six achievement columns depend on names of two lines of at most 11 letters.** A longer one grows its row and the page starts to scroll.
- **The notebook reads `openedAt` before it writes it.** The other way round nothing is ever new.
- **The summary's layout is final from its first frame.** The replay only changes opacity, fill and the number (reserve its final width).
