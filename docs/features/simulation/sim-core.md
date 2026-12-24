---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[content-catalog]]"]
updated: 2026-12-05
---

# Simulation core

## Behavior

The heart of the game: a pure-Dart simulation that advances the world in ticks and tells the interface what happened.

- **API** (docs/design/02-architecture.md §6.1): `Simulation.newRun(content, origin, seed, difficulty)` takes the level's levers into the content (CR-08) and creates a run awaiting placement, with the origin's start regions and starting levels (RUN, docs/design/01-systems-spec.md §5.16); `submit(command)` applies a command at once, between ticks, running or paused (OI-26), and returns a snapshot; `step()` runs one tick while the run is running; `snapshot()`, `toSave()`, `replay(untilTick)`.
- **Commands** (docs/design/02-architecture.md §7, spec CMD in docs/design/01-systems-spec.md §5.17): `PlaceLife`, `BuyGene`, `DropGene`, `AnswerOffer`, `CollectPickup`, `EndRun`, each validated, applied or rejected with a `RejectionReason`; every command is logged with the tick about to run. No command can change the world (handlers only get the player's side, docs/design/02-architecture.md §6.2).
- **Tick pipeline:** the fixed order and simultaneity rule of docs/design/01-systems-spec.md §7. This feature builds the pipeline with every step wired; the steps' rules arrive with the other M1 features.
- **Randomness:** one seed, named streams (`climate`, `events`, `offers`, `pickups`, one per rival named `rival:<id>`), Xoshiro128** seeded by SplitMix32 (docs/design/02-architecture.md §10 D1). Only exact arithmetic and `sqrt` (docs/design/02-architecture.md §15 «sim is pure»).
- **Outputs:** an immutable `Snapshot` after every `step()` and `submit()` with every field of docs/design/02-architecture.md §9, including CR-04's `GeneView.preview`, `ticksLeft`, `devTicks` and `StartRegionView`; a list of `SimEvent`s per tick (docs/design/02-architecture.md §8) with causes that add up (spec CAUSE, docs/design/01-systems-spec.md §5.18).
- **Life only by placement:** nothing lives until `PlaceLife` (C16).
- **What the other M1 features add:** each registers its pipeline steps (the pipeline rejects steps out of spec order) and fills its snapshot fields; `BuyGene`, `DropGene` and `AnswerOffer` get their full rules with [[genes-and-trees]]. The end of a run (END-1..4) lives here already, since `EndRun` needs it.

## How to test

1. «sim is pure» and «Layers» tests of docs/design/02-architecture.md §15 pass.
2. «Determinism»: two runs with the same seed, origin and scripted command log give identical saves and event lists.
3. «No command edits the world»: every command kind in every run status, running and paused, leaves the world state identical.
4. «Life only by placement»: before `PlaceLife`, `step()` changes nothing.
5. Each `RejectionReason` is produced by a command in the state that causes it.
6. Snapshots are immutable (modifying a list throws) and built after both `step()` and `submit()`.

---

## Context for agents

- **Widgets never compute game rules:** everything the UI shows is in the snapshot. If a screen needs a value, add it here with a change request, never compute it in `lib/ui` or `lib/game`.
- The architecture document is the contract; deviations go through `docs/design/change-log.md`.
- Pause and speed are not commands: they belong to the app's `TickScheduler` (docs/design/02-architecture.md §13).
- **Difficulty** (CR-08, spec DIFF) is a run parameter that becomes an **effective catalog** once (`ContentCatalog.effective`, called by `newRun`, `load` and `replay`). No rule, system or widget asks the level; `Snapshot.difficulty` is for labels. Gentle returns the files' own catalog, the same object, so it can't drift.
- Pass the engine the catalog of the files, never an effective one: levers would apply twice, so it throws. `Simulation.content` is the effective one; `AppServices.content` is the files'.
- `playerModifiers` enter through `Genome.of`, so previews, fed bands and rates agree. A new formula must read `g.mod(key)`, not the balance.
- **Pickups** (CR-07, spec PICK) are the player's, not the world's: they live in `PlayerState`, so `CollectPickup` keeps «no command edits the world» true by type. Nothing in the ecology may ever read them; a test compares every tick's world with and without collecting.
- `PickupSystem` is the only system that draws random numbers inside an epoch. It has its own stream (`pickups`); a draw from any other stream there would shift the whole run.
- Two systems may share a pipeline step (T12: offer expiry, then pickup expiry). `PickupSystem` (T12b) must stay after `EpSystem` (T9): a pickup's value is that tick's income.
