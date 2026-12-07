---
type: design
document: D1.4 spike report
status: approved v1 (G1, Julia, 2026-12-05)
owner: Game Systems Designer
date: 2026-12-05
inputs:
  - tool/spike/ (run with `dart run tool/spike/main.dart`)
  - docs/design/01-systems-spec.md (the rules the spike implements)
---

# Ecology spike report

A throwaway, pure-Dart, headless spike of the ecological core, written to find out whether the rules in plan §3 produce the three dynamics phase 1 must show, and what breaks. It drove the rule changes in spec §10 rows 1–5 (F1, F3, F4, F10).

**Every number below comes from placeholder constants** (`tool/spike/placeholders.dart`), chosen only to make the dynamics visible. None is a balance value.

## 1. What the spike covers

| Covered (spec rules) | Not covered (not needed to show the three dynamics) |
|---|---|
| Food stock with logistic regrowth and a floor (FOOD-1, FOOD-3) | Predation, events, genes and EP, offers, rivals' AI, society, stages, score |
| Gather share and water-filling competition, with the water level (COMP-1..4) | Private food and spores (origin abilities) |
| Fit, reach, upkeep, weight, need (DER-1..6, DER-8) | Global climate as an event (the spike sets `G` directly) |
| Births and deaths with cause breakdowns, realized growth per unit (GROW-1..3) | |
| Migration toward the growth a migrant would get (fed from the water level or the unclaimed food), founder cap, founding only where growth is positive, clean-up (MIG-1..6); both push rules of OI-06; flow stability (`MIG_GAIN`) | |
| Two species; deterministic; books checked every tick; relabel check | |

```
tool/spike/
  main.dart          dart run tool/spike/main.dart [a|b|c|push|rest|stability|reach|checks]
  placeholders.dart  every constant, labeled PLACEHOLDER
  ecology.dart       the model (~540 lines)
  scenarios.dart     the scenarios, traces and checks
```

Run time: everything (about 30,000 ticks) runs in 0.4 s including VM start-up; one tick of 4 regions × 2 species takes about 2 µs (JIT, laptop). The 2 ms step budget is not a concern.

## 2. Placeholder values used

| Constant | Placeholder | Constant | Placeholder |
|---|---|---|---|
| `K_CAP` | 100 | `K_BIRTH` | 0.05 |
| `K_REGROW` | 4 | `K_NATURAL` | 0.01 |
| `REGROW_FLOOR` | 0.05 | `K_STRESS` | 0.01 |
| `GATHER_SHARE` | 0.12 | `K_STARVE` | 0.10 |
| `U0` | 0.1 | `K_MIG` | 0.3 |
| `upkeepPerLevel` (all traits) | 0.08 | `K_MOB` | 0.5 |
| `K_EFF` | 0.25 | `MIG_MARGIN` | 0.05 (of `K_BIRTH`) |
| `K_T` | 0.35 | `MIG_MAX_SHARE` | 0.2 |
| `FIT_MIN` | 0.05 | `K_TRANSIT` | 0.15 |
| `T_EFF_LIMIT` | 3 | `P_FOUND` | 0.5 |
| `K_H` | 0.25 | `P_MIN` | 1 |
| `K_INT` | 0.05 | `P_COLONY` | 10 |
| `REACH_MIN` | 0.25 | `K_STR` | 0.25 |

Trace columns: `P` population, `fed` = σ, `fit` = φ, `reach` = α, then the tick's tagged causes (the spike's version of CAUSE-1).

## 3. The three dynamics

### (a) Growth → competition → crash

Two species start with 5 each in a rich basin (Food 5) with a poorer ridge next door. *Grazer* is plain; *Hardy* has Strength 1 and Efficiency 1 (more upkeep, a bigger share, lower need).

```
t=90    Basin stock 280.3/500  Grazer P=170.6 fed 100% | +8.2 births, -1.6 natural
                               Hardy  P=170.6 fed 100% | +8.2 births, -1.6 natural
t=100   Basin stock 182.1/500  Grazer P= 92.3 fed  65% | +3.4 births, -3.6 hunger, -10.6 left (2.5 lost en route)
                               Hardy  P=223.3 fed  88% | +9.7 births, -2.7 hunger, -2.6 left
        Ridge stock 175.9/200  Grazer P= 77.3 fed 100% | +8.2 arrived   (reach 75%: rougher terrain)
t=120   Basin stock 122.6/500  Grazer P= 30.2 fed  52% | -1.5 hunger
                               Hardy  P=232.3 fed  70% | +8.1 births, -7.1 hunger
t=300   Basin stock  88.6/500  Hardy  P=177.6 fed  73%   (Grazer gone from both regions)
        Ridge stock  35.5/200  Hardy  P= 53.2 fed  73%   (no flows: nothing moves after t=400)
peak 433.8 at t=108; trough 230.1 at t=282 (-47%); Grazer extinct, Hardy 230.7
```

Growth while the stock is a buffer (σ = 100%), the buffer drained past what regrowth can carry, competition by weight and need (Hardy is better fed from the same stock), escape to the ridge, a 47% crash, competitive exclusion of the weaker species, then rest: no migrant moves after t = 400.

### (b) A climate shift reverses an advantage

A warm shelf (T +1) and a cold tundra (T −1), one route apart. *Sunward* has Heat resistance 2; *Frostward* has Cold resistance 2. At t = 400 an ice age sets the global climate to −2: the shelf turns cold (−1), the tundra freezes (−3, at `T_EFF_LIMIT`).

```
t=399  Shelf  T+1  Sunward   P=113.6 fed 73% fit 100%
       Tundra T-1  Frostward P= 85.2 fed 73% fit 100%   Shelf held by Sunward 100%
>>> t=400 ice age
t=401  Shelf  T-1  Sunward   P=111.0 fed 73% fit  65% | +2.7 births, -3.0 hunger, -1.1 cold
                   Frostward P= 13.7 (arrived this tick)
       Tundra T-3  Frostward P= 67.5 fed 73% fit  65% | -0.9 cold, -15.8 left (2.1 lost en route)
t=450  Shelf  T-1  Sunward   P= 11.3 fed 51% fit  65% | -0.6 hunger, -0.1 cold
                   Frostward P= 98.6 fed 79% fit 100% | +3.9 births   Shelf held by Sunward 10%
       Tundra T-3  Frostward P= 63.6 fed 100%           (no hopeless Sunward colony here: MIG-4)
t=550  Shelf  T-1  Frostward P=115.4                    totals: Sunward 0.0, Frostward 197.9
```

The genes that won the shelf became dead upkeep plus a cold penalty; the cold-adapted species moved in at once and held the region within about 50 ticks.

### (c) Mobility pays off, or not, depending on terrain

Four regions in a line. *Strider* has Mobility 2 (more upkeep); *Squat* has Mobility 0. Both start with 10 in the first region. The same pair runs on an open map (Terrain 0, route cost 1) and on a rugged map (Terrain 2, route cost 2).

```
OPEN map,   t=100:  Strider @R2 P=218.4 fed 93% (spread first)  | Squat @R0 P=107.6
            t=400:  Squat holds R0-R2; R3 Strider 20.8 vs Squat 75.0 (Squat invading)
            t=1200: Squat 98.8 in each region = 395.3; Strider 0.0
RUGGED map, t=100:  Squat  @R1 P=1.5  fed 49% reach 50% | -0.4 left (0.1 lost en route)
                    Strider@R1 P=110.3 fed 85% reach 100%
            t=1200: Strider 85.2 in each region = 340.8; Squat 0.0
```

On open ground Mobility buys a head start (Strider reaches the far region first, t = 101) but is only upkeep after that: the cheaper species invades and excludes it everywhere. On rugged ground Mobility doubles the food each unit can use and cuts transit losses: the mobile species takes everything.

## 4. Findings

| # | Finding | Evidence | What changed |
|---|---|---|---|
| **F1** | **A crashed region never recovered.** With every population able to eat the whole stock, the survivors of a crash eat each tick's regrowth, so the stock stays at zero for the rest of the era (a permanent trap). | First run of (a), before the fix: `Basin stock 0.0/500` from t = 220 to t = 800, Hardy held at 12.7 by floor regrowth. | Spec COMP-1: only `GATHER_SHARE` of the standing stock can be gathered per tick. After it: crash, then a stable recovery (trace above). |
| **F2** | **Where populations are food-limited, every region settles at the same share of its capacity**, set only by `GATHER_SHARE`, `K_REGROW / K_CAP` and `REGROW_FLOOR`. Genes decide how many live there, not how full the food bar ends. | Basin 88.6/500, Ridge 35.4/200, Shelf 70.9/400: all 0.177, matching the closed form in spec FOOD. | Formula in spec FOOD; content warning V-15 (x* ≥ 0.15). A sweep of `GATHER_SHARE` 0.05 → 0.15 (first migration rule) took the crash in (a) from none to deep (418 → 100, region left over-grazed). |
| **F3** | **Reach read as "a share of the stock it can take" rewards rough terrain** for a lone species: it under-grazes and settles at a better point of the regrowth curve. Read as "food costs 1/α to gather", it hurts monotonically. | Squat alone, open vs. rugged: stock-share model 395.3 → **628.7**; gather-cost model 395.3 → **197.6** (exactly half at α = 0.5). | Spec DER-4, DER-8: reach is a gather cost. |
| **F4** | **The first migration rule moved organisms forever.** (i) A fixed outflow at equilibrium circulated between regions and bled populations through transit losses. (ii) The founding minimum was too blunt: an invasion flow of 0.85 per tick was cancelled every tick by `P_MIN` = 1. | (i) Squat alone on the rugged map: 49.4 with the first rule vs. 197.6 now. (ii) The first runs of (b) left the shelf held 100% by Sunward after the ice age; the flow toward the shelf existed but never founded a population. | MIG-4 and MIG-6: `P_FOUND` ≤ `P_MIN`, and a population receiving migrants is not removed. (i) led to F10. **Correction (review round 1):** the first report also blamed the hunger-only push for (b) staying stuck. That was wrong: (ii) was the cause; see F11 for what the push rule really changes. |
| **F5** | **At capacity, a population is always partly hungry.** With the growth law of plan §3.6, σ settles at (K_NATURAL + K_STARVE) / (K_BIRTH + K_STARVE) = 0.73 here: "hunger" deaths never stop. | Every equilibrium row: `fed 72–75%, -hunger`. | Spec GROW note; OI-11: the snapshot gives a fed band so the UI says "at capacity", not "starving". |
| **F6** | **Incumbents have no lasting edge any more.** With the first rule, a mobile species that arrived first kept a far region forever although it was less efficient. Comparing growth (F10) lets the better competitor invade exactly when its newcomers would grow there. | Open map: before, Strider held R3 forever (85.2); now Squat invades R3 (75.0 vs 20.8 at t = 400) and excludes Strider by t = 800. | OI-21 premise changed: `MIG_MARGIN` now only filters negligible gaps. Mobility still buys a head start. |
| **F7** | **Share and need genes are invisible while food is plentiful.** Grazer and Hardy are identical until the stock binds (t ≈ 90). | Scenario (a), t = 1..90. | Input for phase 3: the gene preview should talk about "when food runs short". |
| **F8** | **The ecology settles fast.** Every scenario reaches rest within 300–400 ticks; a climate takeover completes within about 50–150 ticks. | All traces. | Input for phase 2: events, the climate schedule, rivals and the player's genes must keep the world moving after the first third of an era; thermal genes must develop within about one epoch, or a warned ice age cannot be answered in time (OI-18). |
| **F9** | **Determinism holds, and an index gives a species no advantage.** Shuffling the stored order proves nothing (the code sorts before it iterates); the meaningful check gives species other indices. | Same inputs twice: identical state. Scenario (a) with the two species' indices swapped: each species identical **bit for bit at every tick** (largest relative difference 0). Two identical species with swapped indices mirror bit for bit. Food and population books balanced every tick. | Spec §7.2 #3: total comparators with the index last, ascending-value sums, shared totals applied once (the spike subtracts consumption once and sorts the split by ratio, claim, weight, then index). Architecture §15: the relabel test. |
| **F10** | **Flows must compare what a migrant would actually get.** The first rule compared `fit × reach × free food`; at rest the free-food share is the same everywhere while fit and reach differ, and reach was counted twice (it is already in σ). Result: permanent one-way flows and transit deaths between settled regions (review round 1 measured 0.29% / 0.83% / 1.28% of a rough region's population leaving every tick forever next to open ground, for terrain 1 / 2 / 3, 3–10% below its size without the route). | Now (check `rest`): open region next to rough terrain 1 / 2 / 3: the last migrant moves at t = 110 / 122 / 129; after t = 2000 nothing is sent and nothing dies en route; the rough region holds exactly its no-route size (74.1, 49.4, 24.7). Scenario (a): no migrant after t = 400. | Spec MIG-2, MIG-3: home and destination are compared by net growth per unit (residents: what they got; newcomers: the same rules for one unit fed at the region's water level). At rest every growth is 0, so every flow stops. |
| **F12** | **Migration must not chase last tick's numbers too hard, and must not found colonies it cannot feed.** (i) Flows react to last tick's growth, so a high flow constant overshoots, reverses and can bounce forever with transit deaths (review round 2). (ii) A dying species seeded colonies where it could not live, because "declining more slowly" beat its collapsing home (round 1 trace: 7.9 Sunward in the frozen tundra at fit 5%). (iii) The estimate for an empty region ignored how much food was left: 9.9 units could move into a region holding 0.2 food and flow back. | (i) Check `stability`, two regions, one emptied by a shock: `MIG_GAIN` 0.35 (placeholders), 1.17, 1.76 and 2.35 settle after one reversal with nothing moving later; 3.52 (`K_MIG` 3, `MIG_MAX_SHARE` 1, `MIG_MARGIN` 0) reverses 795 times in 1,500 ticks, 10,414 sent and 1,358 lost in the last 500; 5.87 (`K_MIG` 5, max 0.2) reverses 1,465 times. (ii) Trace (b) at t = 450: no Sunward in the tundra any more. (iii) Rule change only (no spike scenario reproduces the review's case; scenarios a–c are unchanged by it). | MIG-3: `MIG_GAIN` with a V-15 warning at ≥ 1 ("flows fade at rest" holds below it; between 1 and 2 bouncing dies out on its own and the `MIG_MARGIN` dead zone only makes it stop sooner; above 2 the dead zone stops it only for small shocks, which is why the spike's 2.35 settles with the margin at 0.05); founders capped at what the unclaimed food can feed. MIG-4: found only where the estimated growth is positive. MIG-2: newcomers in a region where every claim was met are fed from the unclaimed food. |
| **F11** | **What the stress term in the push really changes (OI-06).** Both push rules let the better-adapted species take over after a climate shift; adding stress makes it faster. The core rule fails in one case: a population that is fully fed but shrinking (`K_NATURAL + K_STRESS·s > K_BIRTH·φ`) has no hunger, so it never leaves and dies in place. | Check `push` (after round 3's founding rule). (b), Frostward Cold 2: Sunward left at t = 450: 11.3 (stress) vs 18.3 (hunger only); both 0 by t = 550. Frostward Cold 1 (stress 2 in the tundra): 7.1 vs 26.8 at t = 450; both 0 by t = 550. **Fed but shrinking** (a frozen, food-rich region next to an empty mild one): with stress, the species moves and settles the mild region (98.8 at t = 600); hunger only: it stays fed at 100%, shrinks to 4.1 by t = 150 and dies out without ever leaving. | OI-06 rewritten for Julia around these two effects. |

## 5. What the spike does not prove

- **Balance.** The placeholders were tuned for visibility. Phase 2 sets real values; the batch simulator (phase 5) measures E3, E5–E7.
- **The rest of the pipeline.** Predation, events, genes, society and rivals are specified (spec §5) but not spiked; their rules are simple decision tables with no feedback loop as sensitive as food and migration. The predation-trickle case (a predator fed by a perpetual trickle of prey) is closed by F10's rule on paper (spec MIG edges), not by a spike run.
- **Relabeling with three species.** The spike has two species per region, where every two-term sum is exact; spec §7.2 adds ascending-value sums for three. The production relabel test covers it.
- **Feel.** Whether a 50-tick takeover reads well at 1× is a phase 3 and playtest question.

The spike stayed in `tool/spike/` as evidence for this report until phase 7, which deleted it once the real engine had been compared with the phase 2 model (`04c-balance-report-v2.md`); it is in the git history.
