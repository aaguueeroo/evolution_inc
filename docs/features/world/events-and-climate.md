---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[regions-and-food]]"]
updated: 2026-12-05
---

# Events and climate schedule

## Behavior

The world changes on its own, and big changes are warned one epoch ahead.

- **Scheduled** (`world.json`, EVT, docs/design/01-systems-spec.md §5.11): the Long Winter (global −1 for 4 epochs), the Warm Pulse (+1 for 3), the Land Bridge (a route opens for good) and the Great Flood (a route closes for 4 epochs), each with seed jitter from the `events` stream.
- **Deck:** from epoch 3, a draw each epoch with chance `DECK_CHANCE`; weights by base × stage × era band; `maxCount` and `cooldownEpochs` counted from the event's end; never a draw while an instance is scheduled, warned or active; never a warning that couldn't start before the era ends (OI-27). Targets by filters (occupied regions, food, temperature, terrain).
- **Effects:** global climate, dial deltas (temporary or permanent), route open/close, population loss (one-off or per tick, crowding-scaled), stock fraction.
- **Lifecycle** (docs/design/01-systems-spec.md §8.4): scheduled → warned (`EventWarned`) → active (`EventStarted`) → ended (`EventEnded`), at epoch boundaries only; `RouteChanged` and `ConditionsChanged` with the event as cause.
- **Deck history** (`drawn`, `availableFrom` per deck event) is part of the run state and the save.

## How to test

1. «Deck history» test of docs/design/02-architecture.md §15: save mid-cooldown, load, continue → same draws.
2. Over many seeds, no deck event is warned at the last boundary and none is drawn twice while one is warned or active.
3. Each effect kind changes exactly its target (world, region or route) and reverts when temporary.
4. Burning Hail never starts before epoch 17; Eruption only targets inhabited regions.

---

## Context for agents

- **An event has two names:** `name` on its own (titles, chips, the news of what is coming) and `nameInSentence`, with its article, inside a sentence and in the rows of causes (`Names.eventInSentence`, rule V-22). In Spanish write the sentence so that no «de» or «a» comes right before it: the code doesn't make «del» or «al».
- Event and warning texts come from `events.json`; region names in log lines come from the event's target (OI-33).
- Texts with numbers (durations, fractions) must match the data: balance report §9 lists them.
