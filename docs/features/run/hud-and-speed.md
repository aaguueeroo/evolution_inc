---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[world-map]]"]
updated: 2026-12-06
---

# HUD, dock, speed and pause menu

## Behavior

The frame around the world map during play, in landscape.

- **Strip on top:** epoch, stage (with the society meter inside it from Society on), population with its trend, EP; at the right the speed control and the menu. A line under it shows how far the era has gone. The epoch always shows, also while paused.
- **Speed:** pause, 1×, 2×, 4×. **Pause only pauses:** the player looks around, opens panels and develops genes with the time stopped. Speeds change the tick rate only.
- **Corner buttons:** **Genes** at the bottom left (how many genes became affordable, and how the ones developing are going) and **World** at the bottom right (stage, society and log, with a count of unseen entries). Above World, the map view button zooms in and back.
- **World panel:** three tabs, Stage, Society ([[society-panel]]) and Log ([[event-log]]). Stage says what this stage opened and what the next one needs. It opens on the Log when there is something unseen.
- **Species panel** from the population or the EP.
- **One panel at a time,** always at the right, beside the map. Back, ✕ or a tap on the map closes it.
- **Menu** (☰, or back with nothing open): Resume, How to play, Settings, Save and quit, End this era (asks first). It pauses; closing it returns to the state before it, so a paused game stays paused.
- **News:** one line at a time between the corner buttons; a chip names a world-wide climate event while it lasts; a new stage has its own short moment.
- **One interruption at a time:** a card goes first, then a stage moment, then a coach mark, then news. Nothing is lost by waiting.
- **When saving fails,** the news says so, and Save and quit offers to try again or quit anyway; the last good save stays.

## Copy

`docs/design/07-ui-copy.md` §5 (HUD, dock), §11 (stage sheet lines, stage moment), §12 (pause menu).

## Design

**Landscape (CR-06):** the layout to build is `docs/design/08-landscape-ux.md` §2, §6.4, §6.7, §6.9; where it differs from the lines below, it wins.

`docs/design/05-ux-ui-spec.md` §5.4, §5.10 (banners, stage moment), §5.11, §5.13; components `HudStat`, `StageChip`, `EraBar`, `SpeedControl`, `DockButton`, `AppBanner`, `StageMoment` (`docs/design/06-design-system.md` §8).

## Screens

iOS, Spanish phone, epoch 16 of a Water run (debug preview). The running shot predates the fix that runs the dock under the home indicator.

| Running at 2×, with a banner | Paused | Pause menu | Stage sheet |
|---|---|---|---|
| ![](hud-and-speed-screens/running-banner-es.png) | ![](hud-and-speed-screens/paused-es.png) | ![](hud-and-speed-screens/pause-menu-es.png) | ![](hud-and-speed-screens/stage-sheet-es.png) |

## How to test

1. Speeds change the tick rate only; a gene developed while paused shows as developing at once (OI-26).
2. Pause, then pan the map, open every panel and develop a gene: time doesn't move and the epoch stays visible.
3. Open and close the menu from a running and from a paused game: each stays as it was; Resume plays.
4. Back closes what is on top, and with nothing open opens the menu; End this era asks first.
5. At most five live numbers at every stage; numbers are never cut or shrunk, at 130% with a large population.
6. Stage tab on Cells, Complex life and Society: what it opened is true now, what it needs is the next stage's.
7. Card, stage moment, coach mark and news arriving together: one after the other, none over an open panel.
8. Make a save fail: the news, then the Save and quit dialog.
9. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- The five-number rule is a constraint (plan §1.4): new information goes into a sheet.
