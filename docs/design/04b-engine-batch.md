---
type: report
project: Evolution Inc
document: D5.3 first batch on the real engine (evidence for G5)
date: 2026-12-06
inputs:
  - tool/simulate.dart (architecture §18)
  - assets/data/ content 0.1.0
---

# First batch on the real engine

*Superseded by `04c-balance-report-v2.md` (phase 7, content 0.2.0), which resolves the E6 miss below.*

The phase 5 batch simulator played 200 seeds × 4 origins × 4 policies (3,200 runs) on the production engine in 2 min 40 s on a laptop (8 isolates). The report below is the tool's output, unedited; the same command gives the same report.

**Against the targets** (`docs/GAME_PLAN.md` §4.3):

- **E3 met** for the competent policy: a gene is affordable again a median 33 / 48 / 48 s after each purchase (early / mid / late), one decision every 58 s.
- **E5 met:** competent 78% Civilization, random 0%. Greedy reaches 64%.
- **E6 not met:** competent Air reaches Civilization in 41% of seeds, Fire 96%, Earth 78%, Water 97% (mean 78%). Recorded as OI-41 for phase 7 tuning, with OI-38.
- **E7 met:** 7 distinct builds reach Civilization.
- **E8 met:** 0 of 2.2 million population reports of a change ≥ 10% lack causes that add up. The batch first found 1,143 that didn't: a founding population counted its founders twice in its first report. The engine was fixed and a test now covers it.
- **Survival is gentle** (OI-39): only idle play dies out, in 3% of seeds.

The phase 2 model predicted 94% for the competent policy; the real engine gives 78%, mostly from Air. Phase 7 compares the two once, then deletes `tool/balance/` and `tool/spike/`.

---

## Report

`dart run tool/simulate.dart --seeds 200` · content 0.1.0 (bb8daa887fabbbbe) · engine 1.0.0 · 3200 runs

Time at 1× assumes one tick per second (`TICK_SECONDS` ≈ 1 s).

### Outcomes by policy

| Policy | Runs | Extinct | Survivor | Society | Civilization | Median epochs | Median peak | Median score |
|---|---|---|---|---|---|---|---|---|
| random | 800 | 0% | 78% | 23% | 0% | 24 | 572 | 1862 |
| greedy | 800 | 0% | 2% | 34% | 64% | 24 | 502 | 4846 |
| competent | 800 | 1% | 0% | 21% | 78% | 24 | 497 | 4849 |
| idle | 800 | 3% | 97% | 0% | 0% | 24 | 535 | 1855 |

### Highest stage reached

| Policy | cells | complex_life | society | civilization |
|---|---|---|---|---|
| random | 0% | 78% | 23% | 0% |
| greedy | 1% | 1% | 34% | 64% |
| competent | 0% | 0% | 22% | 78% |
| idle | 0% | 100% | 0% | 0% |

### E3 · decision rhythm (target: an affordable choice every 30–90 s)

After each purchase, seconds until a gene is affordable again (median / 90th percentile), by era band; median gap between purchases; seconds per decision (purchases, drops, offer answers).

| Policy | Early | Mid | Late | Gap between buys | s per decision |
|---|---|---|---|---|---|
| random | 40 / 79 | 111 / 196 | 204 / 244 | 75 | 64 |
| greedy | 35 / 53 | 50 / 84 | 72 / 143 | 100 | 81 |
| competent | 33 / 55 | 48 / 67 | 48 / 76 | 72 | 58 |

### E5 · skill matters (competent ≥ 50% Civilization, random ≤ 10%)

| Policy | Civilization | Met |
|---|---|---|
| random | 0% | yes |
| greedy | 64% | – |
| competent | 78% | yes |
| idle | 0% | – |

### E6 · no origin stronger (competent Civilization rate within ±10 points of the mean)

| Origin | Competent runs | Civilization | Off the mean | Extinct (all policies) |
|---|---|---|---|---|
| air | 200 | 41% | -37 ⚠ | 2% |
| fire | 200 | 96% | +18 ⚠ | 0% |
| earth | 200 | 78% | +0 | 0% |
| water | 200 | 97% | +19 ⚠ | 1% |

### E7 · no single winning build (≥ 2 builds reach Civilization)

Build = which gene lines (tall, wide, strong) a Civilization run owned at least two genes of at the end.

| Build | Civilization runs |
|---|---|
| strong | 70 |
| tall | 128 |
| tall+strong | 378 |
| tall+wide | 197 |
| tall+wide+strong | 203 |
| wide | 21 |
| wide+strong | 137 |

Distinct winning builds: 7 (met).

### E8 · explainable (every change ≥ 10% has causes that add up)

2239094 population reports of a change of 10% or more; 0 without causes adding up (met).

### Extinction risk

| Policy | Extinct | Median epoch of extinction |
|---|---|---|
| random | 0% | – |
| greedy | 0% | 22 |
| competent | 1% | 22 |
| idle | 3% | 19 |

Era: 24 epochs of 60 ticks.
