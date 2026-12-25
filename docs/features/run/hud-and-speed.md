---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[world-map]]"]
updated: 2026-12-25
---

# HUD, dock, speed and pause menu

## Behavior

The frame around the world map during play, in landscape.

- **Strip on top:** epoch, stage (with the society meter inside it from Society on), population with its trend, EP; at the right the speed control and the menu. A line under it shows how far the era has gone. The epoch always shows, also while paused.
- **Speed:** pause, 1×, 2×, 4×. **Pause only pauses:** the player looks around, opens panels and develops genes with the time stopped. Speeds change the tick rate only.
- **Corner buttons:** **Genes** at the bottom left (how many good picks can be developed now and weren't seen yet, and how the genes developing are going: [[gene-trees-ui]]) and **World** at the bottom right (stage, society and log, with a dot while there are unseen entries). Above World, the map view button zooms in and back.
- **World panel:** three tabs, Stage, Society ([[society-panel]]) and Log ([[event-log]]). Stage says what this stage opened, what the next one needs and, in short, what the later ones will ask for. It opens on the Log when there is something unseen.
- **Species panel** from the population or the EP.
- **A collapse is news.** At the start of an epoch, if the species lost people over the last one and has under 75% of what it had an epoch before, or under 60% of three epochs before: «Your species is shrinking, mostly from hunger», with the loss that surely took the most (never old age), or without a cause. Never in epochs 1 and 2; at most every third epoch, or at once when the cause is another. Its tap opens the Species panel, which starts with what hurts it and what can help for as long as the fall lasts: [[gene-trees-ui]]. The fall is over as soon as the species has grown since the epoch began, and with it its news and its advice.
- **One panel at a time,** always at the right, beside the map. Back, ✕ or a tap on the map closes it.
- **Menu** (☰, or back with nothing open): Resume, How to play, Settings, Save and quit, End this era (asks first). It pauses; closing it returns to the state before it, so a paused game stays paused.
- **News:** one line at a time between the corner buttons; a chip names a world-wide climate event while it lasts; a new stage has its own short moment, and a bonus under it can still be taken.
- **News is only told while it is true:** a warning until what it warns of starts; what starts, ends or expires, in that epoch; a land settled while the species lives there, a land lost while it doesn't. A collapse goes first, then a lost land, without waiting for the line that shows; then the rest, in the order it came.
- **One interruption at a time:** a card goes first, then a stage moment, then a coach mark, then news. Nothing still true is lost by waiting. A line that something interrupts comes back, unless it showed for half its time: then it was read.
- **When saving fails,** the news says so, and Save and quit offers to try again or quit anyway; the last good save stays.

## Copy

`docs/design/07-ui-copy.md` §5 (HUD, dock), §11 (stage sheet lines, stage moment), §12 (pause menu).

## Design

`docs/design/08-landscape-ux.md` §2 (frame), §6.4 (game screen), §6.7 (Stage tab), §6.9 (menu), §6.14 (failed save), §7.3 (reading order); wording and queue rules in `docs/design/05-ux-ui-spec.md` §5.10.

Components (`lib/ui/play/`): `GameStrip` (`StageChip`, `SpeedControl`, `EraBar`, `SocietyMeter`), `CornerButton`, `GenesButton`, `MapViewButton`, `WorldConditionChip`, `PausedChip`, `NewsArea`, `StageMoment`, `StageTab`, `showGameMenu`.

## Screens

On the small phone (667×375).

| Running at 1× | Menu |
|---|---|
| ![](hud-and-speed-screens/hud-running.png) | ![](hud-and-speed-screens/menu.png) |

| Stage tab |
|---|
| ![](hud-and-speed-screens/stage-cells.png) |

| The species is collapsing | What hurts it and what can help |
|---|---|
| ![](hud-and-speed-screens/collapse-news.png) | ![](hud-and-speed-screens/collapse-panel.png) |

## How to test

1. Speeds change the tick rate only; a gene developed while paused shows as developing at once (OI-26).
2. Pause, then pan the map, open every panel and develop a gene: time doesn't move and the epoch stays visible.
3. Open and close the menu from a running and from a paused game: each stays as it was; Resume plays.
4. Back closes what is on top, and with nothing open opens the menu; End this era asks first.
5. At most five live numbers at every stage; numbers are never cut or shrunk, at 130% with a large population.
6. Stage tab on Cells, Complex life and Society: what it opened is true now, what it needs is the next stage's.
7. Card, stage moment, coach mark and news arriving together: one after the other, none over an open panel.
8. Let a species starve: the news, a tap, and a gene of the panel opens in Genes. Once it grows, both go.
9. Stay in Genes or in a card for an epoch while things happen, at 4×: no news tells what is over or already here, none repeats, and a lost land comes first.
10. Make a save fail: the news, then the Save and quit dialog.
11. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- The five-number rule is a constraint (plan §1.4): new information goes into a sheet.
- `lib/ui/widgets/game_frame.dart` holds the frame's geometry: the side inset used on both sides, the strip, the panel and card widths, and what covers the map (`MapController.cover`). Nothing else computes it.
- The game screen decides what may show: one thing at a time: cards first (`_drainCards`), then the stage moment, then the coach mark, then news (`_holdNews`); news and the stage moment also wait while Genes or the menu, with what opens over it, hides the game (`_whileBehind`: open any other full cover through it). An interrupted coach mark comes back.
- News that can stop being true says when in `NewsItem.stands`; `NewsQueue` asks it before showing it and, through `refresh`, at each new epoch. What goes first is its `NewsRank`.
- The menu gives back the clock it found; only Resume plays. Pause never opens the menu.
- The epoch stays in the strip while paused; «Paused» is a chip on the map, hidden while a coach mark shows: `NewsArea` shows it while there is no news.
- `DeclineWatch` (`lib/app/decline_watch.dart`, owned by `GameController`) sees every tick and judges at each `EpochStarted`. Nothing of it is saved: after Continue it speaks again once a whole epoch has gone by.
- A failed autosave is counted by `RunStore.failedAutosaves` and shown as news; `saveAndClose` keeps the run open when it fails, `closeUnsaved` leaves with the last good save.
