---
type: design
document: D1.4 spike report
status: draft
owner: Game Systems Designer
date: 2026-12-05
inputs:
  - tool/spike/ (run with `dart run tool/spike/main.dart`)
  - docs/design/01-systems-spec.md (the rules the spike implements)
---

# Ecology spike report

A throwaway, pure-Dart, headless spike of the ecological core, written to find out whether the rules in plan §3 produce the three dynamics phase 1 must show, and what breaks. It drove four changes to the rules (F1, F3, F4) that the spec now contains.

**Every number below comes from placeholder constants** (`tool/spike/placeholders.dart`), chosen only to make the dynamics visible. None is a balance value.

## 1. What the spike covers

| Covered (spec rules) | Not covered (not needed to show the three dynamics) |
|---|---|
| Food stock with logistic regrowth and a floor (FOOD-1, FOOD-3) | Predation, events, genes and EP, offers, rivals' AI, society, stages, score |
| Gather share and water-filling competition (COMP-1..4) | Private food and spores (origin abilities) |
| Fit, reach, upkeep, weight, need (DER-1..6, DER-8) | Global climate as an event (the spike sets `G` directly) |
| Births and deaths with cause breakdowns (GROW-1..3) | |
| Gradient migration over routes, founding, clean-up (MIG-1..6) | |
| Two species; deterministic, order-independent, books checked every tick | |

```
tool/spike/
  main.dart          entry point: dart run tool/spike/main.dart [a|b|c|reach|checks]
  placeholders.dart  every constant, labeled PLACEHOLDER
  ecology.dart       the model (~450 lines)
  scenarios.dart     the scenarios, traces and checks
```

Run time: the whole set (about 12,000 ticks across all scenarios) runs in under 0.4 s including VM start-up; one tick of 4 regions × 2 species takes about 2.3 µs (JIT, laptop). The 2 ms step budget is not a concern.

## 2. Placeholder values used

| Constant | Placeholder | Constant | Placeholder |
|---|---|---|---|
| `K_CAP` | 100 | `K_BIRTH` | 0.05 |
| `K_REGROW` | 4 | `K_NATURAL` | 0.01 |
| `REGROW_FLOOR` | 0.05 | `K_STRESS` | 0.01 |
| `GATHER_SHARE` | 0.12 | `K_STARVE` | 0.10 |
| `U0` | 0.1 | `K_MIG` | 0.3 |
| `upkeepPerLevel` (all traits) | 0.08 | `K_MOB` | 0.5 |
| `K_EFF` | 0.25 | `MIG_MARGIN` | 0.05 |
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
t=100   Basin stock 182.1/500  Grazer P=143.1 fed  60% | +4.5 births, -6.0 hunger, -1.5 natural, -3.5 left
                               Hardy  P=210.9 fed  81% | +8.5 births, -4.0 hunger, -2.1 natural, -2.4 left
        Ridge stock 190.5/200  Grazer P= 27.1 fed 100% | +2.7 arrived   (reach 75%: rougher terrain)
t=140   Basin stock 103.6/500  Grazer P= 41.0 fed  52% | +1.1 births, -2.0 hunger
                               Hardy  P=181.7 fed  70% | +6.4 births, -5.4 hunger
t=300   Basin stock  88.6/500  Hardy  P=178.8 fed  73%   (Grazer gone from both regions)
peak 394.0 at t=117; trough 229.9 at t=281 (-42%); Grazer extinct, Hardy 230.5
```

Growth while the stock is a buffer (σ = 100%), the buffer drained past what regrowth can carry, competition by weight and need (Hardy is better fed at the same stock), migration to the ridge, a 42% crash, and competitive exclusion of the weaker species.

### (b) A climate shift reverses an advantage

A warm shelf (T +1) and a cold tundra (T −1), one route apart. *Sunward* has Heat resistance 2; *Frostward* has Cold resistance 2. At t = 400 an ice age sets the global climate to −2: the shelf turns cold (−1), the tundra freezes (−3, at `T_EFF_LIMIT`).

```
t=399  Shelf  T+1  Sunward   P=113.6 fed 73% fit 100%
       Tundra T-1  Frostward P= 85.2 fed 73% fit 100%   Shelf held by Sunward 100%
>>> t=400 ice age
t=401  Shelf  T-1  Sunward   P=111.0 fed 73% fit  65% | +2.7 births, -3.0 hunger, -1.1 cold
                   Frostward P=  1.0 (arrived this tick)
       Tundra T-3  Frostward P= 82.1 fed 73% fit  65% | -0.9 cold, -1.1 left
t=450  Shelf  T-1  Sunward   P= 31.9 fed 56% fit  65% | -1.5 hunger, -0.3 cold
                   Frostward P= 76.3 fed 87% fit 100% | +3.2 births, +0.4 arrived
                                                        Shelf held by Sunward 29%
t=550  Shelf  T-1  Frostward P=116.2                    Shelf held by Sunward 0%
       totals: Sunward 0.0, Frostward 182.4
```

The same genes that won the shelf became dead upkeep plus a cold penalty; the cold-adapted species walked in and took the region in about 150 ticks.

### (c) Mobility pays off, or not, depending on terrain

Four regions in a line. *Strider* has Mobility 2 (more upkeep); *Squat* has Mobility 0. Both start with 10 in the first region. The same pair runs on an open map (Terrain 0, route cost 1) and on a rugged map (Terrain 2, route cost 2).

```
OPEN map,   t=1200: Squat R0 98.8, R1 98.8, R2 98.8 | Strider R3 85.2
            totals: Strider 85.2, Squat 296.5; Strider settled the far region first (t=111)
RUGGED map, t=100:  Squat  @R0 P=5.7  fed 43% reach 50% | -0.3 hunger
                    Strider@R1 P=103.7 fed 87% reach 100% | -3.6 left (0.8 lost en route)
            t=1200: Strider 85.2 in each of R0..R3 = 340.8; Squat 0.0
```

On open ground Mobility is only upkeep: the cheaper species wins three regions of four. On rugged ground it doubles the food each unit can use and cuts transit losses: the mobile species takes everything.

## 4. Findings

| # | Finding | Evidence | What changed |
|---|---|---|---|
| **F1** | **A crashed region never recovered.** With every population able to eat the whole stock, the survivors of a crash eat each tick's regrowth, so the stock stays at zero for the rest of the era (a permanent trap). | First run of (a), before the fix: `Basin stock 0.0/500` from t = 220 to t = 800, Hardy held at 12.7 by floor regrowth. | Spec COMP-1: only `GATHER_SHARE` of the standing stock can be gathered per tick. After it: crash, then a stable recovery (trace above). |
| **F2** | **Where populations are food-limited, every region settles at the same share of its capacity**, set only by `GATHER_SHARE`, `K_REGROW / K_CAP` and `REGROW_FLOOR`. Genes decide how many live there, not how full the food bar ends. | Basin 88.6/500, Ridge 35.4/200, Shelf 70.9/400: all 0.177, matching the closed form in spec FOOD (x* = 0.177 for these placeholders). | Formula in spec FOOD; content warning V-15 (x* ≥ 0.15). Sweep of `GATHER_SHARE` 0.05 → 0.15 (K_BIRTH 0.05): the crash in (a) goes from none (337 → 336) to mild (397 → 377), clear (391 → 230) and deep (418 → 100, region left over-grazed). |
| **F3** | **Reach read as "a share of the stock it can take" rewards rough terrain** for a lone species: it under-grazes and settles at a better point of the regrowth curve. Read as "food costs 1/α to gather", it hurts monotonically. | Squat alone, open vs. rugged: stock-share model 395.3 → **628.7**; gather-cost model 395.3 → **197.6** (exactly half at α = 0.5). | Spec DER-4, DER-8: reach is a gather cost. |
| **F4** | **Migration needed three fixes.** (i) A fixed outflow at equilibrium circulates forever between regions and bleeds populations through transit losses. (ii) Hunger alone never moves a thermally stressed population, because its low fertility keeps it fed. (iii) An invasion flow of 0.85 per tick was cancelled every tick by a founding minimum of 1. | (i) Squat alone on the rugged map: 49.4 with the first rule (fixed outflow, hunger push) vs. 197.6 after the fixes. (ii) Before the fix, scenario (b) ended with the shelf held 100% by Sunward and Frostward stuck in the frozen tundra at fit 65%, fed 91%. (iii) The same run, after (ii) alone. | Spec MIG-1 (push = 1 − σφ), MIG-3 (flow ∝ attractiveness gap), MIG-4 and MIG-6 (`P_FOUND` ≤ `P_MIN`; a population receiving migrants is not removed). |
| **F5** | **At capacity, a population is always partly hungry.** With the growth law of plan §3.6, σ settles at (K_NATURAL + K_STARVE) / (K_BIRTH + K_STARVE) = 0.73 here: "hunger" deaths never stop. | Every equilibrium row: `fed 72–75%, -hunger`. | Spec GROW note; OI-11: the UI must say "at capacity", not "starving". |
| **F6** | **Incumbents have an edge.** A region held by one species is invaded only when it looks better by `MIG_MARGIN`; so a mobile species that arrives first keeps a far region even where it is less efficient. | Open map: Strider holds R3 forever (85.2) although Squat wins every shared region. | Kept (it makes spreading early matter); OI-21 asks to watch it in the batch runs. |
| **F7** | **Share and need genes are invisible while food is plentiful.** Grazer and Hardy are identical until the stock binds (t ≈ 95). | Scenario (a), t = 1..90. | Input for phase 3: the gene preview should talk about "when food runs short". |
| **F8** | **The ecology settles fast.** Every scenario reaches equilibrium within 300–400 ticks; a climate reversal completes in about 150 ticks. | All traces. | Input for phase 2: events, the climate schedule, rivals and the player's genes must keep the world moving after the first third of an era; and thermal genes must develop within about one epoch, or a warned ice age cannot be answered in time (OI-18). |
| **F9** | **Determinism and simultaneity hold.** | Same inputs twice: identical state. Species stored in reverse order: identical state. Food and population books balanced every tick (the spike throws otherwise). | Contract in architecture §10; same checks become production tests. |

## 5. What the spike does not prove

- **Balance.** The placeholders were tuned for visibility. Phase 2 sets real values; the batch simulator (phase 5) measures E3, E5–E7.
- **The rest of the pipeline.** Predation, events, genes, society and rivals are specified (spec §5) but not spiked; their rules are simple decision tables with no feedback loop as sensitive as food and migration.
- **Feel.** Whether a 150-tick reversal reads well at 1× is a phase 3 and playtest question.

The spike stays in `tool/spike/` as evidence for this report; it is not imported by anything and can be deleted after G1.
