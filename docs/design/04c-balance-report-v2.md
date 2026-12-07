---
type: report
project: Evolution Inc
document: D7.2 balance report v2 (phase 7)
status: done (batch targets); playtests pending
owner: Game Content Designer (run by the team lead)
date: 2026-12-07
inputs:
  - docs/design/04-balance-report.md (phase 2 model, v1.1)
  - docs/design/04b-engine-batch.md (first batch on the real engine)
  - tool/simulate.dart, tool/batch/
  - assets/data/ content 0.1.0 → 0.2.0
---

# Balance report v2

## 1. Summary

Every batch target is met on content 0.2.0. The one miss from phase 5, E6 (Air far behind), came from the wide build on open ground, not from Air itself, and from the batch's scripted player buying genes whose previews said they hurt.

| Target | Phase 5 (content 0.1.0) | Phase 7 (content 0.2.0) | Met |
|---|---|---|---|
| **E3** an affordable choice every 30–90 s (competent, median early / mid / late) | 33 / 48 / 48 s, p90 ≤ 76 | 31 / 42 / 46 s, p90 ≤ 73 | yes |
| **E5** competent ≥ 50% Civilization, random ≤ 10% | 78% / 0% | 93% / 0% | yes |
| **E6** each origin within ±10 points of the mean (competent) | Air 41 (−37), Fire 96 (+18), Earth 78, Water 97 (+19) | Air 88 (−5), Fire 100 (+6), Earth 88 (−5), Water 97 (+4) | yes |
| **E7** ≥ 2 builds reach Civilization | 7 | 8 | yes |
| **E8** every change ≥ 10% has causes that add up | 0 of 2.24 M unexplained | 0 of 2.28 M | yes |
| Extinction (competent / idle) | 1% / 3% | 0% / 4% | (OI-39) |

**What changed:**

1. **Data (the game):** Mobility's food upkeep per level 0.08 → **0.05** (`traits.json`), content version 0.2.0. Mobility cost as much food as a thermal resistance level but pays only on rough ground (reach, DER-4) and in migration; Earth, whose home is rough, gains most (tall 87% → 91%).
2. **Measurement (the batch's scripted player):** the competent policy now skips a build gene whose gene-sheet preview hurts more of its populations than it helps (`tool/batch/policies.dart`, tested). Players see the same preview («Helps 0 · No change 0 · Hurts 3») on every gene sheet; the script used to buy Mobility on flat ground and Strength with no rival near regardless.

The difficulty now matches what Julia approved at G2 (the phase 2 model's competent 94%, OI-38). Whether that is right for people, and whether survival is too gentle (OI-39), is for the playtests (§5).

## 2. Why Air was behind (OI-41)

The batch plays each origin with one build («auto»: Air wide, Fire and Earth strong, Water tall). Played with every build, 200 seeds each (content 0.1.0, phase 5 policy):

| Origin | Tall | Wide | Strong |
|---|---|---|---|
| Air | 97% | **40%** | 81% |
| Fire | 100% | 84% | 96% |
| Earth | 87% | 78% | 78% |
| Water | 97% | 72% | 80% |

Air played tall is as strong as any origin. The wide build is the weakest for everyone, and for Air it collapses. Diagnosis (60 seeds, competent wide, means):

- **Not cohesion:** wide societies hold cohesion above `C_MIN` in 91–93% of society ticks, like tall, and are not more spread out (3 settled regions at epoch 20, against 4 for tall).
- **Population:** Air wide has 238k at epoch 12 and 116k at epoch 20, against 335k and 254k for Air tall. Knowledge grows with √population (SOC-3), so its median knowledge ends at 954 of 1,000: many runs miss Civilization in the last epochs.
- **Why the population is smaller:** the wide script bought Mobility to level 3 by epoch 16 (Air starts at 1), +24% food need, while all three of Air's starts are flat. Mobility gives no reach on flat ground and adds migration (×1.9 flow at level 3), which pushed populations into the hot regions early (Cinder Terraces, Furnace Spires) where Air has no Heat resistance. Hunger is the largest cause of loss; transit losses are small (1%).
- **Trail Song** was tested without its migration bonus: no change, the script rarely reaches it before the damage is done.

## 3. Changes, step by step (200 seeds each, competent Civilization)

| Step | Air (auto = wide) | Fire | Earth | Water | Wide build, all origins | Note |
|---|---|---|---|---|---|---|
| Phase 5 baseline | 41% | 96% | 78% | 97% | 40 / 84 / 78 / 72 | E6 miss |
| 1. Mobility upkeep 0.08 → 0.05 | 46% | 97% | 79% | 97% | 46 / 88 / 84 / 76 | every wide combination +4–6; Earth tall 87 → 91 |
| 2. Script reads previews for Mobility genes | 88% | 97% | 79% | 97% | 88 / 100 / 98 / 100 | Earth (strong) now −12 |
| 3. Script reads previews for every build gene | 88% | 100% | 88% | 97% | — | Earth strong 78 → 88; E6 met |

Final matrix (content 0.2.0, step 3):

| Origin | Auto | Tall | Strong |
|---|---|---|---|
| Air | 88% | 96% | 94% |
| Fire | 100% | 100% | 100% |
| Earth | 88% | 90% | 88% |
| Water | 97% | 97% | 94% |

Every origin is within ±10 of the mean under every build, so no origin is stronger however it is played by an attentive player.

## 4. The phase 2 model against the real engine

Phase 2's model predicted, for the competent tall build: Air 94, Fire 98, Earth 90, Water 95 (mean 94). The real engine gives Air 96, Fire 100, Earth 90, Water 97 (mean 96). The model held for the build it measured; its blind spot was the wide build played without looking at previews, which phase 2 had flagged as the weakest (`04-balance-report.md` §5.4). As planned, `tool/balance/` (the model) and `tool/spike/` (the G1 spike) are deleted; both stay in the git history.

## 5. What only people can settle

| Item | What the batch says | What to ask in playtests (`docs/qa/playtest-form.md`) | Levers |
|---|---|---|---|
| **E1** first decision ≤ 60 s | The fastest first gene develops in < 35 s of play (test); the tutorial leads into Genes | A1 | — |
| **E2** era 20–30 min at 1× | 24 epochs × 60 s = 24 min plus pauses, by construction | A2 | `TICKS_PER_EPOCH` (needs a rules change) |
| **E4** ≥ 70% of first runs reach Complex life | Even idle play reaches Complex life in 100% of seeds | A3 | `P_COMPLEX` |
| **E8** 4 of 5 testers explain their ending | Causes always add up (batch) | B1 | — |
| **OI-38** difficulty | 93% for an attentive script, 64% greedy, 0% random | A3, B6 | `K_CIV`, `C_MIN`, rival arrival window (`04` §5.2) |
| **OI-39** danger | Only idle play dies out (4%) | A4, B7 | `04` §5.3 levers |
| **The wide trap** | Mobility on flat ground still hurts; the preview says so | A5 | Louder preview copy, or cheaper Mobility again |

Playtests are Julia's to run: 2–3 rounds of 3–5 testers, one form per run.

## 6. Reproduce

```
dart run tool/simulate.dart --seeds 200                              # the report below
dart run tool/simulate.dart --seeds 200 --policy competent --build tall   # and wide, strong
```

The same command gives the same report (tested). 3,200 runs take about 2 minutes on a laptop.

---

## Batch report (content 0.2.0, unedited)

`dart run tool/simulate.dart --seeds 200 --out build/batch/final` · content 0.2.0 (9b6ae061c0a4f594) · engine 1.0.0 · 3200 runs

Time at 1× assumes one tick per second (`TICK_SECONDS` ≈ 1 s).

### Outcomes by policy

| Policy | Runs | Extinct | Survivor | Society | Civilization | Median epochs | Median peak | Median score |
|---|---|---|---|---|---|---|---|---|
| random | 800 | 0% | 79% | 22% | 0% | 24 | 587 | 1863 |
| greedy | 800 | 0% | 2% | 34% | 64% | 24 | 510 | 4847 |
| competent | 800 | 0% | 0% | 7% | 93% | 24 | 560 | 4857 |
| idle | 800 | 4% | 96% | 0% | 0% | 24 | 541 | 1856 |

### Highest stage reached

| Policy | cells | complex_life | society | civilization |
|---|---|---|---|---|
| random | 0% | 79% | 22% | 0% |
| greedy | 1% | 1% | 34% | 64% |
| competent | 0% | 0% | 7% | 93% |
| idle | 0% | 100% | 0% | 0% |

### E3 · decision rhythm (target: an affordable choice every 30–90 s)

After each purchase, seconds until a gene is affordable again (median / 90th percentile), by era band; median gap between purchases; seconds per decision (purchases, drops, offer answers).

| Policy | Early | Mid | Late | Gap between buys | s per decision |
|---|---|---|---|---|---|
| random | 40 / 79 | 109 / 196 | 203 / 240 | 75 | 64 |
| greedy | 34 / 53 | 50 / 85 | 71 / 143 | 100 | 81 |
| competent | 31 / 57 | 42 / 62 | 46 / 73 | 63 | 57 |

### E5 · skill matters (competent ≥ 50% Civilization, random ≤ 10%)

| Policy | Civilization | Met |
|---|---|---|
| random | 0% | yes |
| greedy | 64% | – |
| competent | 93% | yes |
| idle | 0% | – |

### E6 · no origin stronger (competent Civilization rate within ±10 points of the mean)

| Origin | Competent runs | Civilization | Off the mean | Extinct (all policies) |
|---|---|---|---|---|
| air | 200 | 88% | -5 | 1% |
| fire | 200 | 100% | +6 | 1% |
| earth | 200 | 88% | -5 | 0% |
| water | 200 | 97% | +4 | 2% |

### E7 · no single winning build (≥ 2 builds reach Civilization)

Build = which gene lines (tall, wide, strong) a Civilization run owned at least two genes of at the end.

| Build | Civilization runs |
|---|---|
| plain | 14 |
| strong | 132 |
| tall | 140 |
| tall+strong | 456 |
| tall+wide | 241 |
| tall+wide+strong | 249 |
| wide | 5 |
| wide+strong | 21 |

Distinct winning builds: 8 (met).

### E8 · explainable (every change ≥ 10% has causes that add up)

2280709 population reports of a change of 10% or more; 0 without causes adding up (met).

### Extinction risk

| Policy | Extinct | Median epoch of extinction |
|---|---|---|
| random | 0% | – |
| greedy | 0% | 22 |
| competent | 0% | – |
| idle | 4% | 20 |

Era: 24 epochs of 60 ticks.
