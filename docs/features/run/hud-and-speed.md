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

The frame around the map during play.

- **HUD** (`docs/design/05-ux-ui-spec.md` §5.4): era bar, epoch, stage chip, population with trend, EP; from Society on a second row with the society meter (HUD 56 → 72 pt). Stage chip opens the **Stage sheet** (`docs/design/05-ux-ui-spec.md` §5.11, from `stageProgress`); population and EP open the Species sheet.
- **Dock:** speed control (pause, 1×, 2×, 4×), Genes and Log buttons with badges.
- **Clock** (docs/design/02-architecture.md §13.3): `TickScheduler` with a Flutter `Ticker`, at most `MAX_STEPS_PER_FRAME` steps per frame; the snapshot notifies once per batch.
- **Pause menu** (`docs/design/05-ux-ui-spec.md` §5.13): Resume, How to play, Settings, End this era (with confirmation, submits `EndRun`), Save and quit.
- **Banners and the stage moment** (`docs/design/05-ux-ui-spec.md` §5.10): the banner queue above the dock (one at a time, 4 s, doubled at large text) and the stage moment card; other features add their banner kinds.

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

1. Speeds change the tick rate only; a gene bought while paused shows as developing at once (OI-26).
2. Back on the map opens the pause menu; End this era asks first.
3. The HUD shows at most five live numbers at every stage.
4. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- The five-number rule is a constraint (plan §1.4): new information goes into a sheet.
