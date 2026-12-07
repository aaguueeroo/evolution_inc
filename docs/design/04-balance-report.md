---
type: design
document: D2.3 balance report v1.1
status: approved v1.1 (G2, Julia, 2026-12-05)
owner: Game Content Designer
date: 2026-12-05
inputs:
  - assets/data/*.json (contentVersion 0.1.0, after review round 1)
  - docs/design/01-systems-spec.md v1.1 (CR-01, CR-02, CR-03), schemas/ (V-01..V-19), 01a-spike-report.md
  - docs/GAME_PLAN.md §4.3 (E3, E5, E6, E7; E2 and E4 noted)
  - tool/balance/ (model, policies, checker); runs: 200 seeds × 4 origins × 3 policies per configuration
---

# Evolution Inc. — Balance report v1.1

**Every result here comes from a throwaway model, not the engine.** Phase 5 builds `lib/sim/` and `tool/simulate.dart`; phase 7 re-measures every target there and with playtests. Read the numbers as "the content is in the right region and these are its risks", not as proof. **E5, E6 and E7 are estimates, to verify in phase 7.**

**v1.1** re-measures everything after review round 1: spec v1.1 (cohesion counts hunger only below a population's normal fed level, CR-01; rivals enter on normal dials, CR-02; private-food bound, CR-03), `K_MIG` 0.2 → 0.15, faster tier-2/3 thermal genes, and the replaced and corrected drawbacks and events (§7, step 8). The writer's text changes do not affect the numbers.

## 1. Summary

| Target | Plan §4.3 | Result in the model (200 seeds per origin and policy) | Verdict |
|---|---|---|---|
| **E3** decision rhythm | An affordable, meaningful choice every 30–90 s | After each purchase a gene is affordable again in a median of 30 s (early), 41 s (mid), 44 s (late); 90th percentile 49–69 s. One decision (buy, drop or offer) every **56 s** on average. | **Met in the model** for the competent policy. Two weak spots (§4.4): purchases thin out late (median gap 138 s between buys; offers and drops fill in), and 37–46% of waits are under 30 s. |
| **E5** skill matters | Competent ≥ 50% Civilization; random ≤ 10% | Competent **94%**; random **0.3%** (2 of 800 runs); greedy 10% | **Estimate: met with margin.** To verify in phase 7. Risk: competent sits near a ceiling (§5.2). |
| **E6** no origin stronger | Civilization rate per origin within ±10 points of the mean (competent) | Air 94, Fire 98, Earth 90, Water 95 (mean 94; spread −4..+4) | **Estimate: met at v1 difficulty.** At a harder setting (K_CIV 1,400) the origins separate more than before: Fire 93, Air 71, Water 68, Earth 65 (Fire +19, Earth −9). **Main risk of this report** (§5.1). With rivals but no offers or events, Earth sits at the edge (−10). To verify in phase 7. |
| **E7** no single winning build | ≥ 2 distinct builds reach Civilization | Tall (Efficiency) **94%**, strong (Strength) **85%**, wide (Mobility) **67%** | **Estimate: met.** All three scripted builds reach Civilization in most seeds. To verify in phase 7 with real gene-set clustering. |
| E2 era length | Median 20–30 min at 1× | Fixed at 24 min (1,440 ticks × 1 s) plus paused decision time | Met by construction; playtests measure the paused time. |
| E4 first runs reach Complex life | ≥ 70% | Every policy, including random, reaches it in 100% of seeds, at epoch 3.4–3.5 | Indicative only (E4 is a playtest target). |
| Extinction (not a plan target) | Every outcome tier reachable (DoD) | Idle player 2% extinct; wide build 1% (Air 4%); random, greedy and the tall and strong builds 0% | **Weak** (§5.3): the Extinct tier is reachable, but almost only through neglect. |

Change requests: **CR-01**, **CR-02** and **CR-03** are accepted and applied to spec v1.1 (§6). The content follows them.

## 2. Method and what it does not prove

### 2.1 The checker

`dart run tool/balance/check_content.dart` validates the seven files against the JSON Schemas with a small JSON Schema 2020-12 interpreter written for the keywords our schemas use ($ref across files, oneOf/anyOf/allOf, if/then/else, not, contains/maxContains, unevaluatedProperties), then applies V-01..V-19 across files. Result: **0 errors, 0 warnings**; notes list each origin's start regions, the four leaf genes a biased origin cannot buy (V-08 info), the private-food limit (CR-03) and the `MIG_GAIN` worst case. Since review round 1 it also warns on the writer's length limits and a few terminology rules. Each rule family was checked to fire on a deliberately broken copy (a cycle, a trait gene with upkeep, a closed map, a wrong ability field, an empty Spanish text, a stage-first violation, a too-high `MIG_GAIN`, an instant event with a temporary effect).

**Not verified:** V-17's process rules (released ids never renamed; `TICKS_PER_EPOCH` and `EPOCHS_PER_ERA` never change without a major version), V-19 beyond `schemaVersion` = 1 (no loader exists), and filters using `occupied` / `occupiedByPlayer` (treated as matchable). The interpreter is not a full JSON Schema implementation; phase 5's `ContentValidator` and content test are the real gate.

### 2.2 The model

`tool/balance/` grew out of the spike's ecology (`tool/spike/ecology.dart`) and reads `assets/data/` directly, so tuning is editing JSON.

| In the model | Behind flags (`--all` = all three) | Not modelled |
|---|---|---|
| ENV-1..3 (schedules with jitter, local shifts), FOOD, DER (traits, modifiers, private food), COMP, GROW (with GROW-4's normal fed level), MIG with Windseed, GENE (buy, develop, reveal, drop, costs), EP, SOC (spec v1.1 hunger), STAGE, END records and score | Rivals and predation (RIV-1..3 on normal dials, OFFER-4, PRED); free-mutation offers (OFFER-1..3); deck events (EVT-2, EVT-4/5) | Cause tags and reports, snapshots, saves; bit-exact determinism and relabel fairness (plain doubles, storage order); offer time-to-live (offers are answered at once) |

The phase brief scoped the model to ecology, gene effects and the EP curve. I went further and added rivals, offers and deck events behind flags, because neither origin parity nor OI-21 could be judged without rivals, and an E3 decision count is incomplete without offers. Results are given for three configurations: **core** (no rivals, offers or deck events), **rivals**, and **full** (`--all`). The full configuration is the closest to the game, and also the roughest.

### 2.3 Policies (`tool/balance/policies.dart`)

| Policy | Behavior |
|---|---|
| Random | About every 12 s, buys a random affordable gene; never drops; answers offers by coin flip. A player tapping without reading. |
| Greedy | As soon as it can afford it, buys the gene that most raises its strength per need right now (the rival AI's measure, RIV-3); when none does, follows the stage checklist. Never drops; accepts every offer. Reads numbers, not ahead. |
| Competent | (1) Thermal levels for the climate its populations face now or are warned about, dropped when no longer needed; (2) Mobility if its average reach is under 80%; (3) Stone Sinew once a rival shares its regions; (4) the society path once population nears `P_COMPLEX`; (5) the build's first two genes; (6) once in Society, cohesion genes while cohesion is short, then Far Mind; (7) the rest of the build. When a society runs short of cohesion it lets fringe regions go (tolerates more stressed population before buying thermal levels). Accepts offers for genes it wants. Builds: **tall** (Slow Burn, Thrift Cells, Common Larder, Quiet Metabolism), **strong** (Strength line, Tempered Hide), **wide** (Mobility line, Trail Song, Cliff Grip). |
| Idle | Buys nothing (risk check only). |

**The competent script was written by the person who tuned the content**, so it fits the content well. That is the main reason competent results should be read as an upper bound for a good human. Policies act after the epoch-boundary steps in the same tick, one tick ahead of the spec's timing (README); the effect is negligible.

## 3. Ecology checks (`dart run tool/balance/main.dart scenarios`)

### 3.1 Carrying capacity

One plain species alone at equilibrium (closed forms of spec FOOD and GROW):

| Region | T | H | F | No genes, no stress | With the right thermal level | Plain, stress as is |
|---|---|---|---|---|---|---|
| Pale Crown | −2 | 1 | 2 | 49 | 43 | 0 (stress 2 is lethal) |
| Chill Drift | −1 | 0 | 4 | 132 | 122 | 102 |
| Folded Ridges | 0 | 2 | 4 | 66 | 66 | 66 (reach 50%) |
| Brimming Basin | 0 | 0 | 5 | 165 | 165 | 165 |
| Cinder Terraces | +1 | 1 | 3 | 74 | 69 | 57 |
| Glare Flats | 0 | 0 | 3 | 99 | 99 | 99 |
| Furnace Spires | +2 | 3 | 2 | 16 | 14 | 0 |

World total with the right thermal levels and Mobility 0: **577**. Batch peaks are 450–700 depending on genes, abilities and start. Equilibrium stock share x* = 0.177 (≥ 0.15, V-15); σ* = 0.733.

### 3.2 Thermal stress (Food 4, open, no genes)

| Stress | Fit | σ* | Population | Net growth at full food |
|---|---|---|---|---|
| 0 | 1.00 | 0.733 | 132 | +2.0%/tick |
| 1 | 0.75 | 0.945 | 102 (−23%) | +0.4%/tick |
| 2 | 0.50 | 1.200 | 0 | −1.25%/tick |

One step of stress is survivable but costly; two steps kill a population in roughly 3–4 epochs. That is the pressure behind every thermal decision, and why Water's twice-as-fast thermal genes matter. Tier-2 and tier-3 thermal genes now develop in 45 and 50 ticks, so a gene bought at a one-epoch warning is ready with time to spare (OI-18; review round 1).

### 3.3 What one more level does (mid-game species, U = 0.8, Food 4)

"Alone" = equilibrium population with no other species; "contested" = the competition index fit × reach × (1 + 0.25 × Strength) ÷ (upkeep × σ*), which decides who excludes whom (Tilman's R*, here in growth terms).

| Level | Context | Alone | Contested |
|---|---|---|---|
| Heat or Cold resistance | no stress | −4% | −4% |
| Heat or Cold resistance | removes stress 1 | +23% | +65% |
| Mobility | Terrain 2 (reach 50% → 75%) | +44% | +44% |
| Mobility | open ground | −4% | −4% |
| Efficiency (Slow Burn, births ×0.9) | any | +5% | +5% |
| Strength | any | −6% | +17% |
| Intelligence | open ground | −7% | −7% |
| Intelligence | Terrain 2 | 0% | 0% |
| Cooperation (Kin Bonds) | at capacity | +1% | +1% |
| Communication | before Society | −5% | −5% |
| Tempered Hide | stress 1 | +5% | +5% |
| Common Larder | at capacity | +2% | +2% |

Every gene has a context where it pays and one where it costs (pillar P1). Two were fixed from this table: Cooperation was −1% before `K_COOP` went 0.15 → 0.2 and its upkeep 0.10 → 0.08; Tempered Hide was −1% before `K_STRESS` went 0.005 → 0.01 (with `K_T` 0.3 → 0.25), its factor 0.6 → 0.5 and its upkeep 0.08 → 0.06. Stress-death modifiers stay weak by design: most of stress's harm is lost fit (births and weight), which no modifier key reaches (GENE-9).

### 3.4 Who holds a region (OI-21)

Competition index, Food 4; higher excludes lower where both can live.

| Species | Basin | Basin, Long Winter | Basin, Warm Pulse | Chill Drift | Cinder Terraces | Folded Ridges |
|---|---|---|---|---|---|---|
| Pale Drifters (base) | 9.9 | 9.9 | 5.7 | 9.9 | 5.7 | 7.8 |
| Cinder Stalkers (base, before prey food) | 9.9 | 5.7 | 9.9 | 5.7 | 9.9 | 7.8 |
| Player: society genes only | 9.0 | 5.0 | 5.0 | 5.0 | 4.4 | 5.6 |
| … + Efficiency 2 (tall) | 10.4 | 5.8 | 5.8 | 5.8 | 5.0 | 6.5 |
| … + Strength 2 (strong) | 11.8 | 6.5 | 6.5 | 6.5 | 5.7 | 7.3 |
| … + Mobility 2 (wide) | 8.2 | 4.6 | 4.6 | 4.6 | 4.6 | 8.2 |
| … + Efficiency 1 + Strength 1 | 11.4 | 6.3 | 6.3 | 6.3 | 5.5 | 7.1 |

(Player rows assume no thermal level; one level in the right direction brings the stressed columns back to the first column's value, minus 4%.)

No species takes every region: the hub goes to whoever invested (Strength or Efficiency), the fringes to whoever fits the climate, rugged ground to Mobility, and the climate schedule moves the fringes twice per era. The first rival design (lean, AI free to raise Strength and Efficiency) took every mild region from a society-building player: the competent policy went extinct in 69% of runs with rivals on (§7). Since CR-02 rivals enter on normal dials, so a local shift can no longer leave a rival without an entry region (fallbacks: 0).

### 3.5 Migration at rest and after a shock (static world, idle Water player)

- At rest (ticks 900–1,020): total movement **0.00**. Flows fade at rest.
- Basin cut to 20%: 41 → 178 (t+30) → 336 (t+60) → 218 → 184 → 172 (t+270): one overshoot, 3 reversals, then settled. The overshoot is the stock buffer refilling while the region was empty (spike dynamic a), not migration instability.
- `K_MIG` 0.2 → 0.15 (review round 1). `MIG_GAIN` worst case = **0.591** (stress 1, stress-death modifiers ×0.5, Mobility 3, Trail Song; `M_MIG_MAX` 1.25), under the 0.6 aim and the V-15 warning at 1. Unstressed at Mobility 3 it is lower.

### 3.6 Predation (per tick)

| Prey | Predator | Prey Strength | Kills | % of prey | Prey food, % of predator need | Prey σ* |
|---|---|---|---|---|---|---|
| 100 | 30 | 0 | 0.45 | 0.45% | 16% | 0.733 → 0.793 |
| 100 | 60 | 0 | 0.90 | 0.90% | 16% | → 0.853 |
| 100 | 60 | 1 | 0.72 | 0.72% | 13% | → 0.829 |
| 100 | 60 | 2 | 0.60 | 0.60% | 11% | → 0.813 |
| 40 | 60 | 0 | 0.51 | 1.29% | 9% | → 0.905 |

The predator costs a prey population 7–20% of its numbers and its competitive edge, and Strength 2 cuts kills by a third. Prey food covers 9–22% of the predator's need, so it is a hunter that still grazes. The first values (`K_PREY_FOOD` 2.5, `PRED_HALF` 40) made prey food cover 57% of its need: the Stalkers out-bred everything and saturated hunting made Strength nearly useless.

### 3.7 Private food stays bounded

A population with private-food share s settles where σ* = s + gathered share, so need scales with 1 / (σ* − s); at s ≥ σ* it would grow without limit. Since CR-03 the checker enforces it: every `shareOfNeed` must stay under σ*_min − 0.1. With today's content the lowest reachable σ* is **0.558** (Cooperation 2, Thrift Cells and Common Larder), so the limit is **0.458**; Rock Feeding's 0.4 leaves a margin of 0.158. **Phase 7: the checker now fails any tuning that crosses the limit.**

## 4. Batch results

200 seeds × 4 origins × 3 policies per configuration (2,400 runs, about 60 s each batch on a laptop). Competent uses the tall build; §4.2 compares builds. "ep" = median epoch the stage was reached, among runs that reached it.

### 4.1 E5: skill matters

| Configuration | Policy | Complex life | ep | Society | ep | Civilization | ep | Extinct | Peak | Score p50 |
|---|---|---|---|---|---|---|---|---|---|---|
| Core | random | 100% | 3.4 | 0% | – | 0% | – | 0% | 591 | 1,861 |
| Core | greedy | 100% | 3.5 | 81% | 21.3 | 0% | – | 0% | 547 | 3,355 |
| Core | competent | 100% | 3.5 | 100% | 9.9 | **98%** | 19.3 | 0% | 578 | 4,859 |
| Rivals | random | 100% | 3.4 | 0% | – | 0% | – | 0% | 583 | 1,860 |
| Rivals | greedy | 100% | 3.5 | 78% | 21.5 | 0% | – | 0% | 515 | 3,351 |
| Rivals | competent | 100% | 3.5 | 100% | 10.8 | **95%** | 20.8 | 0% | 556 | 4,856 |
| Full | random | 100% | 3.5 | 31% | 18.2 | **0.3%** | 22.3 | 0% | 576 | 1,863 |
| Full | greedy | 100% | 3.5 | 90% | 18.0 | 10% | 22.1 | 0% | 510 | 3,352 |
| Full | competent | 100% | 3.5 | 100% | 10.6 | **94%** | 19.9 | 0% | 559 | 4,856 |

Random never builds a society in core play: it never holds Intelligence 3, Cooperation and Communication together with the cohesion to use them. Offers hand it genes (31% Society in the full model), but it still almost never holds cohesion long enough to fill the knowledge bar. Greedy reaches Society late (it buys the checklist only when nothing else helps) and Civilization rarely. CR-01 cost greedy 4 points of Civilization (14% → 10%): cohesion now rewards keeping populations at their normal fed level, which greedy does not plan for.

### 4.2 E7: builds (competent, full model)

| Build | Air | Fire | Earth | Water | All | Society ep | Peak |
|---|---|---|---|---|---|---|---|
| Tall (Efficiency, Common Larder) | 94% | 98% | 90% | 95% | **94%** | 10.6 | 559 |
| Strong (Strength, Tempered Hide) | 83% | 98% | 74% | 84% | **85%** | 12.0 | 455 |
| Wide (Mobility, Trail Song) | 37% | 83% | 75% | 73% | **67%** | 12.0 | 559 |

Three distinct builds reach Civilization in most seeds; tall is the most reliable, strong trades population for safety against rivals, wide is the riskiest (spread costs cohesion) but holds rugged ground. The obvious pairings are not forced: "wide" is Air's worst path (37%), and "strong" is not Earth's best (74%, down from 83% before round 1).

### 4.3 E6: origins

Competent, tall build, Civilization rate:

| Configuration | Air | Fire | Earth | Water | Mean | Worst deviation |
|---|---|---|---|---|---|---|
| Core | 100% | 100% | 94% | 100% | 98.5 | Earth −4.5 |
| Rivals | 98% | 100% | 86% | 99% | 96 | **Earth −10** (at the edge) |
| Full | 94% | 98% | 90% | 95% | 94 | Fire +4, Earth −4 |
| Full, harder (`K_CIV` 1,400) | 71% | 93% | 65% | 68% | 74 | **Fire +19, Earth −9** |

Air by start region (full model, competent): Brimming Basin 94% (peak 544), Chill Drift 91% (peak 700, the highest of any start), Glare Flats 81% (peak 565). The batch picks the basin; every Air start is viable.

Per-origin timeline (full model, competent, means):

| Origin | EP by e8 | EP by e20 | P e8 | P e12 | P e20 | Society epoch | Share of society ticks with C ≥ C_MIN | Civilization |
|---|---|---|---|---|---|---|---|---|
| Air | 589 | 1,467 | 434 | 339 | 253 | 10.8 | 92% | 94% |
| Fire | 593 | 1,523 | 401 | 315 | 397 | 10.0 | 88% | 98% |
| Earth | 628 | 1,646 | 479 | 457 | 414 | 12.6 | 88% | 90% |
| Water | 555 | 1,380 | 349 | 283 | 235 | 10.6 | 95% | 95% |

EP income is close across origins (±9%). What separates them is timing: Earth reaches Society about 2 epochs later (its home reaches half its food until it buys Mobility), and Fire's population recovers late in the era (the Warm Pulse switches Heat Feeding on in five regions while it stresses everyone without Heat resistance).

### 4.4 E3: decision rhythm (full model)

Seconds at 1× from a purchase until some gene is affordable again (all seven GENE-4 conditions, development slots included), by third of the era:

| Policy | Third | p10 | p50 | p90 | 30–90 s | < 30 s | > 90 s | Median gap between purchases | Purchases |
|---|---|---|---|---|---|---|---|---|---|
| Competent | early | 2 | 30 | 49 | 54% | 46% | 0% | 45 | 8.0 |
| Competent | mid | 0 | 41 | 59 | 63% | 37% | 0% | 99 | 4.1 |
| Competent | late | 0 | 44 | 69 | 58% | 41% | 1% | 138 | 3.1 |
| Greedy + competent | early | 13 | 34 | 65 | 64% | 35% | 1% | 50 | 8.2 |
| Greedy + competent | mid | 0 | 49 | 121 | 54% | 24% | 22% | 110 | 3.6 |
| Greedy + competent | late | 0 | 56 | 134 | 49% | 30% | 21% | 180 | 2.4 |

Decisions per competent run: 25.7 (15.2 purchases, 3.5 drops, 7.1 offers), **one every 56 s**. Core configuration (no offers): one every 73 s.

Reading: the EP curve keeps a choice affordable within 30–70 s of the last one through the whole era; nothing is ever out of reach for long (competent p90 ≤ 69 s). The weak spots:

- **Late purchases are sparse** (median 138 s apart): late genes cost 2.5–3.5× base, and a competent player saves for Chorus and Far Mind. Offers (7 per era) and drops carry the late rhythm. Phase 7 lever: `K_COMPLEX` 0.15 → 0.12, or cheaper tier 4.
- **37–46% of waits are under 30 s**: cheap tier-1 genes stay affordable, so a player often has a choice at once. That is not a miss (a choice is available), but it means EP is not always binding; phase 7 can judge in playtests whether it feels like spam.
- E3 says "meaningful": the model counts any affordable eligible gene. Whether the cheapest one is meaningful at that moment is for the phase 3 fit preview and playtests.

The constants behind the curve: `EP_START` 25 (first gene at placement), `K_EP` 0.065 × √P, `K_HARSH` 0.3, `EP_COLONY` 10, `EP_STAGE` 40/60/40, `TIER_COST` 25/50/80/110, `K_COMPLEX` 0.15, `DEV_SLOTS` 2. A competent run earns about 1,500 EP.

### 4.5 Extinction risk (full model)

| Policy | Extinct | Lowest total population after epoch 4: p5 / p25 / p50 |
|---|---|---|
| Idle (buys nothing) | 2% | 16 / 65 / 107 |
| Random | 0% | 198 / 270 / 316 |

## 5. Targets at risk, and why

**Decided at G2 (Julia, 2026-12-05):** keep the v1.1 difficulty and tune it in phase 7 with playtests (§5.1–5.2, OI-38); keep survival gentle for now and decide on the §5.3 levers in phase 7 (OI-39).

### 5.1 E6 holds at a ceiling (main risk)

At v1 difficulty every origin reaches Civilization in 90–98% of competent runs, so ±10 holds, but partly because the rates are bunched near 100%. Raising `K_CIV` to 1,400 spreads them (Fire 93, Air 71, Water 68, Earth 65), and after review round 1 the spread is wider than before (Fire +19 instead of +15). With rivals but no offers or deck events, Earth already sits at −10. The structure behind it:

- **Fire** gains twice from climate: its Heat resistance bias means the hot regions need no early gene, and the Warm Pulse (epochs 17–21) both stresses its rivals and widens Heat Feeding to five regions just as the knowledge race ends. A symmetric map (Glare Flats made Mild: 2 cold, 3 mild, 2 hot) removed most of Fire's early lead; the late lead remains, and CR-01 made it count more, because a Fire society keeps its populations at their normal fed level through the Warm Pulse while the others go hungry.
- **Earth** starts slow: its home reaches half its food until Mobility, so Society comes about 2 epochs later. Rock Feeding 0.35 → 0.4 helped; going much higher is now capped by the checker (CR-03, limit 0.458).

Phase 7 levers, in order of preference: shorten or move the Warm Pulse (3 → 2 epochs, or epoch 18 → 20), so Fire's late window shrinks; Heat Feeding 0.2 → 0.15 (tested: small effect on its own); Folded Ridges Terrain 2 → 1 or a cheaper Rowing Cilia for Earth; then re-measure at both difficulties. **To verify in phase 7, with humans, at the difficulty Julia wants.**

### 5.2 Competent may be too strong a baseline

94% Civilization means a player who plays like the script almost always gets the top tier, and within that tier scores differ only by peak population (5 × √peak ≈ ±15 points). That keeps E5 safe but may make the leaderboard flat at the top. The script reacts to warnings within 3 ticks, never wastes EP, and was written alongside the content, so humans will do worse. If playtests show good players still at ~90%, raise difficulty (`K_CIV`, `C_MIN`, or the rivals' arrival window) and re-check §5.1, since harder settings expose the origin gap.

### 5.3 Extinction is rare

Random, greedy and the tall and strong competent builds never went extinct in any batch of this report; the wide build did in 1% (4% for Air: spread thin, it loses its core during the Long Winter), and an idle player in 2%. The species spreads to several regions by epoch 4 and the world always keeps a niche for it. The Extinct tier is reachable (DoD), but "keep it alive" carries little real danger. Tested and rejected: a harsher Long Winter (−2 for 3 epochs instead of −1 for 4). Measured before the parity pass (50 seeds), it caused no extra extinctions, cut competent Civilization from 91% to 79%, and widened Fire's lead, because Fire's home only turns Mild. Phase 7 options if playtests want more danger: a stronger Burning Hail (0.2 → 0.3 of every population), Blight hitting two regions, or the Stalkers' AI allowed one Strength level late.

### 5.4 Smaller watch items

- **The wide build is the weakest** (67%, and 37% for Air): spreading costs cohesion by design, and the model's deck has no disaster big enough for Trail Song's re-settling to pay. Watch in playtests whether wide feels like a trap.
- **Greedy reaches Civilization in 10%** of full-model runs, mostly through offers. Not a target, but it shows offers matter; `K_FREE` is a lever for both E3 and difficulty.
- **Random reaches Society in 31%** of full-model runs, also through offers.
- **Every drawback now bites from the start.** Easy prey (more predation losses) did nothing before the predator arrived at epoch 10 or later; it is replaced by Greedy cells (upkeep ×1.2 for three epochs).
- **Model fidelity.** Offers are answered instantly, policies see warnings only for events that warn, the start region is picked by a heuristic (§4.3 checks Air's three starts), and arithmetic is not the engine's. Phase 5's batch simulator replaces all of this.

## 6. Change requests

| CR | Rule | Problem found in balancing | Decision (team lead, 2026-12-05) | Content follow-up |
|---|---|---|---|---|
| CR-01 | SOC-2 | Cohesion's hunger was `1 − σ`, so a thriving society at capacity (σ* = 0.733) always showed 0.27 "hunger", and Cooperation and Common Larder raised it while raising cohesion. | **Accepted with a change:** GROW-4 defines each population's normal fed level σ* and `σref = min(1, σ*)`; SOC-2 counts only the shortfall below σref (spec v1.1). | `C_BASE` 0.5 → 0.38, `K_COH_HUNGER` 0.4 → 0.6; batches re-run (this report). |
| CR-02 | RIV-2, V-14 | Entry filters read effective dials, V-14 checked base dials; a local shift once left a rival with no entry region. | **Accepted with a change:** start rules and entry filters read each region's normal dials; V-14 is exact; the fallback is gone (spec v1.1). | Model reads normal dials; fallbacks 0 in every batch. |
| CR-03 | DER-7, V-15 | Private food proportional to need grows without limit if `shareOfNeed ≥ σ*`. | **Accepted:** V-15 error if any `shareOfNeed ≥ σ*_min − 0.1` (raised by the Game Systems Designer). | Checker enforces it; Rock Feeding 0.4 is under the 0.458 limit (§3.7). |

## 7. Tuning history (before → after)

Each step was measured with the batch (40 seeds while iterating, 200 for the final numbers).

| # | Problem seen | Change | Effect |
|---|---|---|---|
| 1 | Complex life at epoch 2, Civilization at epoch 11, EP piling up | Ecology clock ×0.5 (`K_BIRTH` 0.05 → 0.025, `K_NATURAL`, `K_STARVE`, `K_STRESS` scaled so σ* stays 0.733); `P_COMPLEX` 200 → 350; costs up (`TIER_COST` 20/35/55/80 → 25/50/80/110, `K_COMPLEX` 0.08 → 0.15, Thought Web ×1.4); `K_EP` 0.08 → 0.065 | Complex life ~epoch 3.5, Society ~10–12 |
| 2 | Civilization rare (8%): cohesion collapsed the moment a wide society formed | Rooted Kin moved to tier 3 (Complex life) so cohesion can be prepared; `C_BASE` 0.45 → 0.5, `K_COH_HUNGER` 0.5 → 0.4, `K_COH_SPREAD` 0.07 → 0.06, `C_START` 0.6 → 0.65; `K_KNOW` 0.03 → 0.016 with `K_CIV` 1,000 | Competent 89% without rivals |
| 3 | With rivals, competent extinct in 69%: lean rivals and a super-grazing predator took every mild region (OI-21) | Rival AIs may not raise Strength or Efficiency; each rival carries Intelligence 1; `K_PREY_FOOD` 2.5 → 1.5, `K_PRED` 0.04 → 0.03, `PRED_HALF` 40 → 100, `K_DEF` 0.4 → 0.5; entry filters robust to shifts | No extinctions; competent 66% → 86% |
| 4 | Fire 100% vs others ~60%; harsh EP doubled early income on broken ground | `K_HARSH` 0.6 → 0.3; Heat Feeding 0.3 → 0.2; Cinder Terraces Food 4 → 3; Chill Drift Food 3 → 4; `K_CIV` 1,200 → 1,000 (Civilization was decided in the last epoch) | Origins 75–95% |
| 5 | Cooperation and Tempered Hide net negative (§3.3) | `K_COOP` 0.15 → 0.2, Cooperation upkeep 0.10 → 0.08; `K_STRESS` 0.005 → 0.01, `K_T` 0.3 → 0.25; Tempered Hide ×0.5, upkeep 0.06 | Both positive in their context |
| 6 | Fire still led (three hot regions; the Long Winter never reached its home); Earth trailed | Glare Flats Hot → Mild (symmetric map); Air may start in the basin; Rock Feeding 0.35 → 0.4 | Origins 92–99% |
| 7 | Extinction never happened | Tested Long Winter −2 for 3 epochs | Rejected (§5.3); kept −1 for 4 |
| 8 | Review round 1 (Game Systems Designer and writer) | Spec v1.1 (CR-01, CR-02, CR-03): `C_BASE` 0.5 → 0.38, `K_COH_HUNGER` 0.4 → 0.6; `K_MIG` 0.2 → 0.15 (`MIG_GAIN` worst case 0.79 → 0.591); tier-2/3 thermal genes 60 → 45/50 ticks; Easy prey → Greedy cells; Burning Hail (was Skyfall) `minEpoch` 16 → 17; Eruption only on occupied regions; renamed ids (glacier_core, rowing_cilia, echo_loops, burning_hail, heavy_gene, slow_births) | Competent 95% → 94%, greedy 14% → 10%; origins 90–98%; harder spread Fire +15 → +19 |

## 8. Reproduce

*Phase 7 deleted `tool/balance/` (this report's model) after comparing it once with the real engine; the commands below work from the git history before that. The real engine's batch is `dart run tool/simulate.dart` (`04c-balance-report-v2.md`).*

```
dart run tool/balance/check_content.dart
dart run tool/balance/main.dart scenarios
dart run tool/balance/main.dart batch  --seeds 200 --build tall            # core
dart run tool/balance/main.dart batch  --seeds 200 --rivals --build tall   # rivals
dart run tool/balance/main.dart batch  --seeds 200 --all --build tall      # full
dart run tool/balance/main.dart builds --seeds 200 --all
dart run tool/balance/main.dart diag   --seeds 200 --all --build tall
dart run tool/balance/main.dart risk   --seeds 200 --all
dart run tool/balance/main.dart batch  --seeds 200 --all --build tall --policy competent --set kCiv=1400
dart run tool/balance/main.dart batch  --seeds 200 --all --build tall --policy competent --origin air --start chill_drift
```

Same seeds give the same results on the same machine; the model makes no cross-platform promise.

## 9. Texts that contain tunable numbers (OI-37)

The writer removed numbers from good when / bad when, but these texts still state values that live in the data. **Every tuning pass (phase 7) checks each one against the data and fixes the text in both languages.** All match the data as of v1.1.

| File | Id, field | Number in the text | Data it must match |
|---|---|---|---|
| origins.json | windseed, description | "40% of the normal rate" | `sporeRate` 0.4 |
| origins.json | heat_feeding, description | "20% of the food you need"; "Hot or Scorching" | `shareOfNeed` 0.2; `min` 1 on temperature |
| origins.json | rock_feeding, description | "40% of the food you need"; "Rugged or Extreme" | `shareOfNeed` 0.4; `min` 2 on terrain |
| origins.json | fluid_shape, description | "twice as fast" | `percent` 50 |
| balance.json | heavy_gene, description | "double upkeep" | `factor` 1.0 surcharge |
| balance.json | slow_births, description | "20% fewer births for three epochs" | `factor` 0.8, `epochs` 3 |
| balance.json | brittle_phase, description | "50% more for three epochs" | `factor` 1.5, `epochs` 3 |
| balance.json | lean_phase, description | "30% more for three epochs" | `factor` 1.3, `epochs` 3 |
| balance.json | mutation_toll, description | "loses 15% at once" | `fraction` 0.15 |
| balance.json | greedy_cells, description | "20% more food for three epochs" | `factor` 1.2, `epochs` 3 |
| events.json | long_winter, description and warning | "one step … for four epochs" | `delta` −1, `durationEpochs` 4 |
| events.json | warm_pulse, description and warning | "one step … for three epochs" | `delta` +1, `durationEpochs` 3 |
| events.json | great_flood, description and warning | "for four epochs" | `durationEpochs` 4 |
| events.json | drought, description and warning | "two steps for two epochs" | `delta` −2, `durationEpochs` 2 |
| events.json | mineral_bloom, description | "two steps for two epochs" | `delta` +2, `durationEpochs` 2 |
| events.json | eruption, description and warning | "a quarter of each population"; "most food"; "for an epoch … one step hotter" | `fraction` 0.25; `stock_fraction` 0.3; `durationEpochs` 1, `delta` +1 |
| events.json | blight, description | "for one epoch" | `durationEpochs` 1 |
| events.json | uplift, description and warning | "Terrain … one step, for good" | `delta` +1, `permanent` true |
| events.json | burning_hail, description | "loses a fifth"; "half its food" | `fraction` 0.2; `stock_fraction` 0.5 |
| traits.json | heat_resistance, cold_resistance, descriptions | "each level cancels one step" | spec DER (rule, not data: changes only with a CR) |
| world.json | brimming_basin, description | "Five routes meet here" | routes in `world.json` touching the basin |
