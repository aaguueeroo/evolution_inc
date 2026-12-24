---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[hud-and-speed]]"]
updated: 2026-12-06
---

# Region sheet

## Behavior

Everything about one region, in a panel beside the map.

- **Opens** by tapping a region on the map, or a place named in the Log or the news. The map stays visible and usable, and the region stays in view.
- **Top to bottom:** its name; a warning if an event is coming or on; temperature, terrain and food; how much food is left; **who lives here**, your species first with its «Why?» open (causes that add up to the change, fit, reach and food received), then each rival with its own «Why?»; the conditions moved from normal, with their cause; its routes.
- **Fed bands** (OI-11): Thriving, At capacity (with its one-time help line), Starving; never raw hunger.
- The panel follows the selected region; a route's row selects the neighbor. A tap on the sea, back or ✕ closes it.
- Opening it doesn't pause the game.

## Copy

`docs/design/07-ui-copy.md` §7 (region sheet, cause rows, fed-band help).

## Design

`docs/design/08-landscape-ux.md` §6.5; causes and fed bands in `docs/design/05-ux-ui-spec.md` §5.5.

Components: `SidePanel`, `RegionPanel`, `DialChip`, `PanelFoodBar`, `Trend`, `FedBandLine`.

## Screens

Folded Ridges on the small phone (667×375).

| In the Long Winter | «Why?» open |
|---|---|
| ![](region-sheet-screens/region-panel.png) | ![](region-sheet-screens/region-why.png) |

## How to test

1. Every population's «Why?» causes add up to the change shown.
2. A region under a warned or active event says so at the top.
3. Tap another region with the panel open: it changes in place. Tap the sea: it closes.
4. A region you never lived in, one you left, one with three species.
5. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- Cause rows, fed bands and dial causes all come from the snapshot.
- The panel is open exactly while `MapController.selected` has a region: there is no second state for it. Closing the panel clears the selection.
- Your species' «Why?» is open from the start; the others open on tap.
