---
type: design
document: D3.3 design system
status: approved v1 (G3, Julia, 2026-12-05)
owner: Designer (phase 3, in the main session at Julia's request)
date: 2026-12-05
inputs:
  - docs/design/05-ux-ui-spec.md
  - wiki/docs/references/assets/ (sketches D1, D2: deep violet field, rounded colored containers, circles and triangles)
  - lib/main.dart (dark theme, teal seed)
---

# Evolution Inc. — Design system

> **Landscape (CR-06):** new and changed tokens and components are in `08-landscape-ux.md` §8, and the map's drawing in its §4. Everything else here stays valid.

The tokens and components every screen uses. Flutter reads them from one place: `lib/ui/theme/` (`AppColors`, `AppType`, `AppSpace`, `AppRadius`, `AppMotion`, mapped into one `ThemeData`, dark only). Widgets never hard-code a color, size or duration (Mos Flutter rules).

## 1. Brand direction

**"A field notebook of a world that isn't ours."** Calm, precise, a little strange. Dark violet-navy canvas like the founder's sketch, saturated regions like specimens under glass, crisp geometric shapes for life. No creatures, no textures that imitate Earth (no fur, leaves or water photos): only color, shape, pattern and light.

- **Shape language:** rounded rectangles for places (radius 24), circles for the player, triangles for rivals (sketch D1), thin lines for routes.
- **Light, not decoration:** emphasis comes from glow and contrast (an accent ring, a lifted region), never from ornaments.
- **Wordmark:** «Evolution Inc.» in the display font, with the dot in accent teal. The mark and the app icon: §10.

## 2. Color

### 2.1 Core

| Token | Hex | Use |
|---|---|---|
| `canvas` | #0E1020 | App and map background |
| `surface` | #171A2E | Sheets, cards, dock, HUD |
| `surfaceRaised` | #20243D | Chips, gene nodes, rows inside sheets |
| `outline` | #646C9C | Borders of interactive elements, dividers, routes |
| `barTrack` | `outline` at 80% | The empty part of a bar on `surface` or `surfaceRaised` |
| `scrim` | #000000 at 60% | Behind modal cards |
| `textPrimary` | #F2F3F8 | Titles, body, numbers |
| `textSecondary` | #A9AEC8 | Supporting text, labels (never on the map) |
| `textDisabled` | #6B7090 | Disabled labels (decorative contrast only) |
| `accent` | #3DDBB7 | The player: their populations, primary buttons, selection, progress |
| `onAccent` | #062A22 | Text and icons on accent |
| `warning` | #FFC857 | Warned events, moved dials, cohesion below the line, dropping |
| `danger` | #FF6B78 | Starving, losses, destructive actions, extinction |

### 2.2 Species

| Token | Hex | Shape |
|---|---|---|
| `player` | = `accent` | Circle with the origin glyph |
| `rivalDrifters` | #B8A6FF | Triangle pointing up |
| `rivalStalkers` | #FF7A9A | Triangle pointing down |

Every population shape has a 2 pt **halo** in `canvas` around it, so it stands out on any region fill (≥ 7.6:1 against the halo).

Triangles mean rivals: the terrain's peaks never stand in or beside the row of populations (rule M-08 of the map, `schemas/README.md`).

### 2.3 Temperature (map)

| Band | T | Token | Hex | Texture |
|---|---|---|---|---|
| Glacial | −3 | `tempGlacial` | #DDEEFF | Dense frost hatching (two directions) |
| Frozen | −2 | `tempFrozen` | #9CCBFF | Frost hatching (two directions) |
| Cold | −1 | `tempCold` | #5EA6F0 | Frost hatching (one direction) |
| Mild | 0 | `tempMild` | #6CCB8E | None |
| Hot | +1 | `tempHot` | #F2B24C | Heat ripples (sparse) |
| Scorching | +2 | `tempScorching` | #F07A3E | Heat ripples (dense) |
| Infernal | +3 | `tempInfernal` | #E0475A | Heat ripples (dense) + ember dots |

- **Region fill** = temperature color at 40% over `canvas`; **region stroke** 1.5 pt = temperature color at 85% over `canvas`; texture lines = temperature color at 60%, 1 pt, 8 pt apart.
- Temperature is never shown by color alone: texture + the dial chip's label.

### 2.4 Checked contrast (WCAG 2.1)

| Pair | Ratio | Need |
|---|---|---|
| `textPrimary` on `canvas` / `surface` / `surfaceRaised` | 17.0 / 15.5 / 13.7 | 4.5 |
| `textSecondary` on `canvas` / `surface` / `surfaceRaised` | 8.6 / 7.8 / 6.9 | 4.5 |
| `onAccent` on `accent` | 8.8 | 4.5 |
| `accent`, `warning`, `danger` on `surface` | 9.8 / 11.2 / 6.2 | 3 (icons) – 4.5 (text) |
| `outline` on `canvas` / `surface` | 3.7 / 3.4 | 3 |
| `textPrimary` on every region fill (Glacial to Infernal) | 5.0 – 10.2 | 4.5 |
| Region stroke on `canvas` (every band) | 3.7 – 11.7 | 3 |
| Population shapes on their halo | 7.6 – 10.8 | 3 |

`textSecondary` is not used on region fills (2.5–5.2): map labels use `textPrimary` only.

## 3. Typography

| Token | Font | Size / line height | Weight | Use |
|---|---|---|---|---|
| `display` | Space Grotesk | 32 / 40 | 600 | Title wordmark, outcome tier |
| `title` | Space Grotesk | 22 / 28 | 600 | Sheet and card titles, region name in its sheet |
| `headline` | Space Grotesk | 18 / 24 | 600 | Section titles, gene name in a node |
| `body` | System (SF Pro, Roboto) | 15 / 21 | 400 | Body text, descriptions, good when / bad when |
| `bodyStrong` | System | 15 / 21 | 600 | Emphasis in body |
| `label` | System | 13 / 18 | 500 | Chips, buttons' secondary text, map region names |
| `caption` | System | 12 / 16 | 400 | Status lines, legends, flavor |
| `number` | Space Grotesk, tabular figures | 20 / 24 | 600 | HUD numbers, score |
| `numberSmall` | Space Grotesk, tabular figures | 15 / 20 | 500 | Costs, sizes in rows |

- **Space Grotesk** (SIL Open Font License) is bundled in `assets/fonts/` for headings and numbers; the system font keeps body text readable and matched to the platform.
- Text scales with the system up to 200% in sheets, cards and lists; HUD numbers and map labels cap at 130% (05 §2).
- Flavor text is `caption` in italic.

## 4. Space, size and shape

| Token | Value |
|---|---|
| `space` scale | 4, 8, 12, 16, 24, 32, 48 |
| Screen margin | 16 |
| Gap inside a card or sheet section | 12 |
| Gap between sections | 24 |
| `radiusChip` | 8 |
| `radiusCard` | 14 |
| `radiusSheet` | 20 (top corners) |
| `radiusRegion` | 24 |
| Minimum touch target | 48 × 48 (regions 64) |
| HUD height | 56 + safe area (72 from stage 3, with the society row) |
| Dock height | 64 + home indicator |
| Gene node | 108 × 88 (3 columns + 2 gaps of 8 = 340 pt) |
| Button height | 52 (primary, secondary), 44 (text button, chip button) |

**Elevation:** two levels on the dark canvas, shown by surface color and a soft shadow (0, 8, 24, black 40%): level 1 sheets and dock; level 2 modal cards and the selected region.

## 5. Motion

| Token | Duration | Curve | Use |
|---|---|---|---|
| `motionFast` | 120 ms | easeOut | Taps, chip and toggle changes |
| `motionMedium` | 220 ms | easeOutCubic | Sheets, cards, banners |
| `cardHold` | 350 ms | — | A card that opens takes no touches (08 §6.8) |
| `motionSlow` | 400 ms | easeInOut | Stage moment, region lift, era close |
| Population size | one tick | linear interpolation | Circles and triangles grow or shrink between ticks (architecture §9) |
| Pulse | 1.6 s loop | sine | Warned-event badges and warned routes |

With reduce motion: no pulse (static badge), cross-fades instead of slides, population sizes jump per tick, migration shown as arrows.

## 6. Haptics

| Token | iOS / Android | When |
|---|---|---|
| `hapticLight` | light impact / `HapticFeedback.lightImpact` | Develop, drop, accept, decline |
| `hapticMedium` | medium impact | Stage reached, warning card |
| `hapticSuccess` | notification success / heavy impact | Civilization |
| `hapticError` | notification error / vibrate | Rejected command |

Off when the Haptics setting is off.

The sounds, and which haptic goes with each moment (some are new), are in `09-sound.md`.

## 7. Icons

One set, 24 pt grid, 2 pt rounded strokes, drawn for this game (no stock creature or weather pictograms). Each icon has a screen reader name (07 §15).

| Group | Icons |
|---|---|
| Origins | Air (three-line swirl), Fire (flame), Earth (hexagonal stone), Water (drop) |
| Traits | Heat resistance (sun with shield), Cold resistance (snow crystal with shield), Mobility (three chevrons), Efficiency (half-filled drop), Strength (stacked stones), Intelligence (three linked nodes), Cooperation (two overlapping circles), Communication (signal waves) |
| Dials | Temperature (thermometer), Terrain (two peaks), Food (three grains) |
| Fed bands | Thriving (filled ring), At capacity (¾ ring), Starving (¼ ring over a full one at 40%) |
| Events | Long Winter (snow crystal), Warm Pulse (sun ring), Land Bridge (arch), Great Flood (waves), Drought (cracked ground), Mineral Bloom (sparkle), Eruption (cone with burst), Blight (speckled circle), Uplift (arrow up over peak), Burning Hail (falling streaks) |
| Interface | Genes (double helix drawn as two crossing waves), Log (list), Pause, Play, Close, Back, Chevron, Lock, Check, Why (question in circle), Spiral (free mutation), Timer, Stage (step), Society (three linked circles), Civilization (a triangle of linked dots; the mark of «First Civilization»; from 20 up, at 18 and under the stage step), Leaderboard (podium), Settings (sliders) |

**What a gene changes** (rows of its effects): its trait's icon for the level; births, the cells of the achievement «Complex life»; starvation, Starving; heat and cold deaths, Temperature; migration and losses on the way, Mobility; losses to rivals, Strength; cohesion and knowledge, Society; upkeep, Food.

## 8. Components

Each component lives in `lib/ui/widgets/` and takes its colors and sizes from the tokens. "Reused" = a Flutter Material 3 widget themed by the tokens; "new" = built for the game.

| Component | Type | Spec |
|---|---|---|
| `PrimaryButton` | Reused (`FilledButton`) | 52 high, `accent` fill, `onAccent` label (`label` bold, 15), full width in sheets and cards; disabled: `surfaceRaised` fill, `textDisabled` label, its label is the reason (05 §5.7) |
| `SecondaryButton` | Reused (`OutlinedButton`) | 52 high, `outline` border, `textPrimary` label |
| `TextButton` / `DestructiveTextButton` | Reused | 44 high; destructive in `danger` |
| `SpeedControl` | New | Segmented: pause/play · 1× · 2× · 4×; 48 high; selected segment `accent` fill; reads «Speed, 2×, selected» |
| `DockButton` | New | 48 × 48 icon button with optional `Badge` (dot or count, `accent`) |
| `HudStat` | New | Icon + `number` + optional trend arrow or income; tappable ones show a chevron and a pressed state |
| `StageChip` | New | Chip with stage icon + name + chevron |
| `SocietyMeter` | New | Two 40 × 6 bars (cohesion, knowledge) with the C_MIN tick; cohesion bar turns `warning` below it |
| `EraBar` | New | 2 pt line across the HUD top: elapsed epochs in `accent`, the rest in `outline`; scheduled climate events marked as small ticks once warned |
| `RegionShape` (Flame) | New | §2.3 fill, stroke and texture; name label; `DialChipRow`; `FoodBar`; selection outline 3 pt `accent` + elevation 2 |
| `PopulationMark` (Flame) | New | Circle or triangle, area by log₁₀ (05 §4), 2 pt `canvas` halo, fed-band ring for the player |
| `RouteLine` (Flame) | New | 3 pt `outline`; closed: dashed 6/6 + ✕; warned: clock, pulse |
| `DialChip` | New | `surfaceRaised` pill, 18 high, icon + band name (temperature) or number (terrain); moved dial: `warning` outline + ▲/▼. On the map only temperature and terrain; the region sheet adds food |
| `FoodBar` | New | On the map, zoomed in: the food icon and a 5 pt bar on a plate (08 §4.3); the track's length is the Food dial and its fill is stock ÷ capacity. In sheets: 6 pt bar at full width with «Food {pct}» |
| `FedBandChip` | New | Ring icon + band name; thriving `accent`, at capacity `textSecondary`, starving `danger` |
| `PopulationRow` | New | Shape icon · species name · size · trend · `FedBandChip` · «Why?» chevron; expands to `CauseList` |
| `CauseList` | New | Signed rows (icon, cause, amount) that add up to the change; gains in `accent`, losses in `danger`, each with a +/− sign |
| `GeneNode` | New | 108 × 88 card: trait icon + level top-right, name (2 lines, `headline` 13/16), status (2 lines, `caption` 11/14); states in 05 §5.6; progress ring 2 pt around the trait icon |
| `TreeConnector` | New | 1.5 pt lines in `outline`; owned paths in `accent` |
| `EffectList` | New | One line per effect from data (OI-31): icon + signed text |
| `FitPreview` | New | Three counts with icons (helped `accent`, unchanged `textSecondary`, hurt `danger`), tapping highlights the regions on the map |
| `AppSheet` | Reused (`DraggableScrollableSheet`) | Grabber, `surface`, `radiusSheet`, detents 30% / 55% / 92% |
| `AppCard` (modal) | Reused (`Dialog`) | `surface`, `radiusCard`, 24 padding, scrim 60%, buttons stacked at the bottom (primary first) |
| `AppBanner` | New | Above the dock, `surfaceRaised`, icon + one line + optional action; warning style has a `warning` left edge |
| `StageMoment` | New | Full-width card from the top, stage icon, name, one line, 3 s |
| `CoachMark` | New | Small `surfaceRaised` card with a pointer, text (≤ 2 lines), `tutorial.next` and «Skip tutorial» |
| `OriginCard` | New | One of four columns with the same rows (08 §6.2): glyph 28 and name, trait, ability, shines when, struggles when |
| `EraRecordStrip` | New | The era across the summary, a cell per epoch with its climate, its marks above (08 §6.10); replaces `TimelineStrip` |
| `LeaderboardRow` | New | Rank · tier icon · score · origin glyph · details · date |

## 9. Flutter mapping

- `ThemeData(brightness: dark, colorScheme: ColorScheme.dark(primary: accent, onPrimary: onAccent, surface: surface, onSurface: textPrimary, error: danger, outline: outline, surfaceContainerHigh: surfaceRaised), textTheme: AppType…)`. The current `colorSchemeSeed: Colors.teal` in `lib/main.dart` is replaced by these explicit tokens.
- Game-specific tokens (temperatures, species, warning) live in a `ThemeExtension<GameColors>` so Flame components and widgets read the same values.
- Fonts: `Space Grotesk` declared in `pubspec.yaml` under `fonts:`; `fontFeatures: [FontFeature.tabularFigures()]` on number styles.

## 10. Mark and app icon

![](brand/preview.png)

A circle of life joining two lands, one cold and one scorching: the map seen up close. Masters are in `docs/design/brand/`; sizes, files and the launch screen in `docs/features/shell/app-icon-and-splash.md`.

- **Colors:** `canvas` background and halo, `accent` circle, `tempCold` and `tempScorching` lands at full strength, their textures (hatching, ripples) at 82% over `canvas`.
- **Use:** app icon, launch screen, store pages. On `canvas` only; on any other background use the whole icon with its own `canvas` tile, or `icon-monochrome.svg` in one color.
- **Size:** never under 20 pt. Clear space around it: half the circle's diameter.
- **Inside the game** the wordmark stays the brand: the mark shows only in the fade from the launch screen to Title.
- **Never** redraw, recolor, rotate or crop it, add text or effects, or use it as a player population (those are plain circles with an origin glyph).
