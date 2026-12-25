---
type: design
document: D1.1 systems spec
status: approved v1.2 (G1, Julia, 2026-12-05; CR-01, CR-02, CR-03 accepted by the team lead, 2026-12-05; CR-07 and CR-08 specified and built in the engine, 2026-12-22)
owner: Game Systems Designer
date: 2026-12-05
inputs:
  - docs/GAME_PLAN.md §2 (approved core), §3 (parameters), §6 (architecture baseline)
  - wiki/docs/02-world/*, 03-organisms/*, 04-simulation/*, 07-development/*
  - wiki/docs/08-design-management/confirmed-decisions.md (C01–C34)
  - tool/spike/ and docs/design/01a-spike-report.md (evidence for COMP-1, DER-4, MIG-1, MIG-4)
---

# Evolution Inc. — Systems spec

This document turns the approved core (plan §2) and the parameter baseline (plan §3) into rules an engineer can implement without guessing and a tester can check with a small scenario. It defines **what the simulation computes**; `02-architecture.md` defines **how the code is organized** around it; the content files in `assets/data/` (validated by `schemas/`) give the **numbers**.

**Changes since G1** (accepted by the team lead, 2026-12-05; details in `change-log.md`): CR-01 cohesion's hunger is measured below each population's normal fed level (GROW-4, SOC-2); CR-02 start rules and rival entry filters read normal dials (EVT-1, RIV-2, RUN-2); CR-03 private food is bounded (DER-7, V-15). Also GENE-7 states that combination genes pin their parents, and MIG-3's stability check includes stress.

**Changes of 2026-12-22** (accepted by Julia in the plan of that day): **CR-07** map pickups (§5.19 PICK, EP-2, MIG-7, step T12b); **CR-08** difficulty levels (§5.20 DIFF, RUN-1). Until the developer builds them, the engine and `assets/data/` are those of content 0.2.0.

**No number in this document is a balance value.** The first guesses of CR-07 and CR-08 (§5.19, §5.20) are starting points for the Game Content Designer's batch. Every coefficient is a named constant with a unit and an allowed range. The first values come from phase 2 (`balance.json`); the spike's placeholders live only in `tool/spike/placeholders.dart`.

## Contents

1. [Conventions](#1-conventions)
2. [Scope guard](#2-scope-guard)
3. [Time](#3-time)
4. [Parameter dictionary](#4-parameter-dictionary)
5. [Rules](#5-rules)
6. [Interaction matrix](#6-interaction-matrix)
7. [Tick pipeline and simultaneity rule](#7-tick-pipeline-and-simultaneity-rule)
8. [State machines](#8-state-machines)
9. [Traceability: C01–C34](#9-traceability-c01c34)
10. [Deviations from the plan](#10-deviations-from-the-plan)

---

## 1. Conventions

| Item | Convention |
|---|---|
| Rule ids | `SYSTEM-n` (e.g. `COMP-2`). Tests and code comments cite them. |
| Constants | `UPPER_SNAKE` here. In `balance.json` and Dart the same name in lowerCamelCase, mechanically (`K_CAP` → `kCap`, `REGROW_FLOOR` → `regrowFloor`). No other mapping exists. |
| Per-gene constants | Live with their definition (`traits.json`, `genes.json`, `origins.json`, `events.json`, `rivals.json`), not in `balance.json`. |
| Symbols | `r` region, `x` species, `p = (x, r)` population, `P` population size, `L(g)` the species' level of gene `g`, `e` epoch index, `t` tick. |
| Units | **food** (abstract food unit), **pop** (abstract population unit; the UI chooses how to display it), **EP**, **tick**, **epoch**, **level** (integer gene or dial level). |
| Numbers | Population, food, EP, cohesion and knowledge are `double`. Dials, levels, ticks and epochs are `int`. Only `+ − × ÷`, `sqrt`, `min`, `max`, `clamp`, `floor`, `ceil` are used (determinism, `02-architecture.md` §10). Integer durations use integer arithmetic (GENE-5). |
| `clamp(v, lo, hi)` | `min(hi, max(lo, v))`. |
| Ids | Content ids are lowercase `snake_case` strings, stable forever once released (saves refer to them). Fixed ids the rules refer to: traits `heat_resistance`, `cold_resistance`, `mobility`, `efficiency`, `strength`, `intelligence`, `cooperation`, `communication`; origins `air`, `fire`, `earth`, `water`; stages `cells`, `complex_life`, `society`, `civilization`; dials `temperature`, `terrain`, `food`. |
| Species order | The player is species index 0; rivals follow in `rivals.json` order. Index is the **last** tie-break, used only between entries that are otherwise identical (§7.2). |
| Content order | Ties between content items (regions, routes, traits, genes, events) are broken by their position in the content file, never by comparing id strings. |

## 2. Scope guard

Everything here stays inside the approved core: **7 regions, 3 dials, one food stock per region, 8 genes, 2 rivals, 4 stages**. Nothing below adds a system. Items that look like additions are named parts of systems the core already has:

| Looks new | Why it is inside the core |
|---|---|
| Gene **modifiers** (GENE-9) | The closed list of effects that combination genes and free-mutation drawbacks may have. Both are in the core (§2.4); they need an effect that is not "+1 level". |
| **Private food** (DER-7) | Fire's and Earth's abilities as written in §2.2 and §3.2. Not a second stock. |
| **Crowding** (COMP-5) | The measure behind "plague (worse in crowded regions)" (§3.4). |
| **Gather share** (COMP-1) | A constant inside the competition rule, needed so a depleted region can recover (spike finding F1). |
| **Pickups** (PICK, CR-07) | Another way to receive EP the core already gives (first population in a region; natural selection). They touch only the player's EP, never the world, a population or a gene. |
| **Difficulty levels** (DIFF, CR-08) | The same rules with other constants, chosen before the run. No rule reads the level. |

Deferred (C34 and plan §4.1 "Later"): culture sliders, innovations, land vs. water, sea level, reproduction modes, speciation, dark ages, codex, extra traits, element × form skills, food webs, rival societies, online leaderboards, endless mode.

## 3. Time

| Unit | Definition | Constant |
|---|---|---|
| Tick | One simulation step. The app runs one tick every `TICK_SECONDS / speed` seconds of wall time. | `TICK_SECONDS` (s, 0.25..2; read only by the app scheduler) |
| Epoch | `TICKS_PER_EPOCH` ticks. Epoch `e` starts at tick `t = e · TICKS_PER_EPOCH`. Events, climate shifts, offers and rival decisions happen only at epoch boundaries. | `TICKS_PER_EPOCH` (ticks, 10..600) |
| Era | One run: `ERA_TICKS = TICKS_PER_EPOCH · EPOCHS_PER_ERA` ticks. Fixed length. | `EPOCHS_PER_ERA` (epochs, 5..100) |

- **Ticks start at placement.** Before `PlaceLife` the run is waiting and time does not advance (C16: nothing lives until the player places it).
- **Epoch boundary** = the start of a tick whose index is a multiple of `TICKS_PER_EPOCH`, including tick 0.
- Target pacing (E2): `ERA_TICKS · TICK_SECONDS` ≈ 20–30 minutes at 1×. The content test warns outside that range.

---

## 4. Parameter dictionary

### 4.1 Run state and derived values

Layer: **content** (fixed during a run), **slow** (dials and routes: change at epoch boundaries), **fast** (change every tick), **derived** (recomputed from other values, never stored), **record** (bookkeeping for score and reports).

| Id | Owner | Type | Range | Unit | Layer | Written by | Read by |
|---|---|---|---|---|---|---|---|
| `region.temperature` (T) | Region | int | −2..+2 | level | slow | ENV-2, EVT-4 (permanent delta) | ENV-1 |
| `region.terrain` (H) | Region | int | 0..3 | level | slow | EVT-4 (permanent delta) | ENV-1 |
| `region.food` (F) | Region | int | 1..5 | level | slow | ENV-2, EVT-4 (permanent delta) | ENV-1 |
| `region.normal` (T₀, F₀) | RegionDef | int | as above | level | content | — | ENV-2 |
| `region.stock` (S) | Region | double | 0..Cap | food | fast | FOOD-2, FOOD-3, COMP-4, EVT-4 | COMP, MIG-2, snapshot |
| `route.open` | Route | bool | — | — | slow | EVT-4 (permanent) | ENV-1 |
| `route.cost` | RouteDef | int | 1..3 | level | content | — | MIG-5 |
| `T_eff`, `H_eff`, `F_eff` | Region | int | ±`T_EFF_LIMIT`; 0..3; 1..5 | level | derived | ENV-1 | DER, FOOD, MIG, EVT filters |
| `G` (global climate) | World | int | −2..+2 | level | derived (from active events) | ENV-1 | ENV-1 |
| `open_eff` | Route | bool | — | — | derived | ENV-1 | MIG-3 |
| `Cap` | Region | double | > 0 | food | derived | FOOD-1 | FOOD, COMP |
| `P` (size) | Population | double | ≥ 0 | pop | fast | RUN-2, GROW-3, MIG-6, EVT-4, OFFER-3 | everything |
| `settled` | Population | bool | — | — | record | MIG-7 | STAGE-1, SOC-2, events |
| `baseLevels` | Species | map trait→int | 0..max | level | slow | RUN-1 (origin bias), RIV-3, OFFER-4 | GENE-1 |
| `owned` | Species (player) | ordered list of gene ids | — | — | slow | GENE-5, GENE-7 | GENE-1, GENE-3 |
| `progress` | Species | list of GeneProgress | — | ticks | fast | CMD, GENE-5/7, OFFER-2, RIV-3 | GENE-5/7 |
| `modifiers` (timed) | Species | list of {key, factor, untilEpoch} | factor 0.5..1.5 | — | slow | OFFER-3 | GENE-9 |
| `surcharges` | Species (player) | map gene→factor | ≥ 0 | — | slow | OFFER-3 (set), GENE-7 (cleared on drop) | DER-1 |
| `L(g)` (trait level) | Species | int | 0..max(g) | level | derived | GENE-1 | DER, SOC, STAGE |
| `u` (upkeep per capita) | Population | double | > 0 | food/(pop·tick) | derived | DER-1 | DER-6 |
| `s_heat`, `s_cold`, `s` (thermal stress) | Population | int | 0..`T_EFF_LIMIT` | level | derived | DER-2 | DER-3, GROW-2 |
| `φ` (fit) | Population | double | `FIT_MIN`..1 | — | derived | DER-3 | DER-5, GROW-1, MIG |
| `α` (reach) | Population | double | `REACH_MIN`..1 | — | derived | DER-4 | DER-8, COMP-3, MIG-2 |
| `w` (weight) | Population | double | ≥ 0 | pop | derived | DER-5 | COMP-2 |
| `N` (need) | Population | double | ≥ 0 | food/tick | derived | DER-6 | DER-7/8, COMP-3 |
| `priv` (private food) | Population | double | 0..N | food/tick | derived | DER-7 | DER-8, COMP-3 |
| `prey` (predator's prey food) | Population | double | 0..N | food/tick | derived | PRED-3 | DER-8, COMP-3 |
| `c` (gather claim) | Population | double | ≥ 0 | food/tick | derived (after PRED, step T5) | DER-8 | COMP-2, COMP-5 |
| `a` (gathered) | Population | double | 0..c | food/tick | derived (tick-local) | COMP-2 | COMP-3/4 |
| `σ` (fed ratio) | Population | double | 0..1 | — | derived (tick-local) | COMP-3 | GROW, MIG-1, SOC-2, snapshot |
| `σ*`, `σref` (normal fed level) | Population | double | `σ*` > 0; `σref` 0..1 | — | derived | GROW-4 | SOC-2, snapshot fed band (OI-11), MIG-3 and V-15 checks |
| `λ` (water level) | Region | double | ≥ 0 or ∞ | food/(pop·tick) per unit weight | derived (tick-local) | COMP-2 | MIG-2 |
| `spare` (unclaimed food) | Region | double | ≥ 0 | food/tick | derived (tick-local) | COMP-2 (`A − Σ a` when every claim was met, else 0) | MIG-2, MIG-3 |
| `rate` (net growth per unit) | Population | double | −1..`K_BIRTH · M_births` | 1/tick | derived (tick-local) | GROW-3 | MIG-2, MIG-3 |
| `χ` (crowding) | Region | double | 0..`CROWDING_CAP` | — | derived (tick-local) | COMP-5 | EVT-4 (plague) |
| `h` (harshness) | Population | int | ≥ 0 | level | derived | DER-9 | EP-1 |
| `kills` | Population | double | 0..P | pop/tick | derived (tick-local) | PRED-2 | GROW-2 |
| `ep` | Player | double | ≥ 0 | EP | fast | EP-1/2, PICK-3/4, CMD BuyGene | CMD, snapshot |
| `revealed` | Player | set of gene ids | — | — | record (grows only) | GENE-3 | GENE-4, snapshot |
| `declined` | Player | map gene→epoch of the last «no» | — | — | slow | OFFER-2 | OFFER-1 |
| `pendingOffer` | Player | {gene, drawback, expiresAt} or none | — | tick | slow | OFFER-1/2 | CMD AnswerOffer |
| `regionsEverSettled` | Player | set of region ids | — | — | record | MIG-7 | PICK-1 |
| `pickups` | Player | list of {id, region, kind, value, expiresAt}, in order of appearance | at most 1 per region | EP, tick | fast | PICK-1..4, CMD CollectPickup | PICK, snapshot |
| `nextPickup` | Player | int | ≥ 1 | — | record | PICK-1, PICK-2 | PICK-1, PICK-2 |
| `difficulty` | Run | enum `gentle`, `normal`, `harsh` | — | — | record (fixed at run start) | RUN-1 | DIFF-1 (effective content), snapshot, leaderboard |
| `C` (cohesion) | Society | double | 0..1 | — | fast | SOC-2 | SOC-3/4, snapshot |
| `C*` (cohesion target) | Society | double | 0..1 | — | derived | SOC-2 | SOC-2 |
| `K` (knowledge) | Society | double | 0..`K_CIV` | knowledge | fast | SOC-3 | SOC-4 |
| `society.state` | Society | enum | §8.5 | — | slow | SOC-5 | snapshot |
| `stage` | Run | enum | cells..civilization | — | slow | STAGE | GENE-4, EVT-2, RIV-1, END |
| `status` | Run | enum | §8.1 | — | slow | RUN, END | everything |
| `tick` | Run | int | 0..`ERA_TICKS` | tick | fast | pipeline | everything |
| `events` | Run | list of EventInstance | — | epoch | slow | EVT | ENV-1, GROW-2 |
| `rivals` (schedule) | Run | per rival: state §8.7 | — | epoch | slow | RIV | RIV |
| `rng` | Run | named streams: `climate`, `events`, `offers`, `pickups`, and one per rival (keyed by rival id; seeded from the name `rival:<id>`) | — | — | record | every random draw | — |
| `deck` | Run | per deck event: `{drawn, availableFrom}` | `drawn` ≥ 0; epoch | — | record | EVT-2 | EVT-2 |
| `peakPopulation` | ScoreCard | double | ≥ 0 | pop | record | END-1 | END-2 |
| `epochsSurvived` | ScoreCard | int | 0..`EPOCHS_PER_ERA` (whole epochs lived through) | epoch | record | END-1 | END-2 |
| `civilizationReached` | ScoreCard | bool | — | — | record | SOC-4 | END-4 |
| `report` | Population | {reportedSize, causes since} | — | — | record | CAUSE-2 | CAUSE-2 |

**Removed from plan §3 with a reason:**

| Plan item | Decision | Reason |
|---|---|---|
| `originBonus` in fit (§3.3) | Removed | §2.2 gives an origin a trait bias and one ability, no fit bonus. The bias already reaches fit through the trait level. Keeping it would make one origin stronger by an unexplained term (C29: no origin stronger). |
| `φ_max` | Removed (fit ≤ 1 by construction) | With no bonus term, fit can only go down from 1. |
| `log10` in EP income | Replaced by `sqrt` (EP-1) | `log` comes from the platform math library and can differ between devices and CI, breaking golden-trace tests. `sqrt` is exact under IEEE 754. Same intent: diminishing returns. OI-03. |
| `Population.fed`, `Population.stress` stored fields (§6.2) | Derived (σ, s) | They are recomputed every tick from other state; storing them would be a second source of truth. |
| `PlayerState.revealedGenes` | Kept as `revealed` | — |
| `k_shiftEvery` | Renamed `SHIFT_EVERY_EPOCHS` | Unit in the name. |

### 4.2 Constants

All live in `balance.json` unless the "File" column says otherwise. Ranges are **structural** (what the rules can handle), not balance. Plan symbols are listed where they differ.

| Constant | Unit | Allowed range | Meaning | Rule | Plan symbol |
|---|---|---|---|---|---|
| `TICK_SECONDS` | s | 0.25..2 | Wall time per tick at 1× | §3 | "≈ 1 s" |
| `TICKS_PER_EPOCH` | tick | 10..600 | Epoch length | §3 | — |
| `EPOCHS_PER_ERA` | epoch | 5..100 | Era length | §3 | — |
| `P_START` | pop | ≥ `P_MIN` | Size of the first population | RUN-2 | — |
| `EP_START` | EP | ≥ 0 | EP at placement | RUN-1 | — |
| `K_CAP` | food per Food level | > 0 | Capacity per Food level | FOOD-1 | `k_cap` |
| `K_REGROW` | food/(Food level·tick) | > 0 | Peak regrowth per Food level | FOOD-3 | `k_regrow` |
| `REGROW_FLOOR` | — | 0 < v < 1 | Regrowth at an empty or full stock, as a share of peak | FOOD-3 | (`g` shape) |
| `GATHER_SHARE` | 1/tick | 0 < v < 1 | Share of the standing stock all populations of a region can gather in one tick | COMP-1 | new (F1) |
| `U0` | food/(pop·tick) | > 0 | Base need per capita | DER-1 | `u0` |
| `upkeepPerLevel` (traits.json) | — | ≥ 0 | Upkeep per level of each trait | DER-1 | `k_up[g]` |
| `upkeep` (genes.json, per node) | — | ≥ 0 | Extra upkeep of a non-trait gene (combination) | DER-1 | — |
| `K_EFF` | per level | ≥ 0 | Need reduction per Efficiency level | DER-1 | `k_eff` |
| `T_EFF_LIMIT` | level | 3..4 | Bound on `|T + events + G|` (ENV-1 note) | ENV-1 | — |
| `K_T` | per stress level | 0..1 | Fit lost per stress level | DER-3 | `k_T` |
| `FIT_MIN` | — | 0 < v ≤ 1 | Lowest fit | DER-3 | `φ_min` |
| `K_H` | per terrain level | 0..1 | Reach lost per terrain level above Mobility | DER-4 | `k_H` |
| `K_INT` | per level | ≥ 0 | Reach gained per Intelligence level | DER-4 | `k_int` |
| `REACH_MIN` | — | 0 < v ≤ 1 | Lowest reach | DER-4 | `α_min` |
| `K_STR` | per level | ≥ 0 | Weight gained per Strength level | DER-5 | `k_str` |
| `K_BIRTH` | 1/tick | 0 < v ≤ 1 | Births per pop when fed and fit (MIG-3 divides by it) | GROW-1 | `k_birth` |
| `K_NATURAL` | 1/tick | 0..1 | Natural deaths per pop | GROW-2 | `k_natural` |
| `K_STRESS` | 1/(tick·level) | 0..1 | Deaths per pop per stress level | GROW-2 | `k_stress` |
| `K_STARVE` | 1/tick | 0..1 | Deaths per pop at zero food | GROW-2 | `k_starve` |
| `K_COOP` | per level | 0 ≤ v < 1/2 | Hunger losses avoided per Cooperation level | GROW-2 | (Cooperation effect) |
| `K_PRED` | prey pop/(predator pop·tick) | ≥ 0 | Hunting capacity | PRED-2 | (rival predation) |
| `PRED_HALF` | pop | > 0 | Prey exposure at which hunting reaches half capacity | PRED-2 | — |
| `PRED_MAX_SHARE` | 1/tick | 0..1 | Most of a prey population lost to predation per tick | PRED-2 | — |
| `K_DEF` | per level | ≥ 0 | Exposure reduction per Strength level | PRED-1 | (strength defense) |
| `K_PREY_FOOD` | food/pop | ≥ 0 | Food the predator gets per prey pop | PRED-3 | — |
| `K_MIG` | 1/tick | ≥ 0 | Outflow per unit of push and of relative growth gap | MIG-3 | — |
| `K_MOB` | per level | ≥ 0 | Outflow gained per Mobility level | MIG-3 | — |
| `MIG_MARGIN` | share of `K_BIRTH` | 0..1 | How much faster a migrant must grow at the destination than at home | MIG-3 | — |
| `MIG_MAX_SHARE` | 1/tick | 0..1 | Most of a population that can leave in one tick | MIG-3 | — |
| `K_TRANSIT` | per cost level | ≥ 0 | Transit loss per effective route cost | MIG-5 | (route cost) |
| `P_FOUND` | pop | > 0, ≤ `P_MIN` | Smallest flow that may found a new population | MIG-4 | new (F4) |
| `P_MIN` | pop | > 0 | Below this a population is removed | MIG-6 | — |
| `P_COLONY` | pop | > `P_MIN` | Size at which a population counts as settled | MIG-7 | `P_COLONY` |
| `CROWDING_CAP` | — | ≥ 1 | Upper bound of crowding | COMP-5 | — |
| `DEV_SLOTS` | genes | 1..5 | Genes developing at once (bought) | GENE-4 | `DEV_SLOTS` |
| `TIER_COST[1..4]` | EP | > 0 | Base cost per tree tier | GENE-6 | `base(tier)` |
| `K_COMPLEX` | per gene | ≥ 0 | Cost growth per gene owned or developing | GENE-6 | `k_complex` |
| `devTicks` (genes.json) | tick | ≥ 1 | Development time of a gene | GENE-5 | `dev` |
| `costFactor` (genes.json) | — | > 0 | Per-gene cost multiplier | GENE-6 | — |
| `DROP_PERCENT` | % | 1..500 (int) | Drop time as a percentage of development time | GENE-7 | — |
| `K_FREE` | 1/epoch | 0..1 | Chance of a free-mutation offer per epoch | OFFER-1, OFFER-4 | `k_free` |
| `OFFER_APT_CHANCE` | 1/offer | 0..1 | Chance that an offer is drawn among the genes that would do good now | OFFER-1 | new (CR-10) |
| `OFFER_TTL_TICKS` | tick | ≥ 1 | How long an offer waits for an answer | OFFER-2 | — |
| `OFFER_REPEAT_EPOCHS` | epoch | ≥ 0 | How long a declined gene isn't offered again | OFFER-1 | new (CR-10) |
| `offerDrawbacks` | list | ≥ 1 entry | Drawbacks an offer can carry (OFFER-3) | OFFER-3 | — |
| `K_EP` | EP/(tick·√pop) | ≥ 0 | EP from population | EP-1 | `k_ep` |
| `K_HARSH` | EP/tick | ≥ 0 | EP at 100% of population under moderate stress | EP-1 | `k_harsh` |
| `HARSH_MAX` | level | 1..6 | Highest harshness that still counts as "moderate" | EP-1 | — |
| `EP_STAGE[complex_life, society, civilization]` | EP | ≥ 0 | Stage bonus | EP-2 | "stage bonus" |
| `EP_COLONY` | EP | ≥ 0 | Value of the pickup for the first settlement of a region | PICK-1 | `P_COLONY` bonus |
| `PICKUP_EVERY_TICKS` | tick | 10..600 | Rhythm of natural-selection pickups | PICK-2 | new (CR-07) |
| `PICKUP_CHANCE` | — | 0..1 | Chance that one appears at each beat | PICK-2 | new (CR-07) |
| `PICKUP_TTL_TICKS` | tick | 5..`PICKUP_EVERY_TICKS` | How long any pickup stays on the map | PICK-1, PICK-2, PICK-4 | new (CR-07) |
| `PICKUP_MAX_ALIVE` | pickups | 1..7 | No natural-selection pickup appears while this many are on the map | PICK-2 | new (CR-07) |
| `PICKUP_HARSH_WEIGHT` | — | ≥ 1 | How many times likelier a region under moderate stress is than another | PICK-2 | new (CR-07) |
| `PICKUP_INCOME_TICKS` | tick | ≥ 0 | Value of a natural-selection pickup, in ticks of current EP income | PICK-2 | new (CR-07) |
| `PICKUP_MIN_EP` | EP | ≥ 1 (int) | Lowest value of a natural-selection pickup | PICK-2 | new (CR-07) |
| `DECK_START_EPOCH` | epoch | ≥ 1 | First epoch the deck can draw | EVT-2 | — |
| `DECK_CHANCE` | 1/epoch | 0..1 | Chance of a deck draw per epoch | EVT-2 | — |
| `BAND_EDGES[2]` | share of era | 0 < a < b < 1 | Ends of the early and mid bands | EVT-2 | "era progress" |
| `SHIFT_EVERY_EPOCHS` | epoch | ≥ 1 | Interval of local climate shifts | ENV-2 | `k_shiftEvery` |
| `SHIFT_TEMP_CHANCE` | — | 0..1 | Chance a shift moves Temperature (else Food) | ENV-2 | — |
| `SHIFT_RETURN_CHANCE` | — | 0..1 | Chance a displaced dial moves back toward normal | ENV-2 | "pulled back" |
| `SHIFT_MAX_DRIFT` | level | 1..2 | Most a dial can drift from normal through shifts | ENV-2 | — |
| `RIVAL_DEV_TICKS` | tick | ≥ 1 | Development time of a rival's new level | RIV-3, OFFER-4 | — |
| `SOC_INT`, `SOC_COOP`, `SOC_COMM` | level | **core: 3, 1, 1** | Society prerequisites | SOC-1 | §2.6 |
| `C_START` | — | 0..1 | Cohesion when the society forms | SOC-0 | — |
| `C_BASE` | — | −1..1 | Cohesion target before genes and pressures | SOC-2 | — |
| `K_COH_COOP`, `K_COH_COMM` | per level | ≥ 0 | Cohesion target per level | SOC-2 | "rises with" |
| `K_COH_HUNGER` | — | ≥ 0 | Cohesion target lost at total hunger | SOC-2 | "falls with hunger" |
| `K_COH_SPREAD` | per region | ≥ 0 | Cohesion target lost per settled region above `SPREAD_FREE` | SOC-2 | "spread" |
| `SPREAD_FREE` | regions | 1..7 | Settled regions without a spread penalty | SOC-2 | — |
| `K_COH_RATE` | 1/tick | 0 < v ≤ 1 | Speed at which cohesion moves to its target | SOC-2 | — |
| `C_MIN` | — | 0..1 | Cohesion needed to gain knowledge and to reach civilization | SOC-3/4 | `C_MIN` |
| `K_KNOW` | knowledge/(tick·√pop·level) | ≥ 0 | Knowledge rate | SOC-3 | `k_know` |
| `K_DECAY` | 1/tick | 0..1 | Knowledge lost per tick while it cannot grow | SOC-3 | "slowly decays" |
| `K_CIV` | knowledge | > 0 | Knowledge bar length | SOC-4 | `K_CIV` |
| `P_COMPLEX` | pop | > `P_COLONY` | Total population for Complex life | STAGE-1 | `P_complex` |
| `COMPLEX_REGIONS` | regions | **core: 2** | Settled regions for Complex life | STAGE-1 | §2.6 |
| `W_EPOCH` | points/epoch | ≥ 0 | Score per epoch survived | END-2 | D-16 |
| `W_STAGE[4]` | points | non-decreasing | Score per stage reached | END-2 | D-16 |
| `W_PEAK` | points/√pop | ≥ 0 | Score per √peak population | END-2 | D-16 |
| `REPORT_THRESHOLD` | — | 0 < v ≤ 0.1 | Relative change that triggers a `PopulationChanged` report | CAUSE-2 | E8 |

The `difficulty` block of `balance.json` (levers per level) is described in DIFF-2.

Per-origin ability parameters (`origins.json`) and per-event magnitudes (`events.json`) are content, listed in their schemas.

**Core values.** `SOC_INT`, `SOC_COOP`, `SOC_COMM` and `COMPLEX_REGIONS` are numbers Julia approved in §2.6. They are data so the rules have no magic numbers, but the content test fails if they differ from 3, 1, 1 and 2; changing them needs a `CR-xx` approved by Julia.

---

## 5. Rules

Each rule states the equation or decision table, then its edges. Steps run in the order of §7.

### 5.1 ENV — environment

**ENV-1 Effective dials** (derived every tick, after the epoch boundary):

```
G         = clamp( Σ delta of active global_climate effects , −2, +2 )
T_eff(r)  = clamp( T(r) + Σ active temporary temperature deltas on r + G , −T_EFF_LIMIT, +T_EFF_LIMIT )
H_eff(r)  = clamp( H(r) + Σ active temporary terrain deltas on r , 0, 3 )
F_eff(r)  = clamp( F(r) + Σ active temporary food deltas on r , 1, 5 )
open_eff  = route.open, unless an active temporary route effect targets it: then that effect's `open`
```

- Base dials (`T`, `H`, `F`) change only through ENV-2 and permanent event effects; base values stay inside the dial ranges (−2..+2, 0..3, 1..5).
- `G` is never stored: it is the sum of active global climate events (one source of truth). Ice age and warm period are events (EVT).
- Two route effects never overlap on one route (content rule V-13), so there is no tie.
- Edge: a Food dial cannot go below 1, so a region never has zero capacity.
- `T_EFF_LIMIT` is 3 or 4, never 2: an ice age (`G = −2`) must still make a Frozen region (−2) colder, and a warm period a Scorching one hotter. At 3, a level-3 resistance still cancels all thermal stress; at 4, an extreme climate event can overwhelm even maximum resistance. Plan §3.1 has no clamp (`T_eff = T + G`); the bound keeps stress inside the range resistances can answer (§10).

**ENV-2 Local climate shift** (epoch boundary `e ≥ 1` with `e mod SHIFT_EVERY_EPOCHS = 0`), stream `climate`:

1. Pick a region `r` uniformly.
2. Pick the dial: Temperature with probability `SHIFT_TEMP_CHANCE`, else Food.
3. Pick the direction:

| Dial vs. normal | Direction |
|---|---|
| equal | +1 or −1, 50/50 |
| above or below | toward normal with probability `SHIFT_RETURN_CHANCE`, else away |

4. Apply if the new value stays inside the dial range and within `SHIFT_MAX_DRIFT` of normal; otherwise skip this shift (no event).
5. Emit `ConditionsChanged(region, dial, from, to, cause: climate_shift)`.

Living things never change dials (§3.4); only ENV-2 and events do.

**ENV-3 Scheduled climate and route changes** (run start), stream `climate`: every entry of `world.climateSchedule` and `world.routeSchedule` becomes an EventInstance whose start epoch is `epoch + uniformInt(−jitterEpochs, +jitterEpochs)`, clamped to `1..EPOCHS_PER_ERA − 1`. From then on they follow EVT like any event.

### 5.2 FOOD — the food stock

**FOOD-1 Capacity:** `Cap(r) = K_CAP · F_eff(r)`.

**FOOD-2 Spoilage:** if `S > Cap` (the Food dial fell), `S ← Cap`. The difference is recorded as `spoiled` (cause: the event or shift that lowered the dial).

**FOOD-3 Regrowth:**

```
x = S / Cap
R = K_REGROW · F_eff · ( REGROW_FLOOR + (1 − REGROW_FLOOR) · 4 · x · (1 − x) )
S ← min(Cap, S + R)
```

- Slow when nearly empty or nearly full, fastest at half (plan §3.2). `REGROW_FLOOR > 0` lets an emptied region recover.
- Only the actual increase counts as regrowth in the books.
- Initial stock: `S = Cap` at run start.

**FOOD-4 Event removal:** a `stock_fraction` effect sets `S ← S · fraction` when the event starts (EVT-4).

**Food books (conservation, tested every tick):** `S_end = S_start − spoiled − removedByEvents + regrowth − Σ gathered`. Private food and prey food are explicit sources outside the stock; foraging loss (`(1 − α) · a`) is part of `gathered`.

> **Equilibrium (informative, from the spike).** Wherever populations are food-limited, the stock settles at the same share `x*` of capacity, set only by `GATHER_SHARE`, `K_REGROW / K_CAP` and `REGROW_FLOOR` (spike F2). Solving `R = GATHER_SHARE · (S + R)` gives, with `f = REGROW_FLOOR`, `q = GATHER_SHARE`, `c = q / (1 − q) · K_CAP / K_REGROW`:
> `x* = ( (4(1−f) − c) + sqrt( (4(1−f) − c)² + 16 f (1−f) ) ) / ( 8 (1−f) )`.
> Genes decide **how many** live there, not how full the food bar ends. The content test warns when `x* < 0.15` (regions settle almost empty: "over-grazed").

### 5.3 DER — derived values per population

Computed at the start of the tick's ecology (pipeline step T4) for every population with `P > 0`, from start-of-tick state; DER-8 alone waits for predation (step T5). Migration (MIG-2) and gene previews use the same functions per unit of population.

**DER-1 Upkeep per capita:**

```
U(x) = Σ_g upkeepPerLevel[g] · L(g)                       (every trait level, origin bias included)
     + Σ_{owned non-trait genes n} upkeep[n]                (combination genes)
     + Σ_{owned genes n with a surcharge} surcharge[n] · baseUpkeep(n)
u    = U0 · (1 + U(x)) · M_upkeep / (1 + K_EFF · L(efficiency))
```

`baseUpkeep(n)` is `upkeepPerLevel` of the trait `n` raises, or `upkeep[n]` for a non-trait gene. `M_upkeep` is the product of active `upkeep` modifiers (GENE-9). Every gene level costs food (C28, P1).

**DER-2 Thermal stress:** `s_heat = max(0, T_eff − L(heat_resistance))`, `s_cold = max(0, −T_eff − L(cold_resistance))`, `s = s_heat + s_cold`.

**DER-3 Fit:** `φ = clamp(1 − K_T · s, FIT_MIN, 1)`. `FIT_MIN > 0`, so a living population always has some weight.

**DER-4 Reach:** `α = clamp(1 − K_H · max(0, H_eff − L(mobility)) + K_INT · L(intelligence), REACH_MIN, 1)`.

Meaning: **the share of the food a population gathers that actually feeds it** on this terrain; the rest is spent getting to it. A population with reach `α` must gather `need / α` (DER-8). The spike rejected the other reading ("can take at most α of the stock"): it rewards rough terrain for a lone species (spike F3). The UI phrases it as "Reach 60%: food costs 1.7× to gather here".

**DER-5 Weight:** `w = P · φ · (1 + K_STR · L(strength))`.

**DER-6 Need:** `N = P · u`.

**DER-7 Private food** (Fire, Earth): if the species' origin ability is `private_food` and its condition holds in `r` (`dial_eff ≥ min`, e.g. Thermosynthesis: `T_eff ≥ +1`; Lithotrophy: `H_eff ≥ 2`), `priv = N · shareOfNeed`; else `priv = 0`. It never comes from the stock and never exceeds `N`. Because it grows with the population, a share at or above the population's normal fed level would let it grow without limit (σ could never fall below `σ*`, GROW-4); V-15 therefore rejects any `shareOfNeed ≥ σ*_min − 0.1` (CR-03).

**DER-8 Gather claim** (step T5, right after PRED-3, because it needs the predator's prey food): `c = max(0, N − priv − prey) / α`.

**DER-9 Harshness:** `h = s + max(0, H_eff − L(mobility))`.

### 5.4 PRED — predation

Only the rival whose definition has `predator: true` hunts. For its population `q` (size `Q`) in region `r` and every other species' population `i` in `r`, from start-of-tick sizes:

**PRED-1 Exposure:** `e_i = P_i · M_predation_loss(i) / (1 + K_DEF · L_i(strength))`.

**PRED-2 Kills:** `kills_i = min( P_i · PRED_MAX_SHARE , K_PRED · Q · e_i / (Σ_j e_j + PRED_HALF) )`.

**PRED-3 Prey food:** `prey_q = min( N_q , K_PREY_FOOD · Σ_i kills_i )`. Prey food above need is not used.

**PRED-4** Kills are deaths with cause `predation(ref: predator)` in GROW-2, applied in full: they are already capped at `PRED_MAX_SHARE · P_i`, so the predator is never fed for prey that does not die. The predator also competes for the stock with the rest of its need (DER-8).

Edges: no prey or no predator in `r` → no predation. The predator never hunts itself. Predation and competition both read start-of-tick sizes, so computing predation first (to know `prey_q`) gives nobody an advantage.

### 5.5 COMP — competition (simultaneous)

**COMP-1 Available food:** `A(r) = GATHER_SHARE · S(r)` (after FOOD-3). Only a share of the standing stock can be gathered per tick; without this a crashed region stays empty forever, because the survivors eat each tick's regrowth (spike F1).

**COMP-2 Weighted split, capped by claim (water-filling):**

```
if Σ c_i ≤ A:  a_i = c_i
else:          a_i = min(c_i, λ · w_i), with λ chosen so that Σ a_i = A
```

Algorithm: sort populations by `c_i / w_i` ascending, then by claim `c_i`, then by weight `w_i`, then by species index (a total order that reaches the index only between identical entries, §7.2); walk the list giving each `min(c_i, remaining · w_i / remaining weight)`; once one cannot be satisfied, every remaining population gets `remaining · w_j / remaining weight`, and `λ = remaining / remaining weight` at that point. If every claim was met, `λ = ∞` and `spare = A − Σ a` (the gatherable food nobody claimed); otherwise `spare = 0`. The result is unique, so the order populations are stored in cannot change it (spike check).

**COMP-3 Fed ratio:** `σ_i = clamp( (α_i · a_i + priv_i + prey_i) / N_i , 0, 1 )`; `σ_i = 1` if `N_i = 0`.

**COMP-4 Consumption:** `S ← S − Σ a_i`: one subtraction of the total, summed as §7.2 requires.

**COMP-5 Crowding:** `χ(r) = min(CROWDING_CAP, Σ c_i / A(r))`; `χ = CROWDING_CAP` if `A = 0` and claims exist; `χ = 0` with no populations.

> **For phase 2: "worse in crowded regions" in practice means "worse in regions at capacity".** A food-limited population settles at `σ*` (GROW-4), so in every region at capacity `χ ≈ 1 / σ*` whatever its size or density (about 1.37 with the spike's placeholders). A crowding-scaled plague therefore hits every settled region about equally hard and spares only regions still growing below capacity.

Guarantees (tested): `Σ a_i ≤ A ≤ S` (food is never handed out twice); `a_i ≤ c_i`; reordering species changes nothing.

Explanation: each population's snapshot keeps `need`, `fromUpkeep` (the part of need due to genes), `gathered`, `foragingLoss = (1 − α) · a`, `privateFood`, `preyFood`, and `takenByOthers = Σ_{j≠i} a_j`, so the UI can say why it is hungry (competition, terrain, upkeep or an empty stock).

### 5.6 GROW — growth and decline

From start-of-tick size `P` and this tick's `σ`, `φ`, `s`:

**GROW-1 Births:** `b = P · K_BIRTH · σ · φ · M_births`.

**GROW-2 Deaths, by cause:**

| Cause tag | Amount |
|---|---|
| `natural` | `P · K_NATURAL` |
| `heat` | `P · K_STRESS · s_heat · M_stress_deaths` |
| `cold` | `P · K_STRESS · s_cold · M_stress_deaths` |
| `hunger` | `P · K_STARVE · (1 − σ) · (1 − K_COOP · L(cooperation)) · M_starvation` |
| `predation(ref)` | `kills` (PRED-2) |
| `event(ref)` | `P · Σ active per-tick population_loss effects on r` (× `χ` when `crowdingScaled`) |

`predation` is applied in full (PRED-4). If the other channels add up to more than `P − kills`, each of them is scaled by `(P − kills) / Σ others` (shares of causes kept).

**GROW-3 Update:** `P ← P + b − Σ deaths` (never negative). One update per population per tick. It also records the population's realized net growth per unit, `rate = (b − Σ deaths) / P` with the start-of-tick `P`, which migration compares (MIG-2).

**GROW-4 Normal fed level** (CR-01). With these laws a food-limited population settles partly hungry (spike F5), at its own normal fed ratio:

```
K'_STARVE = K_STARVE · (1 − K_COOP · L(cooperation)) · M_starvation
σ*_p      = (K_NATURAL + K_STRESS · s · M_stress_deaths + K'_STARVE) / (K_BIRTH · φ · M_births + K'_STARVE)
σref_p    = min(1, σ*_p)
```

`σ*` includes the population's genes and modifiers (Cooperation and starvation modifiers lower it; stress and birth penalties raise it) but not predation or event losses. `σref` caps it at 1: a population that shrinks even when fully fed (`σ*_p ≥ 1`) has reference 1, so being fully fed never counts as hungry. This one definition serves two readers: the snapshot's fed band (thriving, at capacity, starving; OI-11, band edges set in phase 3), so the UI never shows a healthy population as starving, and cohesion's hunger (SOC-2).

### 5.7 MIG — migration

All flows are planned from the state after GROW and applied together (MIG-6).

**MIG-1 Push:** `push = 1 − σ · φ`. Hungry **or thermally stressed** populations leave. **Decided by Julia at G1 (OI-06):** the core rule now reads "hungry or stressed populations migrate"; before, it said "hungry populations migrate" (`push = 1 − σ`). With the migration rule below, both versions let a better-adapted species take over after a climate shift; the stress term makes it faster (warm species left at t = 450: 11.3 vs 18.3; 7.1 vs 26.8 in a harsher case), and it is the only way out for a population that is fully fed but shrinking because `K_NATURAL + K_STRESS·s > K_BIRTH·φ` (it never leaves under the core rule and dies in place; spike check `push`). Switching rules changes this one line.

**MIG-2 Growth a migrant would get.** Migration compares what one unit of species `x` actually gets at home with what it would get at each destination, in the unit that decides survival: net growth per tick.

- **Home**, and any destination where `x` already lives: that population's realized `rate` this tick (GROW-3).
- **A destination without `x`**: one unit of `x` under that region's effective dials and this tick's split:

```
w1     = φ · (1 + K_STR · L(strength))                 (DER-3, DER-5 for one unit)
priv1  = u · shareOfNeed where x's private-food ability applies, else 0
σe     = min(1, (α · spare(n) + priv1) / u)            if every claim in n was met (λ(n) = ∞)
       = min(1, (α · λ(n) · w1 + priv1) / u)            otherwise (λ(n): the water level of COMP-2)
rate   = K_BIRTH · σe · φ · M_births
       − K_NATURAL − K_STRESS · s · M_stress_deaths
       − K_STARVE · (1 − σe) · (1 − K_COOP · L(cooperation)) · M_starvation
       − pred1 − event1
```

In a region where every claim was met, the newcomer is fed from the food nobody claimed: an empty region full of food gives `σe = 1`, an empty region holding almost nothing gives almost nothing. `pred1 = min(PRED_MAX_SHARE, K_PRED · Q · e1 / (Σ e_j + PRED_HALF))` when a predator other than `x` lives in `n` (`e1`: PRED-1 for one unit); `event1`: the per-tick `population_loss` fractions active in `n` (× `χ(n)` when crowding-scaled). A predator newcomer counts no prey food (conservative). `φ`, `α`, `u`, `s` are DER-1..4 for `x`'s genes and `n`'s effective dials. Fit, reach, upkeep and competition all enter once, through `σe` and `φ`.

**MIG-3 Flows.** Destinations: neighbors over routes with `open_eff`; with the **Spores** ability also neighbors over closed routes and regions two routes away (any state), at `× sporeRate`. Each destination region counts once, by its best path: an open route (normal rate), else a closed route (spores), else a two-route path (spores; the cheapest by summed cost, ties by content order of the first route). For each destination with

```
gap_n  = ( rate_x(n) − rate_x(r) ) / K_BIRTH − MIG_MARGIN  >  0
flow_n = P · K_MIG · push · (1 + K_MOB · L(mobility)) · gap_n · M_migration · (sporeRate if spore path, else 1)
```

If `Σ flow_n > MIG_MAX_SHARE · P`, every flow is scaled down to that total. `P` is the size after GROW. A flow toward a region where `x` has no population and every claim was met is also capped at `α · spare(n) / u` units, so one flow never sends more founders than the unclaimed food there can feed. The cap is per flow: two flows founding the same empty region in one tick can together exceed it (harmless in review tests, since the founders are fully fed next tick; a phase 5 scenario test covers it, OI-30).

**Flows fade at rest, when the flow gain is below 1.** A population at equilibrium has `rate = 0`, so between settled regions every gap is negative and nothing moves (no permanent arrows, no transit deaths: spike check `rest`). Getting there without bouncing needs a modest flow gain. Near rest, two regions of one species at `P* ± x` see growth `r ≈ ∓(K_NATURAL + K_STARVE) · x / P*` (each region's food is fixed within the tick, so `σ ≈ σ* · P* / P`), so one tick of flow closes the gap by

```
MIG_GAIN = 2 · K_MIG · (1 + K_MOB · maxLevel(mobility)) · (1 − σ*) · (K_NATURAL + K_STARVE) / K_BIRTH
σ*       = (K_NATURAL + K_STARVE) / (K_BIRTH + K_STARVE)        (push ≈ 1 − σ* at fit 1)
```

times `x`. Below 1, regions approach rest without overshooting. From 1, a flow overshoots and reverses; past about 2 the linear overshoot grows each tick and only `MIG_MAX_SHARE` bounds it, unless the `MIG_MARGIN` dead zone absorbs it near rest. Spike check `stability` (two regions, one region emptied by a shock): gains 0.35 to 2.35 settle after one reversal; gain 3.5 with `MIG_MARGIN = 0`, and gain 5.9 capped at `MIG_MAX_SHARE = 0.2`, reverse every tick for the rest of the run with heavy transit losses. Thermal stress raises push and the effective gain (review round 3: 0.95 became 1.60 at stress 1, fit 0.65). The same derivation at stress `s` (GROW-4 rest, `push ≈ 1 − σ*·φ`) gives

```
MIG_GAIN(s, M_SD) = 2 · K_MIG · (1 + K_MOB · maxLevel(mobility)) · M_MIG_MAX
                    · (1 − σ*_s · φ_s) · (K_NATURAL + K_STRESS · s · M_SD + K_STARVE) / K_BIRTH
φ_s  = max(FIT_MIN, 1 − K_T · s)
σ*_s = (K_NATURAL + K_STRESS · s · M_SD + K_STARVE) / (K_BIRTH · φ_s + K_STARVE)
```

V-15 takes the **worst case**: the largest `MIG_GAIN(s, M_SD)` over every stress level `s = 0..T_EFF_LIMIT` that has a rest state (`σ*_s < 1`) and every product `M_SD` of `stress_deaths` modifiers one species can hold at once (genes plus active timed drawbacks, including 1 for none), with `M_MIG_MAX` the largest product of `migration` modifiers. Cooperation and starvation or birth modifiers only lower the gain, so they are left at 1. Content warns when the worst case is ≥ 1 and aims for ≤ 0.6. (Phase 2 content at `K_MIG` 0.2: worst case 0.79, at stress 1 with Mobility 3, Trail Song and Tempered Hide.) With the spike's placeholders `MIG_GAIN` is 0.35 (0.88 at Mobility 3). A region held by another species is invaded exactly when a newcomer would grow there, i.e. when the newcomer is the better competitor. This is the plan's "toward neighbors with better fit and free food" (I-07), measured in growth so that a difference in reach or fit that the residents have already absorbed does not keep pulling migrants forever (spike F4, F10).

**MIG-4 Founding:** a flow toward a region where `x` has no population is cancelled if it is below `P_FOUND` **or if `rate_x(n) ≤ 0`**: migrants found a colony only where they would grow. A dying species therefore does not seed hopeless colonies just because they decline more slowly than its collapsing home.

**MIG-5 Transit:** `costEff = max(0, routeCost + H_eff(n) − L(mobility))`; arrivals `= flow / (1 + K_TRANSIT · costEff · M_transit_loss)`; the rest is lost (cause `transit`). For a two-route spore path, `routeCost` is the sum of the chosen path's two costs (MIG-3).

**MIG-6 Apply and clean up.** Subtract every flow from its source and add every arrival to its destination (creating the population if needed), then remove every population with `P < P_MIN` **that received no migrants this tick** (cause `dwindled`). The exemption lets a steady trickle found a colony.

**MIG-7 Settled and lost.** A population becomes `settled` the first time `P ≥ P_COLONY` (emits `RegionSettled`; for the player, the first time each region is settled in the run adds it to `regionsEverSettled` and places its new-region pickup, PICK-1). When a population is removed, `RegionLost` is emitted if it was settled. `settled` never resets while the population exists.

Edges: no open route and no spores → no migration. A destination where a migrant would not grow faster than at home by `MIG_MARGIN` receives nothing. A region where a predator keeps the resident prey declining has a negative `rate`, so the MIG-6 exemption cannot feed a predator with a perpetual trickle of prey: a flow into it needs a source that is declining even faster, which cannot last.

### 5.8 GENE — genes, trees and development

**GENE-1 Trait level:** `L(g) = clamp( baseLevels[g] + count of genes with effect trait_level(g) whose status is owned or dropping , 0, maxLevel[g] )`. A developing gene has no effect yet; a dropping gene keeps its effect until the drop completes (§8.3).

**GENE-2 Gene records** (`genes.json`): tree, tier 1..4, `requires` (0 or 1 parent; exactly 2 for combination genes), `stage` gate, `costFactor`, `devTicks`, `upkeep` (only on genes without a `trait_level` effect: a trait gene's upkeep is its trait's `upkeepPerLevel`, and the schema rejects the field there), effects (GENE-9), texts including **good when** and **bad when**.

**GENE-3 Reveal** (sticky, grows only): at run start every gene with no parents is revealed. When a gene becomes owned, every gene whose parents are **all** owned is revealed (`GeneRevealed`). So single-parent children appear when the parent is owned; combination genes appear when both parents are owned (C11). The UI shows "?" for a hidden gene that has at least one revealed parent (derived, never stored).

**GENE-4 Eligibility** (player buying), all must hold:

| # | Condition | Rejection reason |
|---|---|---|
| 1 | Revealed | `not_revealed` |
| 2 | Not owned, developing or dropping | `already_has` |
| 3 | Every parent owned and not dropping | `needs_parent` |
| 4 | `stage ≥ gene.stage` | `stage_locked` |
| 5 | For `trait_level(g)`: `L(g) +` genes of `g` developing `< maxLevel[g]` | `trait_maxed` |
| 6 | Bought genes developing `< DEV_SLOTS` | `no_free_slot` |
| 7 | `ep ≥ cost` | `not_enough_ep` |

"Affordable" in the UI = all seven hold. Eligibility is derived, never stored.

**GENE-5 Develop.** `BuyGene` deducts the cost, emits `GeneDevelopmentStarted` and starts a GeneProgress with `ticksLeft = max(1, ceilDiv(devTicks · speedPercent, 100))`, where `speedPercent` is the `percent` of a `dev_speed` ability covering the trait the gene raises (Water: thermal genes, e.g. 50), else 100, and `ceilDiv(a, b) = (a + b − 1) ÷ b` in integers (no floating point in durations). The ability applies to every development of a covered gene, bought or accepted from an offer, and to its drop.

Each tick, T1 decrements `ticksLeft`; at 0 the gene is owned (`GeneDeveloped`), then GENE-3 runs. A gene bought between ticks `t − 1` and `t` is first decremented in T1 of tick `t`, so with `ticksLeft = d` it is owned in T1 of tick `t + d − 1` and acts from T4 of that tick.

**GENE-6 Cost:** `cost = round(TIER_COST[tier] · costFactor · (1 + K_COMPLEX · committed))`, in whole EP, so the price shown is the one paid; `committed` = genes owned + developing (bought or accepted). Fixed when bought.

**GENE-7 Drop** (`DropGene(trait)`): the target is the most recently owned gene with `trait_level(trait)`.

| Check | Rejection reason |
|---|---|
| The species owns a gene raising `trait` (origin bias and rival base levels cannot be dropped) | `nothing_to_drop` |
| No owned or developing gene requires the target | `required_by` (with the gene id) |
| No drop of this trait already in progress | `already_dropping` |

The drop takes `max(1, ceilDiv(devTicks · DROP_PERCENT · speedPercent, 10000))` ticks (`GeneDropStarted`). **During the drop the gene keeps its effect and its upkeep;** when it completes, the gene returns to `revealed` (it can be bought again), its `surcharges` entry is cleared (the mutated copy is gone; buying it again gives a normal gene) and `GeneDropped` is emitted. No refund (§3.3). Drops do not use development slots. Only genes with a `trait_level` effect can be dropped (§3.3 drops "the top level of a trait"): combination genes and any other modifier-only gene are permanent once owned, which their `badWhen` text must say (content guideline). **A combination gene also pins its parents** (the `required_by` check: an owned gene's parents stay owned) **and, through them, the earlier levels of each parent's trait chain**, because a drop always targets the most recently owned gene of the trait and stops at the first one that is required. Example: with Trail Song owned, Mobility can never drop below the level Stride Frame gave it.

**GENE-8 Origin** (`origins.json`, RUN-1): `baseLevels[bias trait] = 1` for the player; one ability:

| Ability kind | Parameters | Rule |
|---|---|---|
| `spores` (Air) | `sporeRate` | MIG-3 |
| `private_food` (Fire, Earth) | `dial`, `min`, `shareOfNeed` | DER-7 |
| `dev_speed` (Water) | `traits`, `percent` (integer) | GENE-5, GENE-7 |

**GENE-9 Effects and modifiers.** A gene's effects are a closed list:

| Effect kind | Parameters | Meaning |
|---|---|---|
| `trait_level` | `trait` | +1 level of that trait (one per gene; never on a combination gene) |
| `modifier` | `key`, `factor` (0.5..1.5) | Multiplies one named term for this species while the gene is owned |

Modifier keys (closed): `upkeep` (DER-1), `births` (GROW-1), `starvation` (GROW-2), `stress_deaths` (GROW-2), `migration` (MIG-3), `transit_loss` (MIG-5), `predation_loss` (PRED-1), `knowledge` (SOC-3), `cohesion` (SOC-2 gain terms). `M_key` = product of the factors of every owned gene and every active timed modifier with that key (1 if none). Free-mutation drawbacks reuse the same keys (OFFER-3).

**PREVIEW-1 What a gene would do now** (CR-04, CR-09, CR-13, CR-30, CR-33; read-only, never saved, no balance effect). For every revealed gene the player doesn't own, and for the gene on offer:

1. **Fit:** each player population is *helped*, *unchanged* or *hurt* by comparing GROW-3's rate with and without the gene, with last tick's gathered and prey food held fixed (`PREVIEW_EPS`, `sim/limits.dart`). A population that hasn't lived a whole tick yet, just placed or founded, is taken as its first one will leave it: the food that tick's split will give it, and the size it will then have (CR-33).
2. **New lands** (CR-30): the lands the gene would open, in content order. A land where the species has no population is one of them if all of this holds, on the food split of the next tick (FOOD-3, PRED-2, COMP) with the rivals there as they are:
   - **Within reach:** it is a destination of MIG-3 (spores included) from a land the species lives in, over the routes open now.
   - **Closed today:** a newcomer would not grow there (MIG-2's rate ≤ 0: MIG-4 founds nothing).
   - **Open with the gene:** a newcomer would grow there (MIG-2's rate > 0). For the gene on offer, with its drawback too (OFFER-3): a land that the drawback keeps closed isn't listed. Points 1 and 4 leave the drawback out.

   `MIG_MARGIN` (MIG-3) isn't asked: it compares with home, and a full home falls under its rest (GROW-4) when the gene's upkeep arrives. How many would leave today (`P_FOUND`) and the genes still in development don't count either. It says what holds now, not what will happen: an empty list doesn't mean the gene will never open a land.
3. **Under what is coming** (CR-13): the same counts and lands, over the routes open now, with the dials ENV-1 will give, and the timed modifiers that will still be in force (GENE-9), when the nearest warned event that moves a dial starts: that event, what is active then, and what else is warned to have started by then. Given only if the gene, started now, would be ready before the event ends (a permanent change never ends), and the counts or the lands differ from today's. Once the event is under way, today's preview already is its preview.
4. **For the society** (from Complex life until Civilization; also for an owned gene that can be dropped, where «with the gene» means «without it»). It uses SOC-1..3 on today's populations. Hunger and spread are held as they are, because a gene's upkeep changes them only until the populations settle again:
   - **Requirement of the next stage** it brings nearer (dropped: takes away). A SOC-1 trait below its level comes first. In Society, then knowledge, if it grows faster or starts; then cohesion, if it rises while it is under `C_MIN` or heading there.
   - **Knowledge:** the change in SOC-3's rate, as a share of today's (the population cancels out). «Starts» if knowledge doesn't grow and isn't about to, and it would: SOC-1 holds and `C*` reaches `C_MIN`. If the gene brings the last trait of SOC-1 but `C*` stays under `C_MIN`, it says that cohesion is too low instead. −100% if the gene is what stops it.
   - **Cohesion:** whether `C*` goes up, down or stays. None before there is a society.

### 5.9 OFFER — free mutations

**OFFER-1 Offer** (epoch boundary `e ≥ 1`, run running, no offer pending), stream `offers`: with probability `K_FREE`, make an offer. The candidates are the genes that pass GENE-4 conditions 2–5 (ignoring revealed, slots and EP), without those the player declined less than `OFFER_REPEAT_EPOCHS` epochs ago; if none, no offer. With probability `OFFER_APT_CHANCE` (drawn whatever the candidates are), keep only the **apt** ones by PREVIEW-1: they help at least one population and hurt no more than they help, or bring the next stage nearer (CR-10); if none is apt, keep them all. Pick uniformly. Pick a drawback from `offerDrawbacks` by weight. Emit `OfferMade(gene, drawback, expiresAt = t + OFFER_TTL_TICKS)`. The gene is revealed if it was not.

**OFFER-2 Answer.** `AnswerOffer(accept: true)` before expiry first **re-checks GENE-4 conditions 2–5** for the offered gene: since the offer, the player may have dropped its parent or filled its trait. If one fails, the command is rejected with that condition's reason (`needs_parent`, `stage_locked`, `trait_maxed`) and the offer is withdrawn (`OfferResolved(withdrawn)`). Otherwise the gene starts developing (GENE-5 duration, no slot, no EP; it counts in `committed`) and the drawback applies. `accept: false` on an offer that fails those conditions only closes it: `rejected`, with no news of it, and it doesn't count as a «no» for OFFER-1. Otherwise, `accept: false`, or reaching `expiresAt`: nothing happens (`OfferResolved(rejected | expired)`). An offer never stands for a gene the species has or is developing: `BuyGene` of the offered gene ends the offer in the same command (`OfferResolved(bought)`, after `GeneDevelopmentStarted`), with no drawback. The snapshot says whether the pending offer can still be accepted, so the UI can disable the button.

**OFFER-3 Drawback kinds** (closed):

| Kind | Parameters | Effect |
|---|---|---|
| `upkeep_surcharge` | `factor` | `surcharges[gene] = factor` while that gene is owned (DER-1) |
| `timed_modifier` | `key`, `factor`, `epochs` | Species modifier for `epochs` epochs (GENE-9 keys) |
| `population_loss` | `fraction` | Every player population loses `fraction` at once (cause `mutation`) |

**OFFER-4 Rivals** (C10): at each epoch boundary `e ≥ 1`, each present rival, with probability `K_FREE` (that rival's own stream), starts developing +1 in a uniformly chosen trait from its `ai.traits` that stays below its max counting levels already developing, over `RIVAL_DEV_TICKS`. No drawback. On completion `RivalEvolved(cause: free_mutation)`.

### 5.10 EP — Evolution Points

**EP-1 Income** (every running tick):

```
P_total    = Σ player populations
harshShare = Σ_{p : 0 < h_p ≤ HARSH_MAX} P_p / P_total        (0 if P_total = 0)
ep        += K_EP · sqrt(P_total) + K_HARSH · harshShare
```

Populations and sizes are those frozen at T4 (start of the tick), with this tick's derived `h`; a population founded by migration in T8 counts from the next tick. If `P_total = 0` (a boundary event killed every population before T4), EP-1 adds nothing.

Natural selection pays for living in places that are hard but survivable (C31).

**EP-2 Bonuses:** `EP_STAGE[stage]` when a stage is reached, granted at once and emitted as `EpBonus(amount, stage)`. The bonus for the first settlement of a region is a pickup on that region (PICK-1, CR-07), no longer an automatic grant.

**EP-3 Spending:** only `BuyGene` spends EP. EP never goes negative.

### 5.11 EVT — events

**EVT-1 Definitions** (`events.json`): `source` (`deck` | `scheduled`), `warn`, `durationEpochs` (0 = instant), `target` (kind and filter), `effects`, and for deck events `weight` (base × per stage × per era band), `minEpoch`, `maxCount`, `cooldownEpochs`.

| Target kind | Chooses |
|---|---|
| `region` | One region passing the filter (stream `events`, uniform) |
| `all_regions` | Every region passing the filter |
| `route` | A named route (schedules) or one route passing the filter (`open` state) |
| `world` | Nothing (global climate) |

Region filter fields (closed): `temperature`, `terrain`, `food` (`min`/`max` on effective dials at that boundary, after B1–B2), `occupied` (at least one population of any species, of any size, is in the region), `occupiedByPlayer` (a player population is). A filter is read when the target is chosen; it is never re-checked while the event runs. **Origin start rules (RUN-2) and rival entry filters (RIV-2) are different:** they describe a region's nature, not its weather, so they are dial-only filters (`dialFilter`, no occupancy fields) read on the region's **normal dials** from `world.json`, which never change during a run (CR-02).

| Effect kind | Parameters | Applied |
|---|---|---|
| `dial_delta` | `dial`, `delta`, `permanent` | Temporary: overlay while active (ENV-1). Permanent: changes the base dial once at start |
| `global_climate` | `delta` | Overlay while active (ENV-1); target `world` only |
| `stock_fraction` | `fraction` 0..1 | Once at start (FOOD-4) |
| `population_loss` | `fraction`, `perTick`, `crowdingScaled` | Per tick while active (GROW-2) or once at start (cause `event`). `crowdingScaled` only with `perTick` (crowding exists only inside a tick, COMP-5) |
| `route` | `open`, `permanent` | Temporary overlay while active, or a permanent change at start; target `route` only |

Effects must fit the target: `global_climate` only on `world`; `route` only on `route`; `dial_delta`, `stock_fraction` and `population_loss` only on `region` or `all_regions`. An instant event (`durationEpochs: 0`) carries only one-shot effects: `stock_fraction`, a one-time `population_loss`, a permanent `dial_delta`, a permanent `route` change (V-13).

**EVT-2 Deck draw** (epoch boundary `e ≥ DECK_START_EPOCH`), stream `events`: with probability `DECK_CHANCE`, draw one deck event among the eligible ones:

| # | A deck event is eligible when |
|---|---|
| 1 | `minEpoch ≤ e` |
| 2 | `deck[event].drawn < maxCount` |
| 3 | `e ≥ deck[event].availableFrom` (cooldown) |
| 4 | no instance of it is scheduled, warned or active |
| 5 | it has at least one valid target |
| 6 | if `warn`: `e + 1 ≤ EPOCHS_PER_ERA − 1`, so it can still start before the era ends (an unwarned draw starts now and is always in time) |

Weight `= base · byStage[stage] · byBand[band(e)]`, with `band(e)` early / mid / late by `e / EPOCHS_PER_ERA` against `BAND_EDGES` (later events are harsher, §3.4). Then pick the target. On a draw: `deck[event].drawn += 1` and `deck[event].availableFrom = start + durationEpochs + cooldownEpochs` (**the cooldown counts from the end of the instance**). If `warn`: the instance starts at `e + 1` and is warned now; otherwise it starts now. `deck` starts as `{drawn: 0, availableFrom: 0}` for every deck event and is run state, saved (architecture §11), so a resumed run draws exactly as an uninterrupted one.

**EVT-3 Warning:** a warned event (deck or scheduled) emits `EventWarned` at the boundary one epoch before its start (big events are warned one epoch ahead: §2.1). Content rule V-13 forces `warn: true` on every event with a `global_climate`, `route`, permanent `dial_delta`, or `population_loss` effect. Nothing is ever warned for an epoch the era will not reach: scheduled starts are clamped to `EPOCHS_PER_ERA − 1` (ENV-3), deck draws obey EVT-2 #6, rival arrivals obey V-14.

**EVT-4 Start** (boundary `e = start`): apply one-shot effects; overlays begin; emit `EventStarted` and, for each visible change, `ConditionsChanged` / `RouteChanged` with `cause: event(ref)`.

**EVT-5 End** (boundary `e = start + durationEpochs`): overlays end (emit the reverse `ConditionsChanged` / `RouteChanged`), emit `EventEnded`, drop the instance. An instant event starts and ends at the same boundary.

**EVT-6 Conflicts:** at most one active instance per event and target; route events never overlap on one route (V-13, and the deck's target filter skips routes with a pending or active route event). Overlapping dial deltas add, then ENV-1 clamps.

### 5.12 RIV — rivals

**RIV-1 Warning:** at boundary `e`, a rival not yet scheduled is scheduled for `e + 1` (emit `RivalWarned`) when `(e + 1 ≥ arrival.minEpoch and stage ≥ arrival.minStage) or e + 1 ≥ arrival.maxEpoch`. Rival arrivals are announced like events (§3.4).

**RIV-2 Arrival** (its boundary): among regions whose **normal dials** (`world.json`) pass the rival's `entry` filter, choose the one with the highest per-unit `φ · α` for the rival under the current effective dials and the state before any rival arrives at this boundary (two rivals arriving together do not see each other; ties: that rival's own stream, uniform); place `startPopulation`; emit `RivalArrived`. V-14 checks the same normal dials, so a match always exists; there is no fallback (CR-02).

**RIV-3 Rival AI** (every `ai.thinkEveryEpochs` epochs after arrival, if the rival has nothing developing), that rival's own stream:

```
V(levels) = Σ_r  P_r · φ_r · α_r · (1 + K_STR · L(strength)) / u_r          (competitive strength per need)
score(g)  = ( V(levels with g + 1) − V(levels) ) / V(levels)  +  ai.noise · uniform(0, 1)
```

over traits `g` in `ai.traits` below max. Pick the highest score (ties: trait order); skip if it is ≤ 0. Develop over `RIVAL_DEV_TICKS`, then `baseLevels[g] += 1` and `RivalEvolved(cause: adaptation)`. "Greedy pick that raises its fit most, with some randomness" (I-17), with upkeep counted through `u`.

**RIV-4** Rivals have no EP, trees, stages, offers or society. They use every ecological rule (DER–MIG) exactly like the player.

**RIV-5** When a rival's last population is removed: `SpeciesExtinct(rival)`; it never returns.

### 5.13 SOC — society

**SOC-0 Formation:** the society exists from the tick the stage `society` is reached, with `C = C_START`, `K = 0`.

**SOC-1 Prerequisites:** `L(intelligence) ≥ SOC_INT`, `L(cooperation) ≥ SOC_COOP`, `L(communication) ≥ SOC_COMM` (owned levels only).

**SOC-2 Cohesion** (every tick while the society exists):

```
hunger   = Σ_p P_p · max(0, σref_p − σ_p) / σref_p / P_total      (CR-01)
spread   = max(0, settled player regions − SPREAD_FREE)
gain     = (K_COH_COOP · L(cooperation) + K_COH_COMM · L(communication)) · M_cohesion
C*       = clamp( C_BASE + gain − K_COH_HUNGER · hunger − K_COH_SPREAD · spread , 0, 1 )
C       ← C + K_COH_RATE · (C* − C)
```

`hunger` is how far populations fall short of their normal fed level (GROW-4), weighted by size: 0 for every population at capacity or growing. So a thriving society shows no hunger, and genes that lower `σ*` (Cooperation, Common Larder) no longer raise it. Like EP-1, SOC-2 and SOC-3 use the populations and start-of-tick sizes frozen at T4 with this tick's `σ` (populations founded in T8 count from the next tick). If `P_total = 0`, the society changes nothing this tick (no division by zero; the run ends at T13).

Each term is in the snapshot ("Cohesion heading to 62%: +cooperation, +communication, −hunger below normal, −spread"). Mobility spreads the species thin through `spread` (§3.3 "bad when").

**SOC-3 Knowledge:** if SOC-1 holds and `C ≥ C_MIN`:
`K ← min(K_CIV, K + K_KNOW · sqrt(P_total) · L(intelligence) · (1 + L(communication)) · M_knowledge)`; else `K ← K · (1 − K_DECAY)`.

**SOC-4 Civilization condition:** `K ≥ K_CIV` and `C ≥ C_MIN`. The stage step (T11, STAGE-3) applies it: stage `civilization`, `civilizationReached = true` (recorded even if the species later dies out), society state `civilized`, `StageReached(civilization)` and `CivilizationReached`. From then `K` stays at `K_CIV`.

**SOC-5 State** (§8.5): `active` (SOC-1 and `C ≥ C_MIN`), `unstable` (SOC-1 and `C < C_MIN`), `dormant` (SOC-1 fails), `civilized` (terminal). `SocietyStateChanged` on each change.

### 5.14 STAGE — stages

| Rule | From → to | Guard (checked every tick after SOC; at most one stage per tick; never goes back) |
|---|---|---|
| STAGE-1 | `cells` → `complex_life` | `P_total ≥ P_COMPLEX` and settled player populations ≥ `COMPLEX_REGIONS` (C25) |
| STAGE-2 | `complex_life` → `society` | SOC-1 holds |
| STAGE-3 | `society` → `civilization` | SOC-4 condition; T11 also sets `civilizationReached` and society state `civilized` |

On entry: `StageReached(stage)`, `EP_STAGE` bonus (EP-2), genes with that stage gate become eligible (GENE-4), rival arrival guards (RIV-1) and deck weights (EVT-2) see the new stage.

### 5.15 END — score and the end of a run

**END-1 Records:** `peakPopulation = max(peakPopulation, P_total)` at the end of every tick. `epochsSurvived` counts whole epochs lived through: `+1` at each boundary `e ≥ 1` reached with the player alive, and `+1` when the run ends at era end (the last epoch completed). A full era scores `EPOCHS_PER_ERA`; an extinction or `EndRun` mid-epoch does not count that epoch.

**END-2 Score:** `score = floor( W_EPOCH · epochsSurvived + W_STAGE[maxStage] + W_PEAK · sqrt(peakPopulation) )`. **Stage first** (OI-02, decided by Julia at G1): the weights must make a higher stage always outrank a lower one, so each `W_STAGE` step exceeds the most `W_EPOCH · epochsSurvived + W_PEAK · sqrt(peakPopulation)` can add (V-15); epochs and peak population rank runs within a stage.

**END-3 End conditions** (checked at the end of each tick, in this order):

| # | Condition | Outcome |
|---|---|---|
| 1 | Player `P_total = 0` (after placement) | `extinct`; `SpeciesExtinct(player)` |
| 2 | `t + 1 ≥ ERA_TICKS` | `era_end` |

`≥`, not `=`: a run resumed under content with a shorter era still ends (changing `TICKS_PER_EPOCH` or `EPOCHS_PER_ERA` is a major content change anyway, so saves do not normally cross it; architecture §11.3). `EndRun` is applied between ticks (CMD) and ends the run as `ended_by_player` at once. Every ending emits `RunEnded(outcome, tier, score)`.

**END-4 Outcome tier:**

| Civilization reached | Alive at the end | Society reached | Tier |
|---|---|---|---|
| yes | any | yes | Civilization |
| no | no | any | Extinct |
| no | yes | yes | Society |
| no | yes | no | Survivor |

A species that reached Society and then died out is **Extinct** (its stage still scores). Confirmed by Julia at G1 (OI-02). Reaching Civilization does **not** end the run (OI-01, Julia at G1): the app celebrates and offers "End the era now" (an `EndRun` command) or "Keep going"; continuing adds epochs survived.

### 5.16 RUN — starting a run

**RUN-1 New run** from `(content, origin, seed, difficulty)`: take the level's effective content (DIFF-1) and use it for everything that follows; build regions (dials from content, stock full) and routes; seed the RNG streams (`climate`, `events`, `offers`, `pickups`, one per rival; architecture §10); resolve schedules (ENV-3); create the player species (`baseLevels` = origin bias, nothing owned); reveal root genes; `ep = EP_START`; `stage = cells`; `status = awaiting_placement`; `tick = 0`.

**RUN-2 Placement:** `PlaceLife(region)` is valid only while `awaiting_placement` and when the region passes the origin's `startRule` (a dial filter on the region's normal dials, CR-02). It creates the player population with `P_START` (`LifePlaced`, cause `placement`) and sets `status = running`; the next `step()` runs tick 0. The origin "gives a start region" (§2.2) by restricting the choice; the player picks among the matching regions (P3). Content rule V-05 guarantees at least one.

### 5.17 CMD — commands

Commands are applied **between ticks, as soon as they are submitted**, in every run status and whether or not the clock is paused, in submission order, each validated against the state at that moment. So a gene bought while paused shows as developing at once (team-lead decision, OI-26). The command log records each command with the tick about to run, and replay applies it at the same point, before that tick. Nothing waits in a queue, so there is no queue to save. A rejected command changes nothing, except that a rejected acceptance withdraws the offer (OFFER-2), and emits `CommandRejected(command, reason)`. **No command can change a dial, a stock, a route or an event** (C09): command handlers get no access to world state (`02-architecture.md` §6.2); the test compares world state right before and right after each command.

| Command | Valid when | Effect | Reasons |
|---|---|---|---|
| `PlaceLife(region)` | RUN-2 | RUN-2 | `not_awaiting_placement`, `invalid_start_region` |
| `BuyGene(gene)` | running, GENE-4 | GENE-5; ends an offer of the same gene (OFFER-2) | GENE-4 reasons, `not_running` |
| `DropGene(trait)` | running, GENE-7 | GENE-7 | GENE-7 reasons, `not_running` |
| `AnswerOffer(accept)` | running, offer pending | OFFER-2 | `no_offer`, `not_running`; on accept, GENE-4 reasons 2–5 |
| `CollectPickup(id)` | running, that pickup on the map | PICK-3 | `no_pickup`, `not_running` |
| `EndRun` | running or awaiting placement | ends the run at once (END-3) | `already_ended` |

Pause, resume and speed are **not** simulation commands: they belong to the app's tick scheduler and never enter the command log (OI-07).

### 5.18 CAUSE — explanations

**CAUSE-1 Cause tags** (closed list): `births`, `natural`, `heat`, `cold`, `hunger`, `predation(ref species)`, `event(ref event)`, `migration_in(ref region)`, `migration_out(ref region)`, `transit`, `dwindled`, `mutation`, `placement`; for conditions: `climate_shift`, `event(ref)`, `global_climate(ref)`; for genes: `bought`, `offer`, `adaptation`, `free_mutation`. Every population change in the snapshot is a sum of tagged amounts; the tags always add up to the change.

**CAUSE-2 Population reports:** each population keeps `reportedSize` and the tagged amounts accumulated since. When `|P − reportedSize| ≥ REPORT_THRESHOLD · max(reportedSize, P_COLONY)`, emit `PopulationChanged(region, species, from, to, causes)` and reset. With `REPORT_THRESHOLD ≤ 0.1`, every regional change above 10% is logged with its causes (E8). Creation and removal are reported by `RegionSettled` / `RegionLost` with their causes.

### 5.19 PICK — map pickups (CR-07)

Small EP bonuses that appear on regions; the player taps one to collect it. **A pickup changes only the player's EP** (Julia, 2026-12-22; pillar P3): it reads the ecology and nothing in the ecology reads it.

| Kind | Where | Value | If ignored |
|---|---|---|---|
| `new_region` | A region the player settles for the first time in the run (start region included) | `EP_COLONY` | **Never lost** (design LX-09): collects itself when its time is up |
| `natural_selection` | A region where the player has a settled population, likelier where life is under moderate stress (I-11) | a few ticks of current income | Fades: the EP is lost |

**PICK-1 New region.** When MIG-7 adds a region to `regionsEverSettled` in tick `t` and `EP_COLONY > 0`, a pickup of kind `new_region` appears there with `value = EP_COLONY` and `expiresAt = t + 1 + PICKUP_TTL_TICKS`. It ignores `PICKUP_MAX_ALIVE`. The region is always free: natural-selection pickups need a region already settled.

**PICK-2 Natural selection** (step T12b), stream `pickups`, at every tick `t > 0` with `t mod PICKUP_EVERY_TICKS = 0`:

1. Draw `chance(PICKUP_CHANCE)`; stop if it fails.
2. Stop if `PICKUP_MAX_ALIVE` pickups or more are on the map.
3. Candidates, in region order: regions with a **settled** player population and no pickup. Stop if there is none.
4. Pick one by weight: `PICKUP_HARSH_WEIGHT` if the population's harshness this tick is moderate (`0 < h ≤ HARSH_MAX`, exactly EP-1's condition, `h` from T4), else 1. A population founded this tick has no `h` yet and weighs 1.
5. It appears with `expiresAt = t + 1 + PICKUP_TTL_TICKS` and

```
value = max( PICKUP_MIN_EP , floor( PICKUP_INCOME_TICKS · EP-1 income of this tick ) )
```

The value is a whole number, fixed when the pickup appears, so the map can print it. Being a share of income, it stays small against gene costs all era long and gives pickups a constant weight in the economy: about `PICKUP_CHANCE · PICKUP_INCOME_TICKS / PICKUP_EVERY_TICKS` of passive income.

**PICK-3 Collect.** `CollectPickup(id)`: `ep += value`, the pickup is removed, `PickupCollected(auto: false)`. Works while paused like every command (OI-26). A second tap on the same pickup is rejected with `no_pickup` and changes nothing.

**PICK-4 Time up** (T12, before PICK-2). A pickup can be collected before every tick up to and including `expiresAt − 1`; T12 of that tick (`t + 1 ≥ expiresAt`) resolves it: `new_region` gives its EP (`PickupCollected(auto: true)`), `natural_selection` is removed (`PickupExpired`). `ticksLeft = expiresAt − tick` is `PICKUP_TTL_TICKS` in the first snapshot that shows it and 1 at the last chance.

**Edges.** A pickup stays when the population under it dies or leaves: it belongs to the player, not to the population. Pickups left when the run ends vanish without EP or events; an ended snapshot lists none. No player population: no candidate, so none appears.

**Collecting late costs nothing but time** (the measurements below agree)**.** V-20 keeps `PICKUP_TTL_TICKS ≤ PICKUP_EVERY_TICKS`, so the previous natural-selection pickup is always gone before the next beat: at most one is on the map, and leaving it to the last moment never blocks another. The accessibility setting «collect pickups automatically» relies on this: before each step, the app's controller submits `CollectPickup` for every natural-selection pickup with `ticksLeft = 1`, for its full value. It is the ordinary command, logged and replayed like a tap; the engine doesn't know the setting. One rare exception: a new-region pickup left on the only settled region (or `PICKUP_MAX_ALIVE` of them) can cancel a beat; the start region's is always gone by the first beat. And a pickup still on the map when the era ends is lost, when EP have no use left.

**Randomness.** This is the one system that draws inside an epoch (§7.2 #4). The stream is its own and only EP depends on it, so it never shifts the ecology's, the events' or the rivals' randomness. Collecting does change EP, so through genes it changes the run, like any decision; same seed and same commands still give the same run.

**Log.** Pickup events are never significant: nothing goes to the event log. The log and banner already say that a region was settled; the map shows the rest.

**The stage bonus stays automatic** (OI-42): it belongs to the species, not to a region; it is large (40–60 EP) and missing it would hurt; and it has its own full-screen moment.

**The game pauses while the Genes screen is open** (design LX-01): an app matter, but it means no pickup fades while the player reads genes.

**First values** (placeholders for the batch) and what makes room:

| Constant | Value | Was | Why |
|---|---|---|---|
| `PICKUP_EVERY_TICKS` | 40 | — | With the chance, one every 50 s at 1×: about one tap between two gene decisions; 28 per era |
| `PICKUP_CHANCE` | 0.8 | — | A gap now and then, so it isn't a metronome |
| `PICKUP_TTL_TICKS` | 40 | — | 40 s at 1×, 10 s at 4× |
| `PICKUP_MAX_ALIVE` | 4 | — | Guard for bursts of new regions |
| `PICKUP_HARSH_WEIGHT` | 3 | — | Hard places visibly pay |
| `PICKUP_INCOME_TICKS` | 6 | — | Typically 5–9 EP mid-era against gene costs of 40–250 |
| `PICKUP_MIN_EP` | 3 | — | Worth a tap in the first minutes |
| `K_EP` | **0.06** | 0.065 | −8%: makes room |
| `K_HARSH` | **0.275** | 0.3 | −8%: the same cut, so no origin gains from its share of harsh places |
| `EP_COLONY`, `EP_STAGE` | 10; 40/60/40 | same | — |

A throwaway copy of the engine (deleted; seeds × 4 origins) gave, for the competent policy:

| | Civilization | EP per run: passive + pickups (new regions + natural selection) | E3 medians early / mid / late |
|---|---|---|---|
| Before (content 0.2.0, 100 seeds) | 94% | 1,655 + about 64 granted | 32 / 42 / 47 s |
| Collects 90% (200 seeds) | 94%; origins 87–100% | 1,524 + about 64 + 150 | 31 / 42 / 46 s |
| Collects all at once (100 seeds) | 93% | 1,523 + 63 + 167 | 31 / 41 / 46 s |
| Collects all at the last moment (100 seeds) | 94% | 1,523 + 64 + 163 | 30 / 40 / 45 s |
| Ignores every pickup (60 seeds) | 86% | 1,528 + about 64 + 0 | 33 / 45 / 52 s |

Greedy went from 64% to 62%, within noise; random stayed at 0%.

So the economy stays where phase 7 left it for a player who collects most pickups, and ignoring all of them is slower but playable.

**Batch policies** (`tool/batch/`): each pickup is decided once, when first seen, with probability **random 0.5, greedy 0.8, competent 0.9, idle 0**, from a stream of its own (so purchase decisions keep their draws), and collected 5 ticks later. `--collect <0..1>` overrides the probability; `--collect-late` collects at `ticksLeft = 1`, as the accessibility setting does.

**Implementation checklist (CR-07)** — engine 1.1.0, save schema 2, content 0.3.0

| Area | Do |
|---|---|
| `assets/data/balance.json` | The seven `pickup*` keys, `kEp`, `kHarsh`, `contentVersion` 0.3.0 |
| `lib/sim/content/defs.dart`, `content_validator.dart` | Balance fields with the schema's ranges; V-20 |
| `lib/sim/commands.dart`, `command_system.dart` | `CollectPickup`, `RejectionReason.noPickup`; `PlayerSide.collectPickup` |
| `lib/sim/rng.dart` | Stream `pickups`; when a save has none, seeded from `(seed, "pickups")` as at run start |
| `lib/sim/state/run_state.dart`, `state_codec.dart` | `Pickup`, `PlayerState.pickups` and `nextPickup`; `saveSchemaVersion` 2 |
| `lib/sim/systems/` | MIG-7 places the pickup instead of the `EpBonus`; `OfferExpirySystem` stays T12, followed by `PickupExpirySystem` (T12) and `PickupSystem` (T12b); the pipeline's order check must accept two systems in one step |
| `lib/sim/sim_events.dart`, `run_types.dart` | `PickupKind`, three events, `significant: false`; **keep `EpBonusReason.colony`** so old saved logs still decode |
| `lib/sim/snapshot.dart`, `snapshot_builder.dart` | `PickupView` |
| `lib/app/persistence/save_migrator.dart` | Step 1 → 2 (architecture §11.2) |
| `lib/app/game_controller.dart`, `settings.dart` | The setting, off by default; submits between single steps, in both step loops, because one frame can run several ticks |
| `lib/ui/` | `bannerSettled` and the log's settled line say «+{ep} EP» at settlement, which is no longer true: new copy (writer) |
| `tool/batch/` | Policies as above; pickup EP in the report |

Tests to add or change:

- Determinism: two runs with the same seed and a command log with collections are identical, event for event; replay equals the save.
- Save round trip with both kinds on the map, then the same future as an uninterrupted run; the 1 → 2 migration of a real schema 1 save (no pickups, stream seeded, regions already settled give no pickup, the run plays to its end).
- «No command edits the world»: `CollectPickup` (valid, unknown id, twice, paused, every run status) leaves `worldJson()` identical.
- PICK-4: collectable exactly `PICKUP_TTL_TICKS` times; `new_region` pays itself once, never twice; `natural_selection` fades.
- PICK-2: one per region; at most one natural-selection pickup alive; the cap; stressed regions weigh 3 : 1; value from that tick's income and at least the minimum.
- Collecting late: a passive run collecting every natural-selection pickup at `ticksLeft = 1` collects the same number and total as one collecting at once, but for a pickup still on the map at era end.
- Streams: with a player who buys nothing, collecting or not gives the same world and populations at every tick.
- `genes_and_trees_test.dart` «each region gives its colony bonus once» now reads pickups.
- V-20 negative fixtures.
- Batch, 200 seeds, against 04c: competent Civilization within ±3 points overall and ±6 per origin; E3 medians within ±5 s in each band; the same with `--collect-late --collect 1`; `--collect 0` at least 75%.

### 5.20 DIFF — difficulty levels (CR-08)

Three levels chosen at new-era setup and fixed for the run: **Gentle**, **Normal**, **Harsh**. **Gentle is the neutral level: the constants as written in the content, which are today's balance.** Normal is where the game has real stakes; Harsh goes beyond (team lead, 2026-12-22, after QA found today's balance without danger).

**DIFF-1 Effective content.** The level is resolved **once**, at run start and on load, into an effective copy of the content: `effective(content, level)` applies DIFF-2's levers and returns the same kind of catalog. Every rule reads its constants from it; **no rule, system or widget ever asks which level it is.** For the neutral level the function returns the content itself, untouched, so Gentle is bit-identical to a game without levels. `contentVersion` and `contentHash` stay those of the files.

**DIFF-2 Levers** (`balance.json`, `difficulty.<level>`; every level states every lever):

| Lever | Kind, neutral | Range | Effective value | What the player feels |
|---|---|---|---|---|
| `epIncome` | factor, 1 | 0.5..2 | `K_EP`, `K_HARSH` × it (pickups follow, PICK-2) | Fewer or more gene choices |
| `knowledgeNeeded` | factor, 1 | 0.5..2 | `K_CIV` × it | A longer or shorter knowledge bar |
| `eventChance` | factor, 1 | 0..2 | `DECK_CHANCE` × it | Events come more or less often |
| `rivalArrivalShift` | epochs, 0 | −6..+6 | every rival's `arrival.minEpoch` and `maxEpoch` + it | Rivals sooner or later |
| `rivalPopulation` | factor, 1 | 0.5..3 | every rival's `startPopulation` × it | Rivals land in greater numbers |
| `rivalStrength` | levels, 0 | 0..3 | every rival's base Strength + it, capped at the trait's maximum | Rivals win more of the shared food; the answer is the player's own Strength |
| `playerModifiers` | map of GENE-9 keys to factors, empty | 0.5..2 each | multiplied into the player species' `M_key`, always on; rivals are untouched | e.g. `starvation`: hunger kills faster; `stress_deaths`: heat and cold kill faster |

`playerModifiers` reuses the closed keys of GENE-9, so births, upkeep, predation losses, cohesion and knowledge can also be levered from data without code. It enters every formula that reads `M_key`, including `σ*` (GROW-4), migration (MIG-2) and gene previews, so previews and fed bands stay truthful at every level.

**Not levers, on purpose:**

- **Event magnitudes and durations:** the warnings state them in words («a quarter of each population»), and a lever would make them lie (OI-46). Frequency carries the danger instead.
- **Time constants, stage conditions, score weights:** an era, a stage and a score mean the same at every level.
- **Global values.** If tuning changes a base constant instead of a lever, that is a new content version and it moves Gentle too: Gentle's batch is then re-baselined. Levers are the way to change Normal and Harsh alone.

**DIFF-3 Where the level lives.** A run parameter next to origin and seed (`NewRunParams.difficulty`; starting a run is not a logged command, OI-07), saved with the run, in the snapshot, in the outcome and in the leaderboard record. No command changes it.

**DIFF-4 Score and Best eras.** The score formula is the same at every level (END-2), with no multiplier: one large enough to matter would break «stage first» (OI-02, V-15). Eras are **labeled, not converted**: Best eras keeps one list per level, `LEADERBOARD_SIZE` entries each, and an era ranks only among eras of its level (OI-45).

**DIFF-5 Older saves and records.** Runs saved and eras recorded before levels existed were played at today's values: they become **Gentle** (OI-48).

**Values** (content 0.7.0, tuned by the Game Content Designer, `04d-pacing-audit.md` §10; content 0.5.0's value in brackets where it changed):

| Lever | Gentle (neutral) | Normal | Harsh |
|---|---|---|---|
| `epIncome` | 1 | 0.87 | 0.86 (0.85) |
| `knowledgeNeeded` | 1 | 1.35 (1.3) | 1.7 (1.4) |
| `eventChance` | 1 | 1.6 (1.2) | 1.9 (1.4) |
| `rivalArrivalShift` | 0 | 0 | −2 (−3) |
| `rivalPopulation` | 1 | 2 (1.25) | 2.5 (2) |
| `rivalStrength` | 0 | 0 | 0 |
| `playerModifiers` | none | `stress_deaths` 1.05 (1.35), `predation_loss` 1.5 (1.25) | `stress_deaths` 1.1 (1.35), `predation_loss` 2 |

Content 0.5.0 also changed base constants, so Gentle is no longer content 0.2.0's balance: `04d` §4 lists them.

**Targets** (batch, 200 seeds × 4 origins) and what the first values gave in the throwaway copy (40 seeds × 4 origins for Normal and Harsh):

| | Gentle | Normal | Harsh |
|---|---|---|---|
| Competent reaches Civilization: target | ≥ 90% | 60–80% | 30–50% |
| … first values | 94% | 61% | 35% |
| … **content 0.5.0** (200 seeds) | 99% | 77% | 46% |
| … **content 0.7.0** (200 seeds; Gentle 60) | 100% | 80% | 50% |
| Told what genes do for the society (`guided`), content 0.7.0; target | 88% | 38% (≥ 35%) | 17% (≥ 18%) |
| Idle play dies out: target | about 5%, as today | ≥ 50%, never before epoch 6 | at least Normal's, never before epoch 6 |
| … first values (earliest epoch) | 5% | 60% (12) | 63% (11) |
| … **content 0.5.0** (earliest epoch) | 22% (14) | 52% (14) | 75% (12) |
| … **content 0.7.0** (earliest epoch) | 21% (14) | 52% (13) | 66% (12) |
| Random play dies out: target, proposed to drop (OI-49) | about 0%, as today | 20–40% | at least Normal's |
| … first values | 0% | about 6% (measured with `knowledgeNeeded` 1, `eventChance` 1) | 13% |
| … **content 0.5.0** | 0% | 0% | 0% (60 seeds) |
| Every policy reaches Complex life (a first-time player) | ≥ 99% | ≥ 95% | — |
| Origins within ±10 of the mean (E6) | yes | target yes; first values no; content 0.5.0 yes (67–85%); **content 0.7.0 no: Air 61%** against a mean of 80%, the rest 82–92% | reported, not a gate (content 0.7.0: 27–67%) |

The Gentle, Normal and random targets are the team lead's of 2026-12-22; the rest are proposals.

**What each lever does alone** (same copy, 60 seeds × 4 origins, pickups included; Gentle is 94% competent Civilization, 5% idle extinct):

| Lever alone | Competent Civilization | Idle extinct |
|---|---|---|
| `knowledgeNeeded` 1.3 | 76% | — |
| `epIncome` 0.85 | 78% | — |
| `starvation` 1.4 | 80% (Air 43%) | 9% |
| `stress_deaths` 1.5 | 94% | 13% |
| `rivalStrength` 1 | 76% (Air 27%) | 21% |
| `rivalArrivalShift` −2 | 94% | 10% |
| `rivalPopulation` 2 | 95% | 7% |
| `eventChance` 1.5 | 92% | 5% |
| `starvation` 0.8 and `stress_deaths` 0.7 | 96% | 1% |

Knowledge and EP levers set how hard Civilization is; Strength, arrival and the player modifiers set how dangerous survival is; event frequency does little alone.

**Three things the tuning must watch:**

1. **Air's wide build collapses against stronger rivals** (0% Civilization for the scripted Air at both first guesses), so E6 fails on Normal and Harsh as they stand (OI-47).
2. **Random play survives better than careful play dies** (6–13% extinct against the 20–40% wanted): it buys many genes of every kind and is well armored by accident. No combination tried got random above 13%, whatever it did to the others (OI-49).
3. **Keep one level of stress livable** (V-21 warning): if `stress_deaths` and `births` leave a fully fed population shrinking at stress 1, «hard but survivable» places stop existing and natural selection (I-11, PICK-2) has nothing to pay for. With `births` at 1, `stress_deaths` must stay below 1.375.

**Implementation checklist (CR-08)** — engine 1.2.0, save schema 3, new content version

| Area | Do |
|---|---|
| `assets/data/balance.json` | The `difficulty` block, with the content designer's values if ready |
| `lib/sim/run_types.dart` | `enum Difficulty { gentle, normal, harsh }` with ids |
| `lib/sim/content/` | `DifficultyDef`; `ContentCatalog.effective(Difficulty)` (DIFF-1), returning `this` when every lever is neutral; `Balance.playerModifiers`, empty in the files' own catalog; V-21, which validates the effective catalog of each level |
| `lib/sim/rules/derive.dart` | `Genome.of` multiplies `playerModifiers` for the player only |
| `lib/sim/simulation.dart` | `NewRunParams.difficulty` (default `gentle`, so existing engine tests keep their meaning); `newRun`, `load`, `replay` build the effective catalog; `SavedRunScore.difficulty` |
| `lib/sim/state/`, `snapshot*.dart` | `RunState.difficulty`, saved; `Snapshot.difficulty`, `OutcomeView.difficulty`; `saveSchemaVersion` 3 |
| `lib/app/` | `newRun(origin, difficulty, seed?)` with no default; migration 2 → 3; `EraRecord.difficulty` (missing reads as `gentle`); `BestEras` keeps and ranks per level |
| `lib/ui/` | Level choice at setup (the last one chosen; until then Gentle for a first era, Normal once an era has ended: design LX-06, OI-63); the label on the summary and Best eras, which shows one level at a time (OI-45). `services.content` is the neutral catalog: a widget that shows a levered value must take it from the snapshot (none reads one today) |
| `tool/simulate.dart` | `--difficulty gentle\|normal\|harsh`, default `gentle`; the level in the report's header, the CSV and the job key **only when it isn't Gentle**, so Gentle's policy streams don't change |

Tests to add:

- Gentle is untouched: `effective(gentle)` is the same object; a full scripted run gives the same save JSON as before CR-08 apart from the new field and versions; the Gentle batch's CSV is identical to CR-07's.
- Each lever: one test that its effective value is the one in DIFF-2 and nothing else changed; rivals never get `playerModifiers`; previews and `σref` include them.
- Determinism, replay and save → load → continue on Harsh; the level survives the round trip; a run saved on Harsh keeps its levers after loading.
- Migration 2 → 3 (and 1 → 3) gives `gentle`; old leaderboard entries read as Gentle; ranks and trimming are per level.
- «No command edits the world» still passes at every level.
- V-21 negative fixtures.
- Batch: the targets above, once the content designer's values are in.

---

## 6. Interaction matrix

### 6.1 Interactions and their rules

Plan §3.6 (I-01..I-18) completed with the rules that implement each, plus the interactions the rules above add (I-19..I-32).

| ID | From → To | Rule | Key parameters | Player sees |
|---|---|---|---|---|
| I-01 | Temperature → Population | DER-2, DER-3, GROW-1, GROW-2 | `T_eff`, heat and cold resistance, `K_T`, `K_STRESS` | "Cold −2" chip; cold deaths |
| I-02 | Terrain → Population | DER-4, DER-8, MIG-2, MIG-5 | `H_eff`, Mobility, `K_H`, `K_TRANSIT` | "Reach 60%"; transit losses |
| I-03 | Food dial → Stock | FOOD-1, FOOD-2, FOOD-3 | `F_eff`, `K_CAP`, `K_REGROW` | Food bar |
| I-04 | Stock ↔ Populations (competition) | COMP-1..3 | `w`, `c`, `GATHER_SHARE` | Food share per species |
| I-05 | Populations → Stock | COMP-4 | — | Food trend arrow |
| I-06 | Food share → Growth | GROW-1..3 | `σ`, `φ`, `s` | Growth breakdown |
| I-07 | Hunger (and stress, OI-06) → Migration toward faster growth | MIG-1..6 | `push`, `rate`, Mobility, `cost`, `open_eff` | Migration arrows |
| I-08 | Predator → Prey | PRED-1..4 | `K_PRED`, Strength, `K_DEF` | "Hunted by X" |
| I-09 | Origin ability → Food, migration, development | DER-7, MIG-3, GENE-5/7 | ability parameters | Ability icon |
| I-10 | Events → Dials, stock, populations, routes | EVT-4/5, ENV-1, FOOD-4, GROW-2 | event effects | Event card and log |
| I-11 | Harsh places → EP | DER-9, EP-1 | `K_HARSH`, `HARSH_MAX` | EP breakdown |
| I-12 | Player → Genes | CMD, GENE-4..7, OFFER-2 | EP, cost, `devTicks` | Trees, progress rings |
| I-13 | Genes → Need | DER-1, DER-6 | `upkeepPerLevel`, `K_EFF` | Upkeep breakdown |
| I-14 | Intelligence, Cooperation, Communication → Society | SOC-1..4, STAGE-2 | §2.6, `K_KNOW` | Stage checklist; knowledge bar |
| I-15 | Hunger, spread → Cohesion | SOC-2 | `K_COH_HUNGER`, `K_COH_SPREAD` | Cohesion meter |
| I-16 | Global climate → All regions | ENV-1 | `G` | Global banner |
| I-17 | Rival populations, dials → Rival AI → Rival genes | RIV-3 | `ai` weights, rival's `φ`, `α`, `u` | "Rival X evolved Y" |
| I-18 | Population → Region settled → Pickup | MIG-7, PICK-1 | `P_COLONY`, `EP_COLONY` | Pickup on the region |
| I-19 | Thermal stress → Migration | MIG-1 | `push = 1 − σφ` | Migration arrows ("fleeing the cold") |
| I-20 | Cooperation → Hunger losses | GROW-2 | `K_COOP` | Growth breakdown |
| I-21 | Crowding → Plague | COMP-5, EVT `population_loss` | `χ`, `CROWDING_CAP` | Event card |
| I-22 | Stage → Gene availability, rival arrival, deck weights | GENE-4, RIV-1/2, EVT-2 | stage gates, `arrival.minStage`, `byStage` | Locked tier; rival warning |
| I-23 | Population size → EP | EP-1 | `K_EP` | EP breakdown |
| I-24 | Population → Stage | STAGE-1 | `P_COMPLEX`, `COMPLEX_REGIONS` | Stage checklist |
| I-25 | Population → Score | END-1, END-2 | `W_PEAK`, `W_EPOCH` | Run summary |
| I-26 | Free mutations → Genes | OFFER-1..4 | `K_FREE`, drawbacks | Offer card; rival toast |
| I-27 | Player → Population (placement, once) | RUN-2 | `startRule`, `P_START` | Start placement screen |
| I-28 | Free-mutation drawback → Population | OFFER-3 (`population_loss`) | drawback `fraction` | Offer card; cause `mutation` |
| I-29 | Dials, routes, populations → Event targets | EVT-1, EVT-2, EVT-6 | region filters, route state, `occupied` | Which region or route an event hits |
| I-30 | Genes → Harshness → EP | DER-9, EP-1 | Mobility, heat and cold resistance vs. dials | EP breakdown |
| I-31 | Settled populations, harshness → Pickups | PICK-2 | `PICKUP_*`, `HARSH_MAX` | Pickup on the region |
| I-32 | Player → Pickup → EP | PICK-3, PICK-4 | `value` | EP rises by the number shown |

### 6.2 Every pair

Rows act on columns. A cell holds the interactions above, or `·` for **none**. Columns: **T** temperature, **H** terrain, **F** food dial, **Rt** routes, **G** global climate, **S** stock, **P** populations (any species), **Gp** player genes, **Gr** rival genes, **EP**, **Soc** society (C, K), **St** stage, **Ev** events (which ones are drawn, where they hit), **Sc** score.

| From \ To | T | H | F | Rt | G | S | P | Gp | Gr | EP | Soc | St | Ev | Sc |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **T** | · | · | · | · | · | · | I-01, I-09, I-19 | · | I-17 | I-11 | · | · | I-29 | · |
| **H** | · | · | · | · | · | · | I-02, I-09 | · | I-17 | I-11 | · | · | I-29 | · |
| **F** | · | · | · | · | · | I-03 | · | · | · | · | · | · | I-29 | · |
| **Rt** | · | · | · | · | · | · | I-07 | · | · | · | · | · | I-29 | · |
| **G** | I-16 | · | · | · | · | · | (via T) | · | (via T) | (via T) | · | · | (via T) | · |
| **S** | · | · | · | · | · | · | I-04, I-07 | · | · | · | · | · | · | · |
| **P** | · | · | · | · | · | I-05 | I-04, I-07, I-08 | · | I-17 | I-23, I-11, I-18, I-31 | I-14, I-15 | I-24 | I-21, I-29 | I-25 |
| **Gp** | · | · | · | · | · | · | I-01, I-02, I-13, I-20 | GENE-3 (reveal), OFFER-1 (candidates) | · | I-30 | I-14 | I-14 | · | · |
| **Gr** | · | · | · | · | · | · | I-01, I-02, I-13 | · | I-17 | · | · | · | · | · |
| **Ability** | · | · | · | · | · | · | I-09 | I-09 | · | · | · | · | · | · |
| **Events** | I-10 | I-10 | I-10 | I-10 | I-10 | I-10 | I-10, I-21 | · | · | · | · | · | EVT-2 (cooldown, count) | · |
| **EP** | · | · | · | · | · | · | · | I-12 | · | · | · | · | · | · |
| **Soc** | · | · | · | · | · | · | · | · | · | · | · | I-14 | · | · |
| **St** | · | · | · | · | · | · | I-22 (rival arrival) | I-22 | · | EP-2 | SOC-0 | · | I-22 | I-25 |
| **Player** | · | · | · | · | · | · | I-27 | I-12, I-26 | · | I-32 | · | · | · | · |
| **Free mutations** | · | · | · | · | · | · | I-28 | I-26 | I-26 | · | · | · | · | · |

Notable "none" cells, on purpose:

| Pair | Why none |
|---|---|
| P → T, H, F, Rt, G | Living things change only the stock, never the dials (§3.4). |
| Player → T, H, F, Rt, G, S, events | No world editing (C09); enforced by the command handlers' types and a test. |
| Gp ↔ Gr | Species never trade genes (no genetic exchange in the MVP). |
| Soc → P | Society changes nothing in the ecology; it only measures (no culture system, C34). |
| EP → anything but genes | EP is spent only on genes. |
| Rt → S | Routes carry organisms, never food. |
| Events → genes | Events never mutate genes; free mutations are their own system (OFFER). |
| Gr → EP, Soc, St | Rivals have no EP, society or stages (RIV-4). |
| S → Ev | Event targets filter on dials and occupation, never on the stock. |

---

## 7. Tick pipeline and simultaneity rule

### 7.1 Order of one tick

**Commands are not a step.** `submit` applies each command at once, between ticks, in any run status (CMD). `step()` advances time only while `running`; before placement and after the end it changes nothing. For tick `t` (epoch `e = t ÷ TICKS_PER_EPOCH`):

| # | Step | Rules | Notes |
|---|---|---|---|
| B1 | Boundary: end events | EVT-5 | B1–B9 only when `t mod TICKS_PER_EPOCH = 0`. |
| B2 | Boundary: start events | EVT-4 | Scheduled and warned instances whose start is `e`. |
| B3 | Boundary: local climate shift | ENV-2 | |
| B4 | Boundary: rival arrivals and warnings | RIV-2, RIV-1 | |
| B5 | Boundary: deck draw | EVT-2 | An unwarned draw starts now (EVT-4). |
| B6 | Boundary: warnings | EVT-3 | Instances starting at `e + 1`. |
| B7 | Boundary: offers and rival free mutations | OFFER-1, OFFER-4 | |
| B8 | Boundary: rival AI | RIV-3 | |
| B9 | Boundary: expire timed modifiers; count the epoch | GENE-9, END-1 | `EpochStarted(e)` |
| T1 | Gene development and drops | GENE-5, GENE-7, GENE-3 | A completed gene acts from T4 of this tick. |
| T2 | Effective environment; spoilage | ENV-1, FOOD-1, FOOD-2 | |
| T3 | Regrowth | FOOD-3 | |
| T4 | Derived values; **freeze start-of-tick sizes** | DER-1..7, DER-9 | |
| T5 | Predation, then gather claims | PRED-1..3, DER-8 | Claims need the predator's prey food. |
| T6 | Competition | COMP-1..5 | Also yields each region's water level `λ`. |
| T7 | Growth and decline | GROW-1..3, PRED-4 | Also yields each population's `rate`. |
| T8 | Migration and clean-up | MIG-1..7 | |
| T9 | EP income | EP-1 | Over the populations frozen at T4. |
| T10 | Society | SOC-2..5 | Over the populations frozen at T4. |
| T11 | Stage checks | STAGE, EP-2 | Uses end-of-tick sizes and `settled`. |
| T12 | Offer expiry; pickups whose time is up | OFFER-2, PICK-4 | |
| T12b | Natural-selection pickup | PICK-2 | Only when `t mod PICKUP_EVERY_TICKS = 0`, `t > 0`. |
| T13 | Records and end conditions | END-1, END-3 | |
| T14 | Reports; publish | CAUSE-2 | Immutable `Snapshot` + this tick's `SimEvent`s; `t ← t + 1`. |

If the player had no population at T4 (a boundary event killed the last one), T9 and T10 change nothing and T13 ends the run.

Changes from plan §3.7: commands move out of the tick (applied between ticks, so they work while paused); epoch-boundary work is grouped (B1–B9) because events, shifts, offers and rival decisions happen only at boundaries; **predation runs before competition** (T5) because the predator's prey food lowers its claim on the stock (both read start-of-tick sizes, so neither order gives an advantage, but this one never feeds the predator twice); rival AI and offers move to the boundary.

### 7.2 Simultaneity rule

1. **Freeze, compute, commit.** T4 freezes every population size. T5–T7 compute from the frozen sizes and this tick's derived values only; each population gets **one** update in T7. T8 plans every flow from the post-T7 state before applying any.
2. **Shared resources are allocated once.** The stock is split once per tick by COMP-2, whose result is unique; `Σ gathered ≤ GATHER_SHARE · S`, subtracted once.
3. **A species' index gives it no advantage.** Iterating in canonical order (region, then species index) makes runs reproducible, but it does not by itself make them fair, so:
   - every sort has a **total** comparator (Dart's `List.sort` is not stable), and the species index is its **last** key, reached only between entries that are otherwise identical (COMP-2 sorts by claim per weight, then claim, then weight, then index);
   - a sum of more than two per-population terms is added in **ascending order of the values** (two-term sums are exact in either order), so totals never depend on which species has the lower index;
   - shared quantities are updated once from a total (COMP-4), never once per population.

   Evidence: the spike gives the two species of scenario (a) swapped indices and gets each species' state identical bit for bit at every tick; two identical species with swapped indices mirror bit for bit (spike check `checks`). Production keeps this as the **relabel test** (architecture §15). Shuffling the stored order proves nothing, because the code sorts before it iterates.
4. **Randomness only at boundaries and run start**, with one exception: natural-selection pickups draw at their beat (T12b) from their own stream, and only EP depends on it (PICK-2). The ecology (T1–T11) draws no random numbers: given the world and the genes, what happens to organisms is fully determined and explainable (wiki simulation rules: no unexplained random success).
5. **Commands only between ticks** (CMD), validated against the state at that moment; replay applies them at the same point.

---

## 8. State machines

### 8.1 Run

```mermaid
stateDiagram-v2
  [*] --> awaiting_placement : newRun(content, origin, seed)
  awaiting_placement --> running : PlaceLife(valid region)
  awaiting_placement --> ended : EndRun
  running --> ended : P_total = 0 (extinct)
  running --> ended : era over (era_end)
  running --> ended : EndRun (ended_by_player)
  ended --> [*]
```

`paused` and the speed are app-scheduler states (§5.17), not run states; commands work in every state (CMD). A run loaded from a save resumes in the state it was saved in; the app starts it paused.

### 8.2 Stage

```mermaid
stateDiagram-v2
  [*] --> cells
  cells --> complex_life : P_total ≥ P_COMPLEX and settled regions ≥ COMPLEX_REGIONS
  complex_life --> society : SOC-1 (Intelligence ≥ 3, Cooperation ≥ 1, Communication ≥ 1)
  society --> civilization : K ≥ K_CIV and C ≥ C_MIN
```

Never goes back; at most one transition per tick.

### 8.3 Gene (player, per tree node)

Stored status: `hidden`, `revealed`, `developing`, `owned`, `dropping`. Derived for display: `unknown` ("?": hidden with a revealed parent), `eligible`, `affordable`, `offered` (the pending offer's gene).

```mermaid
stateDiagram-v2
  [*] --> hidden
  [*] --> revealed : root gene (run start)
  hidden --> revealed : all parents owned (GENE-3) or offered (OFFER-1)
  revealed --> developing : BuyGene (GENE-4 holds) or AnswerOffer(accept) re-checked
  developing --> owned : ticksLeft = 0
  owned --> dropping : DropGene(trait) (GENE-7 holds)
  dropping --> revealed : drop ticks elapsed (effect and upkeep end)
```

| Status | Has effect | Pays upkeep | Counts in `committed` |
|---|---|---|---|
| hidden, revealed | no | no | no |
| developing | no | no | yes |
| owned | yes | yes | yes |
| dropping | yes | yes | yes |

Rival genes have no tree: a rival's development is a GeneProgress on a trait (`developing` → applied to `baseLevels`).

### 8.4 Event instance

```mermaid
stateDiagram-v2
  [*] --> scheduled : run start (schedule) or warned deck draw (start before era end)
  [*] --> active : deck draw without warn (starts now)
  scheduled --> warned : boundary e = start − 1 and def.warn
  scheduled --> active : boundary e = start (no warning)
  warned --> active : boundary e = start
  active --> ended : boundary e = start + durationEpochs
  ended --> [*]
```

Scheduled starts are clamped to epoch 1 or later (ENV-3), so every warned event gets its full epoch of warning, starting with the boundary at tick 0. The era ending cancels every instance that has not ended.

### 8.5 Society

```mermaid
stateDiagram-v2
  [*] --> active : stage society reached (C = C_START)
  active --> unstable : cohesion falls below C_MIN
  unstable --> active : cohesion back at C_MIN or above
  active --> dormant : SOC-1 fails (a prerequisite gene dropped)
  unstable --> dormant : SOC-1 fails
  dormant --> active : SOC-1 holds, cohesion at C_MIN or above
  dormant --> unstable : SOC-1 holds, cohesion below C_MIN
  active --> civilized : knowledge reaches K_CIV (STAGE-3)
  civilized --> [*]
```

| State | Knowledge | Cohesion |
|---|---|---|
| active | grows (SOC-3) | moves to target |
| unstable | decays | moves to target |
| dormant | decays | moves to target |
| civilized | frozen at `K_CIV` | moves to target (shown, no effect) |

If `C_START < C_MIN`, the society starts `unstable`. The stage step (T11) moves it to `civilized`.

### 8.6 Free-mutation offer

```mermaid
stateDiagram-v2
  [*] --> none
  none --> pending : boundary, chance K_FREE, an eligible gene exists
  pending --> none : AnswerOffer(true), re-check holds → gene developing, drawback applied
  pending --> none : AnswerOffer(true), re-check fails (withdrawn)
  pending --> none : AnswerOffer(false) (rejected)
  pending --> none : BuyGene of the offered gene (bought)
  pending --> none : t = expiresAt (expired)
```

### 8.7 Rival species

```mermaid
stateDiagram-v2
  [*] --> not_scheduled
  not_scheduled --> warned : RIV-1 guard at boundary e (arrives at e + 1)
  warned --> present : boundary e + 1 (RIV-2)
  present --> extinct : last population removed
  extinct --> [*]
```

### 8.8 Pickup

```mermaid
stateDiagram-v2
  [*] --> on_map : PICK-1 (new region) or PICK-2 (natural selection)
  on_map --> collected : CollectPickup (full value)
  on_map --> collected : time up, new_region (full value)
  on_map --> faded : time up, natural_selection
  collected --> [*]
  faded --> [*]
```

---

## 9. Traceability: C01–C34

| ID | Confirmed decision | Rules | Status |
|---|---|---|---|
| C01 | Environment plus organisms interacting | §6 (all of it); DER, COMP, PRED | Implemented |
| C02 | Regional, relatively stable conditions | ENV-1, ENV-2 (dials per region, slow layer) | Implemented |
| C03 | Temperature, ease of movement, resource abundance | Dials T, H, F; DER-2..4; FOOD-1 | Implemented |
| C04 | Conditions change more slowly than resources | Dials change only at epoch boundaries (ENV, EVT); stock every tick (FOOD, COMP) | Implemented |
| C05 | Temperature, disaster probability, sea level | Temperature: DER-2; disasters: EVT deck; sea level: **later** (route events stand in for connectivity changes; land vs. water is C34) | Partly later |
| C06 | Resources needed; favorable mutations improve access | DER-6..8 (need, reach), COMP-3; genes change reach, need, weight | Implemented |
| C07 | Competition; favorable areas outgrow resources | COMP-2; FOOD-3 with GATHER_SHARE; spike scenario (a) | Implemented |
| C08 | Nature autonomous; climate and geography change | ENV-2, ENV-3, EVT, RIV-3; MIG (climate shifts redistribute species; with OI-06, stress alone forces movement) | Implemented |
| C09 | No player world editing | CMD (handlers cannot reach world state; a pickup changes only EP, PICK-3); "no command edits the world" test | Implemented |
| C10 | Player controls mutations; game-driven ones too | CMD BuyGene/DropGene; OFFER-1..4 (player and rivals); RIV-3 | Implemented |
| C11 | Branching discovery; combination | GENE-3 (reveal, "?"), combination genes (two parents) | Implemented |
| C12 | Development across generations | GENE-5 (development time), GENE-7 (drop time); effects on the whole species | Implemented (divergent regional outcomes later) |
| C13 | Elemental origins concern genetics | GENE-8 (bias + ability) | Implemented |
| C14 | Reproduce, spread, die naturally | GROW-1/2 (`natural`), MIG | Implemented |
| C15 | Initial energy is environmental | FOOD (food from the Food dial); no prey needed | Implemented |
| C16 | Common scenario; no initial life; player introduces it | One `world.json` for everyone; RUN-1/2 (time starts at placement); rivals arrive later (RIV-1) | Implemented |
| C17 | Observable accelerated geology | §3 time; ENV-2/3; EVT warnings; `ConditionsChanged`, `RouteChanged` events | Implemented |
| C18 | Grouping by similarity and benefit; society level | Cooperation → cohesion (SOC-2), hunger losses (GROW-2); society (SOC) | Implemented (grouping mechanics later) |
| C19 | Trait vocabulary | Mobility (agility), Strength (physique), Intelligence, Efficiency (consumption), needs → food | Implemented; entertainment and secretion **later** |
| C20 | Society milestone; genetics unlocks culture | STAGE-2 | Milestone implemented; culture **later** (C34) |
| C21 | Genetics = capabilities; culture = their use | Genes only; society measures cohesion and knowledge | Culture **later** (C34) |
| C22 | Civilization definition | SOC-3/4: knowledge beyond lifetimes (K accumulates), coordination (C ≥ C_MIN), autonomy (Intelligence) | Implemented |
| C23 | Civilization without sexual reproduction | One growth rule (GROW); no reproduction modes | Implemented |
| C24 | Survive and prosper; civilization and longevity leaderboard | END-2/4; local leaderboard, one list per level (DIFF-4, architecture §14) | Implemented (stage first: OI-02, decided by Julia at G1) |
| C25 | Minimum population matters | STAGE-1 (`P_COMPLEX`, `COMPLEX_REGIONS`); MIG-4/6 (`P_FOUND`, `P_MIN`) | Implemented (species recognition later) |
| C26 | Portrait offline GUI sim; era ~20 min; score; local leaderboard | §3 pacing; END; architecture | Implemented |
| C27 | 7 regions, 3 dials, routes; autonomous world; warnings; no editing | ENV, EVT-3, CMD; V-01, V-13 | Implemented |
| C28 | One gene set; 6 traits + 2 social; every level costs upkeep | GENE-1, DER-1; V-06, V-10 | Implemented |
| C29 | Origin: start region, +1 trait, one ability; none stronger | RUN-2, GENE-8; "no origin stronger" checked by batch (E6) | Implemented |
| C30 | Fit → food share → growth/decline → migration; every change has a cause | DER → COMP → GROW → MIG; CAUSE-1/2 | Implemented; stress also triggers migration (OI-06, decided by Julia at G1) |
| C31 | EP from population with harsh bonus; ~25 genes in 3 trees; hidden; development; drops; free mutations | EP-1/2; PICK; GENE; OFFER | Implemented; pickups specified (CR-07) |
| C32 | Two AI rivals mid-game; one preys | RIV; PRED | Implemented |
| C33 | Four stages | STAGE; SOC | Implemented |
| C34 | Deferred: culture sliders, innovations, land vs. water, reproduction modes, dark ages, codex, extra traits | None implemented; §2 scope guard | Later |

---

## 10. Deviations from the plan

Every deviation stays inside the approved core. Each has an open issue so the team lead (or Julia, where marked) can overturn it. Architecture deviations from plan §6 are listed in OI-23.

| # | Plan says | This spec | Reason | OI |
|---|---|---|---|---|
| 1 | Competition: proportional split by weight, capped by need (§3.6 I-04) | Same, plus only `GATHER_SHARE` of the standing stock can be gathered per tick (COMP-1) | Without it, a crashed region never recovers: survivors eat every tick's regrowth and the stock stays at zero (spike F1) | OI-04 |
| 2 | Reach = "share of food a population can get to" (§3.3) | Reach = share of gathered food that feeds it; claims are `need / α` (DER-4, DER-8) | The literal reading rewards rough terrain for a lone species (spike F3) | OI-05 |
| 3 | "Hungry populations migrate" (§2.3) | Push = `1 − σ·φ`: hungry or thermally stressed (MIG-1) | Under the core rule a species that is fully fed but shrinking from stress never leaves and dies in place; with stress, climate refugees also move faster. Both rules let the better-adapted species take over after a shift (spike check `push`). Approved | OI-06 (Julia, G1) |
| 4 | "Outflow toward neighbors with better fit and free food, scaled by mobility and route cost" (I-07) | Flow ∝ push × mobility × the growth a migrant would gain (MIG-2, MIG-3) | Comparing fit and free food separately kept permanent one-way flows and transit deaths between settled regions that differ in reach or fit; comparing growth makes every flow fade at rest, as long as `MIG_GAIN` < 1 (spike F4, F10, F12) | team lead (review round 1) |
| 5 | — | `P_FOUND`, the "received migrants" exemption, founding only where a migrant would grow, and a founder cap from the unclaimed food (MIG-3, MIG-4, MIG-6) | Lets a trickle found a colony without spawning dust populations, hopeless colonies of a dying species, or founders a region cannot feed (spike F4, F12) | team lead (review rounds 1, 3) |
| 6 | Route `cost` 1..3 used by migration (§3.1) | Route cost (plus terrain above Mobility) means **transit deaths**, a new death cause `transit` (MIG-5) | Makes the cost visible and explainable ("3 lost on the way") and gives Mobility a second use; flows fading at rest mean no permanent transit deaths | — |
| 7 | `T_eff = T + G` (§3.1) | `T_eff` clamped to `±T_EFF_LIMIT`, limit 3 or 4 (ENV-1) | Keeps thermal stress within the range resistances (max 3) can answer; 2 is excluded so an ice age still reaches Frozen regions | — |
| 8 | `EP = k_ep · log10(1 + P_total) + …` (§3.3) | `K_EP · sqrt(P_total) + …` (EP-1) | Determinism across devices and CI (no libm `log`) | OI-03 |
| 9 | `φ = clamp(1 − k_T·s + originBonus, …)` | No `originBonus`; no `φ_max` | No origin fit bonus exists in §2.2 (C29) | — (§4.1) |
| 10 | Local climate shift listed among the ~10 events (§3.4) | A rule every `SHIFT_EVERY_EPOCHS` (ENV-2), not a deck event | A steady rhythm the player can learn; logged as `ConditionsChanged` | OI-16 |
| 11 | Tick pipeline §3.7 | Commands between ticks; boundary steps grouped; predation before competition; rival AI and offers at boundaries | §7.1 | OI-08, OI-26 |
| 12 | `SetSpeed`, `Pause`, `Resume` commands (§6.3) | App-scheduler controls, not simulation commands | They change no simulation state; keeping them out of the command log keeps saves and replays clean | OI-07 |
| 13 | "A simple AI picks genes" (§2.5) | Rivals raise trait levels directly (no trees, no EP) | One small scoring rule (RIV-3) instead of a second economy | OI-09 |
| 14 | Free mutation is "a free gene" | Accepted offers develop without a slot, re-checked on accept | Development time is universal (C12); a slot would make offers unanswerable when the player is busy | OI-10 |
| 15 | Cooperation: "less loss in crowded regions" | Cooperation reduces hunger losses (GROW-2) | Crowded regions are hungry regions; one rule, no second crowding measure for the ecology | OI-24 |
| 16 | EP bonus for the first population in a region is granted (§3.3, I-18) | It is a pickup the player taps, and collects itself if ignored; plus small natural-selection pickups (PICK) | Something to do on the map between gene decisions | CR-07 (Julia) |
| 17 | One difficulty | Three levels as constant levers (DIFF) | Lets the player choose how hard and how dangerous | CR-08 (Julia) |
