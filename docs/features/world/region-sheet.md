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

Everything about one region, one tap away from the map.

- **Peek / half / full** (`docs/design/05-ux-ui-spec.md` §5.5): name, dial chips, food level, your population with fed band; then «Who lives here» with a row per population and «Why?» breakdowns (causes that add up, fit, reach and food received); then conditions with base vs. now and their causes, events here, routes.
- **Fed bands** (OI-11): Thriving, At capacity (with its one-time help line), Starving; never raw hunger.
- The sheet follows the selected region; route rows select the neighbor.

## Copy

`docs/design/07-ui-copy.md` §7 (region sheet, cause rows, fed-band help).

## Design

`docs/design/08-landscape-ux.md` §6.5; causes and fed bands in `docs/design/05-ux-ui-spec.md` §5.5.

Components: `SidePanel`, `RegionPanel`, `DialChip`, `PanelFoodBar`, `Trend`, `FedBandLine`.

## Screens

iOS, Spanish phone: Glare Flats in the Long Winter, with a Mineral Bloom active and a Drought warned.

![](region-sheet-screens/region-sheet-es.png)

## How to test

1. Every population row's «Why?» causes add up to the change shown.
2. A region under a warned event shows the warning banner at the top of the sheet.
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- Cause rows, fed bands and dial causes all come from the snapshot.
- The panel is open exactly while `MapController.selected` has a region: there is no second state for it. Closing the panel clears the selection.
- Your species' «Why?» is open from the start; the others open on tap.
