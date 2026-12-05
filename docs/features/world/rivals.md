---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M1
depends: ["[[growth-and-migration]]", "[[genes-and-trees]]", "[[events-and-climate]]"]
updated: 2026-12-05
---

# Rival species and predation

## Behavior

Two game-controlled species arrive mid-game: the Pale Drifters, a cold grazer, and the Cinder Stalkers, a heat-loving predator.

- **Arrival** (RIV, docs/design/01-systems-spec.md §5.12): each rival arrives in its window (`minEpoch`, `maxEpoch`, minimum stage), warned one epoch ahead (`RivalWarned`), entering the best region whose **normal** dials pass its entry filter (CR-02), judged by fit × reach under the current dials; simultaneous arrivals don't see each other. No fallback: V-14 guarantees a match.
- **AI:** every `aiEveryEpochs`, a rival raises the trait level that most improves its strength per need in its regions, with small noise from its own stream `rival:<id>`; it never raises Strength or Efficiency (OI-09, balance step 3). `RivalEvolved` events.
- **Predation** (PRED, §5.4): the Stalkers kill prey in shared regions (reduced by the prey's Strength), gaining prey food; kills come before competition and are never fed twice.
- **Rival extinction:** `SpeciesExtinct` when a rival has no population left.

## How to test

1. «Relabel» with the two rivals swapping indices: each rival's state is identical bit for bit, by id (docs/design/02-architecture.md §15).
2. Over many seeds every rival arrives in its window, in a region its normal-dial filter allows.
3. Predation books balance: prey losses equal kills; predator prey food matches PRED-3.
4. The rival AI never raises Strength or Efficiency.

---

## Context for agents

- Rival names are plural in both languages («the Pale Drifters», «los Errantes Pálidos»); UI copy relies on it.
- In the UI, rivals are triangles (Drifters up, Stalkers down): never only a color.
