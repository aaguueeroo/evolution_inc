---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[stages-and-score]]"]
updated: 2026-12-05
---

# Save format and replay

## Behavior

A run can be saved at any moment between ticks and continued exactly, and replayed from its command log.

- **Save** (docs/design/02-architecture.md §11): JSON with `schemaVersion`, `contentVersion`, `contentHash`, `engineVersion`, `seed`, `difficulty`, every random stream's state (`pickups` and `rivals: {id: state}` included), `tick`, `ticksPerEpoch`, the run state (including the pickups on the map, deck history and the bounded log of significant SimEvents, `LOG_SIZE`) and the command log.
- **Replay:** `replay(untilTick: t)` runs every tick before `t` and applies every command logged at or before `t`, so a save made right after a purchase while paused equals the replay.
- **Versions** (§11.2–11.3): same major content version → resume with the new numbers; a new major → the run can't continue (the app scores it and clears the slot); missing deck records load as `{drawn: 0, availableFrom: 0}`, missing rival or `pickups` streams are seeded as at run start. Migrators read older schema versions.

## How to test

1. «Save → load → continue», «Replay», «No NaN» and «Deck history» tests of docs/design/02-architecture.md §15 pass.
2. A save with an older `schemaVersion` loads through its migrator.
3. A save from another major content version reports «incompatible» without throwing.

---

## Context for agents

- **Schema 2** (CR-07): `player.pickups`, `player.nextPickup`, `rng.pickups`. The migrator leaves `rng.pickups` out on purpose: it lives in the app and can't reach the engine's streams, so `RngStreams.fromJson` seeds it.
- **Schema 3** (CR-08): top-level `difficulty`; older runs become `gentle`, whose levers are neutral. An unknown level is reported like a missing content id: the run can't continue, and its score goes to Gentle's list.
- `test/fixtures/saves/schema_<n>.json` are real saves written by the engine that shipped schema n. Never regenerate one; add the next when the schema changes.
- Saving and loading files, autosave and the Continue button are the app's job ([[save-and-resume]]); this feature is the format and the engine side.
