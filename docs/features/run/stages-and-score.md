---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M1
depends: ["[[society-and-civilization]]", "[[rivals]]"]
updated: 2026-12-05
---

# Stages, end of run and score

## Behavior

The four stages, how a run ends and how it is scored.

- **Stages** (STAGE, docs/design/01-systems-spec.md §5.14): Cells → Complex life (total population ≥ `P_COMPLEX` across ≥ `COMPLEX_REGIONS` regions) → Society → Civilization; `StageReached` and the `EP_STAGE` bonus; `stageProgress` in the snapshot lists what the next stage needs and what the player has, and what the later ones will ask for.
- **End** (END, §5.15): the run ends at extinction (no player population), at era end (`t + 1 ≥ ERA_TICKS`) or by `EndRun`; `RunEnded` with outcome, tier and score.
- **Score:** `W_EPOCH × epochs survived + W_STAGE[max stage] + W_PEAK × sqrt(peak)`, **stage first** (OI-02): V-15 guarantees each stage step outweighs the most epochs and peak can add. A full era counts all `EPOCHS_PER_ERA` epochs.
- **Tiers:** Extinct, Survivor, Society, Civilization; a species that reached Society and died out is Extinct, and its stage still scores.

## How to test

1. A higher stage always outranks a lower one in score, with any epochs and peak (fixture extremes).
2. Era end with `≥`: a save resumed after a balance patch shortened the era still ends.
3. Each tier is produced by a fixture run; `OutcomeView` carries tier, score, epochs, peak, seed, origin.
4. `stageProgress` lists the right lines and values at each stage.

---

## Context for agents

- The score formula is the same at every difficulty level (DIFF-4): eras are labeled (`OutcomeView.difficulty`), never converted. `BestEras` keeps, ranks and trims one list per level; `load(level)` reads one. Eras recorded before levels read as Gentle.
- Score weights are content (`balance.json`); the summary shows the three parts with their details (UX/UI spec §5.14).
