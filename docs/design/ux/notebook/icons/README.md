# Notebook icons

SVG masters, drawn for this game in the family of `lib/theme/icons.dart`: 24 grid, 2 pt round strokes, filled dots, one color (`currentColor`).

| File | What |
|---|---|
| `<achievement id>.svg` (24) | One mark per achievement, without its frame |
| `ui-notebook.svg` | The notebook (Title, summary) |
| `frame-earned.svg` · `frame-not-earned.svg` · `frame-hidden.svg` · `frame-hard-rays.svg` | The frame, on a 48 grid |

## From a mark to a `GameIcon`

1. Add one value per file to `enum GameIcon`, in a group `// Achievements`, named `ach` + the id in camel case: `complex_life` → `achComplexLife`. `ui-notebook` is `notebook`.
2. Map ids in a new `achievementIcon(String id)`, **not** in `iconForId`: an achievement id can equal another content id (`complex_life` is also a stage).
3. Add its `case` in `_draw`. Every file uses only these elements, with absolute coordinates:

| SVG | In `_draw` |
|---|---|
| `<line x1 y1 x2 y2>` | `line(x1, y1, x2, y2)` |
| `<circle cx cy r>` | `circle(cx, cy, r)` |
| `<circle … fill="currentColor">` | `circle(cx, cy, r, f)` |
| `<polyline points>` · `<polygon points>` | `poly([…])` · `poly([…], close: true)` |
| `<rect x y width height rx>` | `c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(…), Radius.circular(rx)), s)` |
| `<path d="M L H C A">` | `p()..moveTo..lineTo..cubicTo..arcToPoint(end, radius:, largeArc:, clockwise:)`; the last two are the arc's two flags. `H x` is a `lineTo` at the same y |

Example, `lighter_again.svg`:

```dart
case GameIcon.achLighterAgain:
  circle(12, 6.5, 3.6, f);
  line(4, 13.5, 20, 13.5);
  poly([8.5, 17, 12, 20.5, 15.5, 17]);
```

4. Compare with `../../landscape/47-achievement-marks-932.png`.

## The frame

A widget, `AchievementMark`, paints on a 48 grid scaled to its size: the frame's path, then the mark with `paintGameIcon` into `Rect.fromLTWH(12, 12, 24, 24)`, then the rays if the achievement is hard. Colors, states and sizes: `docs/design/08-landscape-ux.md` §8. The strokes scale with it, so at 28 the frame is thinner; don't correct it.

| State | Frame | Mark |
|---|---|---|
| Earned | `frame-earned`, fill and stroke `accent` | `onAccent` |
| Not earned | `frame-not-earned`, stroke `outline`, fill `canvas` | `textSecondary` |
| Hidden | `frame-hidden` (dashes 4/4), stroke `outline`, fill `canvas` | «?», Space Grotesk 600, 19 units, `textSecondary` |
| Hard | + `frame-hard-rays` in the frame's color. Not on a hidden one | |

## What each mark says

| Mark | Idea |
|---|---|
| `complex_life` | Four cells packed, one already different |
| `after_the_winter` | A crystal above, light coming up below |
| `grown_together` | Two become one |
| `first_society` | Three inside one circle |
| `whole_era` | A line from start to end, epoch by epoch |
| `lighter_again` | Life above, something let go below |
| `first_civilization` | The society's three nodes, grown into a lattice |
| `carried_by_wind` | Air's swirl, with seeds |
| `embers_in_the_snow` | A flame between crystals |
| `set_in_stone` | Life inside a block |
| `two_seasons` | Crystal and sun, turning into each other |
| `four_beginnings` | Four starts, one center |
| `every_region` | Seven places, seven lives |
| `white_night` | A long night with frost in it |
| `still_here` | The circle stays; the rival's triangle comes apart |
| `back_from_little` | Large, almost nothing, larger |
| `quiet_corner` | Two lives in one corner of the world |
| `far_voices` | Two far apart, calling |
| `few_and_enough` | One single turn of the helix |
| `before_the_heat` | Life above the horizon, the heat still under it |
| `full_notebook` | A written page |
| `stubborn_life` | One life under a dome, everything falling on it |
| `in_spite_of_it_all` | Straight up, through every bar |
| `twice_over` | Two summits, both reached |
