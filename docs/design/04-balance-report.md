---
type: design
document: D2.3 balance report v1
status: draft (for review with 03-content-catalogue.md)
owner: Game Content Designer
date: 2026-12-05
inputs:
  - assets/data/*.json (contentVersion 0.1.0, commit of this report)
  - docs/design/01-systems-spec.md, schemas/ (V-01..V-19), 01a-spike-report.md
  - docs/GAME_PLAN.md §4.3 (E3, E5, E6, E7; E2 and E4 noted)
  - tool/balance/ (model, policies, checker); runs: 200 seeds × 4 origins × 3 policies per configuration
---

# Evolution Inc. — Balance report v1

**Every result here comes from a throwaway model, not the engine.** Phase 5 builds `lib/sim/` and `tool/simulate.dart`; phase 7 re-measures every target there and with playtests. Read the numbers as "the content is in the right region and these are its risks", not as proof. **E5, E6 and E7 are estimates, to verify in phase 7.**

## 1. Summary

| Target | Plan §4.3 | Result in the model (200 seeds per origin and policy) | Verdict |
|---|---|---|---|
| **E3** decision rhythm | An affordable, meaningful choice every 30–90 s | After each purchase a gene is affordable again in a median of 30 s (early), 41 s (mid), 44 s (late); 90th percentile 49–69 s. One decision (buy, drop or offer) every **56 s** on average. | **Met in the model** for the competent policy. Two weak spots (§4.4): purchases thin out late (median gap 138 s between buys; offers and drops fill in), and 40–47% of waits are under 30 s. |
| **E5** skill matters | Competent ≥ 50% Civilization; random ≤ 10% | Competent **95%**; random **0.3%** (2 of 800 runs); greedy 14% | **Estimate: met with margin.** To verify in phase 7. Risk: competent sits near a ceiling (§5.2). |
| **E6** no origin stronger | Civilization rate per origin within ±10 points of the mean (competent) | Air 94, Fire 99, Earth 92, Water 95 (mean 95; spread −3..+4) | **Estimate: met at v1 difficulty.** At a harder setting (K_CIV 1,400) the origins separate: Fire 93, Water 78, Air 72, Earth 67 (Fire +15, Earth −11). **Main risk of this report** (§5.1). To verify in phase 7. |
| **E7** no single winning build | ≥ 2 distinct builds reach Civilization | Tall (Efficiency) **95%**, strong (Strength) **88%**, wide (Mobility) **69%** | **Estimate: met.** All three scripted builds reach Civilization in most seeds. To verify in phase 7 with real gene-set clustering. |
| E2 era length | Median 20–30 min at 1× | Fixed at 24 min (1,440 ticks × 1 s) plus paused decision time | Met by construction; playtests measure the paused time. |
| E4 first runs reach Complex life | ≥ 70% | Every policy, including random, reaches it in 100% of seeds, at epoch 3.4–3.5 | Indicative only (E4 is a playtest target). |
| Extinction (not a plan target) | Every outcome tier reachable (DoD) | Idle player 2% extinct; wide build 1% (Air 3%); random, greedy and the tall and strong builds 0% | **Weak** (§5.3): the Extinct tier is reachable, but almost only through neglect. |

Change requests opened: **CR-01** (cohesion's hunger term), **CR-02** (rival entry filters vs V-14). Neither blocks content. See §6.

## 2. Method and what it does not prove

### 2.1 The checker

`dart run tool/balance/check_content.dart` validates the seven files against the JSON Schemas with a small JSON Schema 2020-12 interpreter written for the keywords our schemas use ($ref across files, oneOf/anyOf/allOf, if/then/else, not, contains/maxContains, unevaluatedProperties), then applies V-01..V-19 across files. Result: **0 errors, 0 warnings**; notes list each origin's start regions and the four leaf genes a biased origin cannot buy (V-08 info). Each rule family was checked to fire on a deliberately broken copy (a cycle, a trait gene with upkeep, a closed map, a wrong ability field, an empty Spanish text, a stage-first violation, a too-high `MIG_GAIN`, an instant event with a temporary effect).

**Not verified:** V-17's process rules (released ids never renamed; `TICKS_PER_EPOCH` and `EPOCHS_PER_ERA` never change without a major version), V-19 beyond `schemaVersion` = 1 (no loader exists), and filters using `occupied` / `occupiedByPlayer` (treated as matchable). The interpreter is not a full JSON Schema implementation; phase 5's `ContentValidator` and content test are the real gate.

### 2.2 The model

`tool/balance/` grew out of the spike's ecology (`tool/spike/ecology.dart`) and reads `assets/data/` directly, so tuning is editing JSON.

| In the model | Behind flags (`--all` = all three) | Not modelled |
|---|---|---|
| ENV-1..3 (schedules with jitter, local shifts), FOOD, DER (traits, modifiers, private food), COMP, GROW, MIG with Windseed, GENE (buy, develop, reveal, drop, costs), EP, SOC, STAGE, END records and score | Rivals and predation (RIV-1..3, OFFER-4, PRED); free-mutation offers (OFFER-1..3); deck events (EVT-2, EVT-4/5) | Cause tags and reports, snapshots, saves; bit-exact determinism and relabel fairness (plain doubles, storage order); offer time-to-live (offers are answered at once) |

The phase brief scoped the model to ecology, gene effects and the EP curve. I went further and added rivals, offers and deck events behind flags, because neither origin parity nor OI-21 could be judged without rivals, and an E3 decision count is incomplete without offers. Results are given for three configurations: **core** (no rivals, offers or deck events), **rivals**, and **full** (`--all`). The full configuration is the closest to the game, and also the roughest.

### 2.3 Policies (`tool/balance/policies.dart`)

| Policy | Behavior |
|---|---|
| Random | About every 12 s, buys a random affordable gene; never drops; answers offers by coin flip. A player tapping without reading. |
| Greedy | As soon as it can afford it, buys the gene that most raises its strength per need right now (the rival AI's measure, RIV-3); when none does, follows the stage checklist. Never drops; accepts every offer. Reads numbers, not ahead. |
| Competent | (1) Thermal levels for the climate its populations face now or are warned about, dropped when no longer needed; (2) Mobility if its average reach is under 80%; (3) Stone Sinew once a rival shares its regions; (4) the society path once population nears `P_COMPLEX`; (5) the build's first two genes; (6) once in Society, cohesion genes while cohesion is short, then Far Mind; (7) the rest of the build. When a society runs short of cohesion it lets fringe regions go (tolerates more stressed population before buying thermal levels). Accepts offers for genes it wants. Builds: **tall** (Slow Burn, Thrift Cells, Common Larder, Quiet Metabolism), **strong** (Strength line, Tempered Hide), **wide** (Mobility line, Trail Song, Cliff Grip). |
| Idle | Buys nothing (risk check only). |

**The competent script was written by the person who tuned the content**, so it fits the content well. That is the main reason competent results should be read as an upper bound for a good human.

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

World total with the right thermal levels and Mobility 0: **577**. Batch peaks are 440–630 depending on genes and abilities. Equilibrium stock share x* = 0.177 (≥ 0.15, V-15); σ* = 0.733.

### 3.2 Thermal stress (Food 4, open, no genes)

| Stress | Fit | σ* | Population | Net growth at full food |
|---|---|---|---|---|
| 0 | 1.00 | 0.733 | 132 | +2.0%/tick |
| 1 | 0.75 | 0.945 | 102 (−23%) | +0.4%/tick |
| 2 | 0.50 | 1.200 | 0 | −1.25%/tick |

One step of stress is survivable but costly; two steps kill a population in roughly 3–4 epochs. That is the pressure behind every thermal decision, and why Water's twice-as-fast thermal genes matter.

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

No species takes every region: the hub goes to whoever invested (Strength or Efficiency), the fringes to whoever fits the climate, rugged ground to Mobility, and the climate schedule moves the fringes twice per era. The first rival design (lean, AI free to raise Strength and Efficiency) took every mild region from a society-building player: the competent policy went extinct in 69% of runs with rivals on (§7).

### 3.5 Migration at rest and after a shock (static world, idle Water player)

- At rest (ticks 900–1,020): total movement **0.00**. Flows fade at rest.
- Basin cut to 20%: 43 → 196 (t+30) → 306 (t+60) → 207 → 180 → 172 (t+270): one overshoot, 3 reversals, then settled. The overshoot is the stock buffer refilling while the region was empty (spike dynamic a), not migration instability.
- `MIG_GAIN` = **0.557** at Mobility 3 with Trail Song (`M_MIG_MAX` 1.25), under the 0.6 aim (V-15).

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

A population with private-food share s settles where σ* = s + gathered share, so need scales with 1 / (σ* − s); at s ≥ σ* it would grow without limit. Rock Feeding's 0.4 against the lowest reachable σ* (0.58, Cooperation 2 + Common Larder) leaves a margin of 0.18. **Phase 7: do not raise `shareOfNeed` past about 0.45 without re-running this check.**

## 4. Batch results

200 seeds × 4 origins × 3 policies per configuration (2,400 runs, 50–75 s each on a laptop). Competent uses the tall build; §4.2 compares builds. "ep" = median epoch the stage was reached, among runs that reached it.

### 4.1 E5: skill matters

| Configuration | Policy | Complex life | ep | Society | ep | Civilization | ep | Extinct | Peak | Score p50 |
|---|---|---|---|---|---|---|---|---|---|---|
| Core | random | 100% | 3.4 | 0% | – | 0% | – | 0% | 594 | 1,861 |
| Core | greedy | 100% | 3.4 | 79% | 21.3 | 0% | – | 0% | 547 | 3,355 |
| Core | competent | 100% | 3.5 | 100% | 9.9 | **99%** | 19.0 | 0% | 580 | 4,859 |
| Rivals | random | 100% | 3.4 | 0% | – | 0% | – | 0% | 588 | 1,861 |
| Rivals | greedy | 100% | 3.4 | 76% | 21.5 | 0% | – | 0% | 516 | 3,351 |
| Rivals | competent | 100% | 3.5 | 100% | 10.8 | **96%** | 20.5 | 0% | 561 | 4,858 |
| Full | random | 100% | 3.4 | 30% | 19.2 | **0.3%** | 21.3 | 0% | 585 | 1,864 |
| Full | greedy | 100% | 3.5 | 91% | 17.8 | 14% | 22.1 | 0% | 517 | 3,353 |
| Full | competent | 100% | 3.5 | 100% | 10.7 | **95%** | 19.7 | 0% | 566 | 4,857 |

Random never builds a society in core play: it never holds Intelligence 3, Cooperation and Communication together with the cohesion to use them. Offers hand it genes (30% Society in the full model), but it still almost never holds cohesion long enough to fill the knowledge bar. Greedy reaches Society late (it buys the checklist only when nothing else helps) and Civilization rarely.

### 4.2 E7: builds (competent, full model)

| Build | Air | Fire | Earth | Water | All | Society ep | Peak |
|---|---|---|---|---|---|---|---|
| Tall (Efficiency, Common Larder) | 94% | 99% | 92% | 95% | **95%** | 10.7 | 566 |
| Strong (Strength, Tempered Hide) | 86% | 98% | 83% | 87% | **88%** | 12.0 | 462 |
| Wide (Mobility, Trail Song) | 39% | 84% | 81% | 74% | **69%** | 12.2 | 566 |

Three distinct builds reach Civilization in most seeds; tall is the most reliable, strong trades population for safety against rivals, wide is the riskiest (spread costs cohesion) but holds rugged ground. The obvious pairings are not forced: "wide" is Air's worst path (39%), and "strong" is not Earth's best.

### 4.3 E6: origins

Competent, tall build, Civilization rate:

| Configuration | Air | Fire | Earth | Water | Mean | Worst deviation |
|---|---|---|---|---|---|---|
| Core | 100% | 100% | 96% | 100% | 99 | Earth −3 |
| Rivals | 97% | 100% | 88% | 98% | 96 | Earth −8 |
| Full | 94% | 99% | 92% | 95% | 95 | Fire +4, Earth −3 |
| Full, harder (`K_CIV` 1,400) | 72% | 93% | 67% | 78% | 78 | **Fire +15, Earth −11** |

Air by start region (full model, competent): Brimming Basin 94% (peak 551), Chill Drift 89% (peak 702, the highest of any start), Glare Flats 85% (peak 573). The batch picks the basin; every Air start is viable.

Per-origin timeline (full model, competent, means):

| Origin | EP by e8 | EP by e20 | P e8 | P e12 | P e20 | Society epoch | Share of society ticks with C ≥ C_MIN | Civilization |
|---|---|---|---|---|---|---|---|---|
| Air | 594 | 1,478 | 437 | 348 | 256 | 11.0 | 94% | 94% |
| Fire | 597 | 1,530 | 404 | 317 | 401 | 10.1 | 90% | 99% |
| Earth | 632 | 1,657 | 486 | 458 | 424 | 12.7 | 92% | 92% |
| Water | 558 | 1,384 | 352 | 284 | 241 | 10.4 | 97% | 95% |

EP income is close across origins (±9%). What separates them is timing: Earth reaches Society about 2 epochs later (its home reaches half its food until it buys Mobility), and Fire's population recovers late in the era (the Warm Pulse switches Heat Feeding on in five regions while it stresses everyone without Heat resistance).

### 4.4 E3: decision rhythm (full model)

Seconds at 1× from a purchase until some gene is affordable again (all seven GENE-4 conditions, development slots included), by third of the era:

| Policy | Third | p10 | p50 | p90 | 30–90 s | < 30 s | > 90 s | Median gap between purchases | Purchases |
|---|---|---|---|---|---|---|---|---|---|
| Competent | early | 5 | 30 | 49 | 53% | 47% | 0% | 45 | 8.0 |
| Competent | mid | 0 | 41 | 58 | 63% | 36% | 1% | 99 | 4.1 |
| Competent | late | 0 | 44 | 69 | 59% | 40% | 1% | 138 | 3.1 |
| Greedy + competent | early | 14 | 34 | 65 | 63% | 36% | 1% | 50 | 8.2 |
| Greedy + competent | mid | 0 | 49 | 120 | 54% | 24% | 23% | 110 | 3.6 |
| Greedy + competent | late | 0 | 55 | 133 | 49% | 30% | 20% | 179 | 2.4 |

Decisions per competent run: 25.8 (15.2 purchases, 3.5 drops, 7.1 offers), **one every 56 s**. Core configuration (no offers): one every 72 s.

Reading: the EP curve keeps a choice affordable within 30–70 s of the last one through the whole era; nothing is ever out of reach for long (competent p90 ≤ 69 s). The weak spots:

- **Late purchases are sparse** (median 138 s apart): late genes cost 2.5–3.5× base, and a competent player saves for Chorus and Far Mind. Offers (7 per era) and drops carry the late rhythm. Phase 7 lever: `K_COMPLEX` 0.15 → 0.12, or cheaper tier 4.
- **About 40% of waits are under 30 s**: cheap tier-1 genes stay affordable, so a player often has a choice at once. That is not a miss (a choice is available), but it means EP is not always binding; phase 7 can judge in playtests whether it feels like spam.
- E3 says "meaningful": the model counts any affordable eligible gene. Whether the cheapest one is meaningful at that moment is for the phase 3 fit preview and playtests.

The constants behind the curve: `EP_START` 25 (first gene at placement), `K_EP` 0.065 × √P, `K_HARSH` 0.3, `EP_COLONY` 10, `EP_STAGE` 40/60/40, `TIER_COST` 25/50/80/110, `K_COMPLEX` 0.15, `DEV_SLOTS` 2. A competent run earns about 1,500 EP.

### 4.5 Extinction risk (full model)

| Policy | Extinct | Lowest total population after epoch 4: p5 / p25 / p50 |
|---|---|---|
| Idle (buys nothing) | 2% | 13 / 62 / 107 |
| Random | 0% | 203 / 278 / 323 |

## 5. Targets at risk, and why

### 5.1 E6 holds at a ceiling (main risk)

At v1 difficulty every origin reaches Civilization in 92–99% of competent runs, so ±10 holds easily, but partly because the rates are bunched near 100%. Raising `K_CIV` to 1,400 spreads them (Fire 93, Water 78, Air 72, Earth 67). The structure behind it:

- **Fire** gains twice from climate: its Heat resistance bias means the hot regions need no early gene, and the Warm Pulse (epochs 17–21) both stresses its rivals and widens Heat Feeding to five regions just as the knowledge race ends. A symmetric map (Glare Flats made Mild: 2 cold, 3 mild, 2 hot) removed most of Fire's early lead; the late lead remains.
- **Earth** starts slow: its home reaches half its food until Mobility, so Society comes about 2 epochs later. Rock Feeding 0.35 → 0.4 helped; going much higher risks unbounded growth (§3.7).

Phase 7 levers, in order of preference: shorten or move the Warm Pulse (3 → 2 epochs, or epoch 18 → 20), so Fire's late window shrinks; Heat Feeding 0.2 → 0.15 (tested: small effect on its own); Folded Ridges Terrain 2 → 1 or a cheaper Drift Cilia for Earth; then re-measure at both difficulties. **To verify in phase 7, with humans, at the difficulty Julia wants.**

### 5.2 Competent may be too strong a baseline

95% Civilization means a player who plays like the script almost always gets the top tier, and within that tier scores differ only by peak population (5 × √peak ≈ ±15 points). That keeps E5 safe but may make the leaderboard flat at the top. The script reacts to warnings within 3 ticks, never wastes EP, and was written alongside the content, so humans will do worse. If playtests show good players still at ~90%, raise difficulty (`K_CIV`, `C_MIN`, or the rivals' arrival window) and re-check §5.1, since harder settings expose the origin gap.

### 5.3 Extinction is rare

Random, greedy and the tall and strong competent builds never went extinct in any batch of this report; the wide build did in 1% (3% for Air: spread thin, it loses its core during the Long Winter), and an idle player in 2%. The species spreads to several regions by epoch 4 and the world always keeps a niche for it. The Extinct tier is reachable (DoD), but "keep it alive" carries little real danger. Tested and rejected: a harsher Long Winter (−2 for 3 epochs instead of −1 for 4). Measured before the parity pass (50 seeds), it caused no extra extinctions, cut competent Civilization from 91% to 79%, and widened Fire's lead, because Fire's home only turns Mild. Phase 7 options if playtests want more danger: a stronger Skyfall (0.2 → 0.3 of every population), Blight hitting two regions, or the Stalkers' AI allowed one Strength level late.

### 5.4 Smaller watch items

- **The wide build is the weakest** (69%, and 39% for Air): spreading costs cohesion by design, and the model's deck has no disaster big enough for Trail Song's re-settling to pay. Watch in playtests whether wide feels like a trap.
- **Greedy reaches Civilization in 14%** of full-model runs, mostly through offers. Not a target, but it shows offers matter; `K_FREE` is a lever for both E3 and difficulty.
- **Random reaches Society in 30%** of full-model runs, also through offers.
- **Model fidelity.** Offers are answered instantly, policies see warnings only for events that warn, the start region is picked by a heuristic (§4.3 checks Air's three starts), and arithmetic is not the engine's. Phase 5's batch simulator replaces all of this.

## 6. Change requests opened

| CR | Rule | Problem found in balancing | Recommendation | Blocking? |
|---|---|---|---|---|
| CR-01 | SOC-2 | Cohesion's hunger is `1 − σ`, but every population at capacity sits at σ* = 0.733, so a thriving society always shows 0.27 "hunger"; Cooperation and Common Larder lower σ* (to 0.58) and so raise that hunger while raising cohesion. | Measure the shortfall below σ*: `max(0, σ* − σ) / σ*` (the fed band of OI-11). Content would then lower `C_BASE` by about 0.1. | No: `C_BASE` 0.5 and `K_COH_HUNGER` 0.4 compensate. |
| CR-02 | RIV-2, V-14 | Entry filters read effective dials, V-14 checks base dials; a shift left `temperature ≤ −2` matching nothing, and RIV-2 says that "cannot happen with valid content". | V-14 checks every dial value a region can reach, or RIV-2 keeps the fallback as normal behavior. | No: both entry filters now survive any shift. |

## 7. Tuning history (before → after)

Each step was measured with the batch (40 seeds while iterating, 200 for the final numbers).

| # | Problem seen | Change | Effect |
|---|---|---|---|
| 1 | Complex life at epoch 2, Civilization at epoch 11, EP piling up | Ecology clock ×0.5 (`K_BIRTH` 0.05 → 0.025, `K_NATURAL`, `K_STARVE`, `K_STRESS` scaled so σ* stays 0.733); `P_COMPLEX` 200 → 350; costs up (`TIER_COST` 20/35/55/80 → 25/50/80/110, `K_COMPLEX` 0.08 → 0.15, Thought Web ×1.4); `K_EP` 0.08 → 0.065 | Complex life ~epoch 3.5, Society ~10–12 |
| 2 | Civilization rare (8%): cohesion collapsed the moment a wide society formed | Rooted Kin moved to tier 3 (Complex life) so cohesion can be prepared; `C_BASE` 0.45 → 0.5, `K_COH_HUNGER` 0.5 → 0.4, `K_COH_SPREAD` 0.07 → 0.06, `C_START` 0.6 → 0.65; `K_KNOW` 0.03 → 0.016 with `K_CIV` 1,000 | Competent 89% without rivals |
| 3 | With rivals, competent extinct in 69%: lean rivals and a super-grazing predator took every mild region (OI-21) | Rival AIs may not raise Strength or Efficiency; each rival carries Intelligence 1; `K_PREY_FOOD` 2.5 → 1.5, `K_PRED` 0.04 → 0.03, `PRED_HALF` 40 → 100, `K_DEF` 0.4 → 0.5; entry filters robust to shifts | No extinctions; competent 66% → 86% |
| 4 | Fire 100% vs others ~60%; harsh EP doubled early income on broken ground | `K_HARSH` 0.6 → 0.3; Heat Feeding 0.3 → 0.2; Cinder Terraces Food 4 → 3; Chill Drift Food 3 → 4; `K_CIV` 1,200 → 1,000 (Civilization was decided in the last epoch) | Origins 75–95% |
| 5 | Cooperation and Tempered Hide net negative (§3.3) | `K_COOP` 0.15 → 0.2, Cooperation upkeep 0.10 → 0.08; `K_STRESS` 0.005 → 0.01, `K_T` 0.3 → 0.25; Tempered Hide ×0.5, upkeep 0.06 | Both positive in their context |
| 6 | Fire still led (three hot regions; the Long Winter never reached its home); Earth trailed | Glare Flats Hot → Mild (symmetric map); Air may start in the basin; Rock Feeding 0.35 → 0.4 | Origins 92–99% (§4.3) |
| 7 | Extinction never happened | Tested Long Winter −2 for 3 epochs | Rejected (§5.3); kept −1 for 4 |

## 8. Reproduce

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
```

Same seeds give the same results on the same machine; the model makes no cross-platform promise.
