---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M1
depends: ["[[genes-and-trees]]"]
updated: 2026-12-05
---

# Society and civilization

## Behavior

When the species can think together, a society forms; when it holds together long enough, it becomes a civilization.

- **Formation** (SOC, docs/design/01-systems-spec.md §5.13): Intelligence 3, Cooperation ≥ 1 and Communication ≥ 1 (and Complex life) form the society (`SocietyStateChanged`); cohesion starts at `C_START`.
- **Cohesion** (SOC-2, CR-01): moves toward its target `C_BASE + gain − K_COH_HUNGER × hunger below normal − K_COH_SPREAD × spread`; the snapshot carries the terms (`cohesionTerms`) for the Society sheet.
- **Knowledge:** grows with `sqrt(P)`, intelligence and communication while cohesion ≥ `C_MIN`; decays slowly below it.
- **Civilization** (SOC-4): knowledge reaches `K_CIV` while cohesion holds → `CivilizationReached`. It stays recorded even if the species later dies out. **The run continues** (OI-01): ending is the player's choice.
- No reproduction mode exists, so civilization never depends on sexual reproduction (C23).

## How to test

1. A fixture species that meets the conditions forms a society the same tick; one missing Communication doesn't.
2. The cohesion terms in the snapshot add up to the target.
3. Knowledge stops growing below `C_MIN` and decays at `K_DECAY`.
4. Civilization reached, then extinction: the outcome keeps the Civilization stage.

---

## Context for agents

- Culture sliders, innovations and dark ages are deferred (C34); don't add them here.
