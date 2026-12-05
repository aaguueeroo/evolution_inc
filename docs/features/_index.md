---
type: index
project: Evolution Inc
tags: [index, project/evolution-inc]
updated: 2026-12-05
---

# Evolution Inc features

Every user-facing capability of Evolution Inc, grouped by area. Agents read this file first. Specs were written in phase 4 of [`docs/GAME_PLAN.md`](../GAME_PLAN.md) from the approved designs (`docs/design/`); each is built with `ship-feature` in the order below.

## simulation

- [[content-catalog]]: loads and validates the seven content files · M1 · `in-progress`
- [[sim-core]]: the pure-Dart engine: API, commands, pipeline, random streams, snapshot, events · M1 · `in-progress`
- [[growth-and-migration]]: fit, competition, growth, migration, causes · M1 · `in-progress`
- [[batch-simulator]]: headless batch runs with scripted players for balance · M1 · `in-progress`

## world

- [[regions-and-food]]: dials, global climate, local shifts, food stock · M1 · `in-progress`
- [[events-and-climate]]: scheduled and deck events, warnings, route changes · M1 · `in-progress`
- [[rivals]]: the two rival species, their AI and predation · M1 · `in-progress`
- [[world-map]]: the Flame world map · M2 · `in-progress`
- [[region-sheet]]: one region's conditions, populations and causes · M2 · `in-progress`
- [[event-cards-and-offers]]: warning, offer and Civilization cards; pausing for decisions · M2 · `in-progress`

## evolution

- [[genes-and-trees]]: gene trees, buying, development, dropping, EP, free mutations, fit preview · M1 · `in-progress`
- [[gene-trees-ui]]: Genes screen, gene sheet, species sheet · M2 · `in-progress`

## society

- [[society-and-civilization]]: society, cohesion, knowledge, civilization · M1 · `in-progress`
- [[society-panel]]: society meter and sheet · M2 · `in-progress`

## run

- [[stages-and-score]]: stages, end of run, score and tiers · M1 · `in-progress`
- [[save-format]]: save JSON, versions, replay · M1 · `in-progress`
- [[new-run-setup]]: origin pick and start placement · M2 · `in-progress`
- [[hud-and-speed]]: HUD, dock, speed, pause menu, banners, stage sheet · M2 · `in-progress`
- [[event-log]]: the run's log · M2 · `in-progress`
- [[save-and-resume]]: autosave, Continue, save errors · M2 · `in-progress`
- [[summary-and-leaderboard]]: run summary and Best eras · M2 · `in-progress`

## shell

- [[app-shell]]: app frame, theme, languages, navigation, Title · M2 · `in-progress`
- [[settings-and-languages]]: settings, haptics, reduce motion · M2 · `in-progress`
- [[tutorial]]: first-run coach marks and How to play · M2 · `in-progress`

## Build order

A feature starts when the features it depends on are merged. Within a milestone, features with no dependency between them may be built in parallel worktrees if their files don't overlap.

### M1 — headless engine (phase 5)

| # | Feature | Depends on |
|---|---|---|
| 1 | [[content-catalog]] | — |
| 2 | [[sim-core]] | [[content-catalog]] |
| 3 | [[regions-and-food]] | [[sim-core]] |
| 4 | [[growth-and-migration]] | [[regions-and-food]] |
| 5 | [[genes-and-trees]] | [[growth-and-migration]] |
| 6 | [[events-and-climate]] | [[regions-and-food]] |
| 7 | [[rivals]] | [[growth-and-migration]], [[genes-and-trees]], [[events-and-climate]] |
| 8 | [[society-and-civilization]] | [[genes-and-trees]] |
| 9 | [[stages-and-score]] | [[society-and-civilization]], [[rivals]] |
| 10 | [[save-format]] | [[stages-and-score]] |
| 11 | [[batch-simulator]] | [[save-format]] |

### M2 — playable client (phase 6)

| # | Feature | Depends on |
|---|---|---|
| 1 | [[app-shell]] | [[sim-core]] |
| 2 | [[new-run-setup]] | [[app-shell]], [[world-map]] |
| 3 | [[world-map]] | [[app-shell]] |
| 4 | [[hud-and-speed]] | [[world-map]] |
| 5 | [[region-sheet]] | [[hud-and-speed]] |
| 6 | [[gene-trees-ui]] | [[hud-and-speed]], [[genes-and-trees]] |
| 7 | [[event-cards-and-offers]] | [[hud-and-speed]], [[genes-and-trees]], [[events-and-climate]] |
| 8 | [[society-panel]] | [[hud-and-speed]], [[society-and-civilization]] |
| 9 | [[event-log]] | [[hud-and-speed]] |
| 10 | [[save-and-resume]] | [[save-format]], [[hud-and-speed]] |
| 11 | [[summary-and-leaderboard]] | [[save-and-resume]], [[stages-and-score]] |
| 12 | [[settings-and-languages]] | [[app-shell]] |
| 13 | [[tutorial]] | [[new-run-setup]], [[gene-trees-ui]], [[event-cards-and-offers]], [[society-panel]] |

