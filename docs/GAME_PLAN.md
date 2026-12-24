---
type: game-plan
project: Evolution Inc
status: core (G0), systems (G1), content (G2) and UX/UI (G3) approved; feature specs written (G4), 2026-12-05; headless engine built (G5), 2026-12-06 — phase 6 next
version: 0.2
updated: 2026-12-06
owner: Team lead (main session)
approver: Julia (founder / product owner)
---

# Evolution Inc. — Mobile MVP Game Plan ("ship-project")

This plan runs the Mos `ship-feature` workflow **at project level**. It does four things:

1. Reduces the design wiki (`wiki/docs/`) to the **small mobile core Julia approved on 2026-12-05** (§2).
2. Defines the **parameters** that decide how the player's species evolves, how the environment changes, and how everything interacts (§3).
3. Fixes the **MVP scope** and measurable experience targets (§4).
4. Lays out the **phases**: who (which agent) does each one, its goal, inputs, deliverables, reviews and gates, plus the final deliverable and its Definition of Done (§7–§10).

> **How agents use this file.** Every phase brief points here. §2–§6 say *what* we build; §7–§9 say *how*; find your phase in §8. The wiki is background knowledge; this plan and the documents under `docs/design/` are what you build from. Where they disagree, this plan wins for the MVP, and the difference is logged in the wiki's decision log.

---

## Table of contents

1. [What we are building](#1-what-we-are-building)
2. [The approved core](#2-the-approved-core)
3. [Parameters: evolution, environment, interactions](#3-parameters-evolution-environment-interactions)
4. [MVP scope and experience targets](#4-mvp-scope-and-experience-targets)
5. [Decisions](#5-decisions)
6. [Software architecture baseline](#6-software-architecture-baseline)
7. [The team and the ship-project workflow](#7-the-team-and-the-ship-project-workflow)
8. [Phases](#8-phases)
9. [Flow, dependencies and parallel tracks](#9-flow-dependencies-and-parallel-tracks)
10. [Final deliverable and Definition of Done](#10-final-deliverable-and-definition-of-done)
11. [Risks and mitigations](#11-risks-and-mitigations)
12. [Appendix A — Agent briefs](#appendix-a--agent-briefs)
13. [Appendix B — Traceability to the wiki's confirmed decisions](#appendix-b--traceability-to-wiki-c01c25)
14. [Appendix C — Glossary](#appendix-c--glossary)

---

## 1. What we are building

### 1.1 Pitch

> Seed one species on an empty world of 7 regions, buy it genes, and keep it alive through climate shifts, rivals and disasters until it becomes a civilization, in one era of about 20 minutes.

A **GUI-first simulation** for phones. The world is a **simple schematic map** (rounded regions, as in the founder's sketch `D1`); populations are circles that grow, shrink and spread. You play through panels, cards and gene trees. You never control the organisms or the world directly: **you shape genes, and nature decides.**

### 1.2 Design pillars

| # | Pillar | In practice | Test |
|---|---|---|---|
| P1 | **Context decides** | Every gene level costs food upkeep and helps only in some conditions. A climate shift can turn an asset into a burden. | Every gene in the catalogue has a "good when" and a "bad when". |
| P2 | **Every change has a why** | Every population change carries its causes ("−30%: cold + hunger"). | 4 of 5 playtesters can explain why their run ended. |
| P3 | **Nature is autonomous** | The player picks an origin and a start region, buys and drops genes, and answers free-mutation offers. Movement, growth, climate and rivals run on their own. | No player command changes the world (C09). |
| P4 | **Short, complete eras** | A whole evolutionary story fits in one run, playable in 5-minute sittings with autosave. | Median era is 20–30 minutes at 1×. |

### 1.3 From the wiki's vision to the approved core

The core keeps the wiki's **causal loop**: conditions → fit and food → growth or decline → more population → more competition → less food (`wiki/docs/04-simulation/environmental-interactions.md`). Everything else is cut down to what a phone screen and a small team can carry.

| Wiki concept | Approved core | Later (kept, not removed) |
|---|---|---|
| Individual organisms with traits | **Populations per region** sharing **one gene set** | Individual simulation; regional divergence |
| Continuous geography, continents | **7 regions** linked by routes that can open or close | Larger or generated worlds |
| Climate and tectonic physics | **3 dials per region**, global climate shifts, an event deck | Plate simulation; sea level and land vs. water |
| Many resources, excretion, food webs | **One food stock per region** | Specialized resources, food webs |
| Large mutation catalogue, element × form skills | **~25 genes in 3 trees** + one ability per origin | Element × form skills (P17) |
| Several reproduction strategies | **One simple growth rule** (no reproduction modes) | Reproduction modes, sexual selection |
| Species recognition | **One player species**; "Complex life" stage uses the minimum-population idea (C25) | Speciation |
| Other organisms | **2 AI rival species**, one of them a predator | Ecosystems, symbiosis |
| Grouping, culture | **Cooperation and Communication genes**; society = cohesion + knowledge bar | Culture sliders, innovations, dark ages |
| Civilization | Knowledge bar full while the society holds together | Rival civilizations, wars |
| Needs: energy, reproduction, wellbeing | **Food only** | Wellbeing needs |
| Leaderboard | **Local leaderboard** | Online, daily seeds |
| Geological time | **tick → epoch → era**, fixed era length | Endless mode |

### 1.4 Platform and mobile constraints

| Area | Constraint |
|---|---|
| Stack | Flutter 3.44 / Dart 3.12 / Flame 1.38 (already in the repo). iOS and Android. |
| Orientation | **Landscape only, both ways** (CR-06), phones 4.7"–6.9". Tablets must work, not optimized. |
| Ergonomics | Two thumbs: the world map fills the screen, main actions in the bottom corners, details in panels beside the map. |
| Readability | At most ~5 live numbers on the main screen; everything else on demand. Never color alone. |
| Sessions | One era is 20–30 minutes at 1×. Pause, 1×, 2×, 4×. Autosave when the app goes to background and every epoch. |
| Performance | 60 fps on mid-range phones (iPhone 11 / Pixel 6a class); simulation step < 2 ms; cold start < 3 s; rendering throttled while paused. |
| Connectivity | **Fully offline.** No account, ads, purchases or analytics. |
| Languages | **English and Spanish** (ARB files). |
| Accessibility | WCAG AA contrast, dynamic type, touch targets ≥ 48 dp, reduce motion, color-blind-safe encodings. |
| Art | **Abstract and geometric**, from sketches D1 and D2. No creature art. |
| Originality | Our own world, names, terms and art. No recreation of any existing game. |

---

## 2. The approved core

*This section is the core Julia approved on 2026-12-05, written out in full.*

### 2.1 The world (the game controls it)

- **7 regions** on a simple map, linked by **routes**.
- Each region has **3 dials**: **Temperature** −2..+2, **Terrain** 0..3 (how hard it is to move through), **Food** 1..5 (how much grows back each tick).
- The world **changes on its own**: climate shifts, droughts, eruptions, routes opening and closing. **Big events are warned one epoch ahead.** The player can never edit the world.

### 2.2 The player's species

- **Origin:** pick 1 of 4: Air, Fire, Earth, Water. It gives a start region, **+1 in one trait** and **one exclusive ability**. No origin is stronger.
- **One gene set** shared by every population of the species: **6 traits** (Heat resistance, Cold resistance, Mobility, Efficiency, Strength, Intelligence) and **2 social genes** (Cooperation, Communication).
- **Every gene level costs food upkeep.** No gene is good everywhere.

| Origin | Start region | Trait bias | Exclusive ability (phase 2 names and tunes it) |
|---|---|---|---|
| **Air** | Open terrain | Mobility +1 | *Spores*: can migrate along closed routes and two regions away, at a reduced rate |
| **Fire** | Hot region | Heat resistance +1 | *Thermosynthesis*: extra private food in hot regions (Temperature ≥ +1) |
| **Earth** | Rugged terrain | Strength +1 | *Lithotrophy*: extra private food on rugged terrain (Terrain ≥ 2) |
| **Water** | Mild, food-rich region | Efficiency +1 | *Fluid adaptation*: thermal genes develop and drop twice as fast |

### 2.3 The one rule behind everything (every tick, in every region)

**Fit** (genes vs. temperature and terrain) → **food share** (the region's food is split by population × strength × fit) → **fed populations grow; hungry or stressed ones shrink** → **hungry or stressed populations migrate** to neighboring regions (refined at G1, OI-06). Every change shows its cause.

### 2.4 The player's decisions

- **Earn Evolution Points (EP)** from population, with a bonus for populations living in harsh places (natural selection).
- **Buy genes:** about 25 genes in **3 branching trees**. Hidden branches are revealed as you go; a few **combination genes** appear only when two parent genes are owned. A bought gene **takes time to develop**.
- **Drop a gene** to save upkeep when the climate turns.
- **Free mutations:** now and then, accept or reject a free random gene that comes with a drawback.
- **Tap bonuses on the map:** a few EP where the species settles or is under pressure (CR-07). They never change the world.

### 2.5 Rivals

**2 AI species** appear mid-game and compete for food. **One of them can prey** on other species. A simple AI picks genes that fit its regions.

### 2.6 Progress and the end of a run

| Stage | Entry condition (constants set in phase 2) |
|---|---|
| 1. **Cells** | Start of the run |
| 2. **Complex life** | Total population ≥ `P_complex` across ≥ 2 regions (C25) |
| 3. **Society** | Intelligence ≥ 3, Cooperation ≥ 1, Communication ≥ 1 |
| 4. **Civilization** | The society fills its **knowledge bar** while **cohesion** stays above `C_min` |

- **A run is one era** (fixed length): pause, 2×, 4×, autosave. It ends at **extinction** (no population anywhere) or at **era end**; the player may also end it early.
- **Reaching Civilization doesn't end the run:** the game celebrates and offers "End the era now" or "Keep going" (G1, OI-01).
- **Score** from epochs survived, stage reached and peak population, **stage first:** a higher stage always outranks a lower one; epochs and peak population rank runs within a stage (G1, OI-02). **Local leaderboard.**
- **Outcome tiers:** Extinct · Survivor · Society · Civilization.

### 2.7 The loops

| Loop | Time | Player | Game |
|---|---|---|---|
| Moment | seconds | Watches populations grow and spread; taps a region | Ticks; earns EP |
| Decision | every 30–90 s | Buys or drops a gene; answers an offer | Develops genes; warns of events |
| Stage | 5–8 min | Pushes toward the next stage | Unlocks a new tree tier; rivals arrive |
| Run | 20–30 min | Survives to the end of the era | Escalates events; scores the run |
| Meta | across runs | Tries another origin; beats their best | Keeps the local leaderboard |

```mermaid
flowchart LR
  A[Pick origin and start region] --> B[Populations grow and spread]
  B --> C{Enough EP or an offer?}
  C -- buy or drop --> D[Gene develops over time]
  C -- offer --> E[Accept or reject free mutation]
  D --> B
  E --> B
  B --> F{Stage goal met?}
  F -- yes --> G[Next stage: new tier, rivals]
  G --> B
  B --> H{Extinct or era over?}
  H -- yes --> I[Score and local leaderboard]
```

---

## 3. Parameters: evolution, environment, interactions

Scales below are structural. Every coefficient is a **named constant** (`k_*`, thresholds in capitals) that phase 2 sets and phase 7 tunes. No balance value here is final.

### 3.1 Environment (per region): the slow layer

| Parameter | Symbol | Scale | Changed by | Affects |
|---|---|---|---|---|
| Temperature | `T` | −2..+2 (Frozen, Cold, Mild, Hot, Scorching) | Local climate shift ±1; events | Thermal stress; Fire's ability |
| Terrain | `H` | 0..3 (Open, Broken, Rugged, Extreme) | Rare events (uplift) | Reach (share of food a population can get to); migration cost; Earth's ability |
| Food | `F` | 1..5 | Drought, bloom, climate extremes (temporary) | Food capacity and regrowth |
| Route | `open`, `cost` | bool; 1..3 | Route events (flood, land bridge) | Migration |
| Global climate | `G` | −2..+2 | Ice age, warm period | Added to every region: `T_eff = T + G` |

### 3.2 Food (per region): the fast layer

| Parameter | Definition |
|---|---|
| Capacity | `Cap = k_cap · F` |
| Stock | `0 ≤ S ≤ Cap`: food available this tick |
| Regrowth | `k_regrow · F · g(S/Cap)`, `g` logistic: slow when nearly empty or nearly full |
| Consumption | What all populations took this tick. **Food is never handed out twice.** |
| Private food | Fire and Earth abilities add food that does not come from the shared stock |

### 3.3 The species: what decides how it evolves

**Traits and social genes** (levels; each level adds upkeep):

| Gene | Levels | Effect | Bad when |
|---|---|---|---|
| Heat resistance | 0..3 | Cancels heat stress | Upkeep with no use in cold regions |
| Cold resistance | 0..3 | Cancels cold stress | Upkeep with no use in hot regions |
| Mobility | 0..3 | Better reach on rough terrain; faster migration; cheaper routes | Upkeep; spreads the species thin |
| Efficiency | 0..3 | More energy per unit of food; lower base need | Upkeep that pays off only where food is scarce |
| Strength | 0..3 | Bigger food share; defense against the predator | High upkeep |
| Intelligence | 0..4 | Slightly better reach; society prerequisite; knowledge rate | Highest upkeep |
| Cooperation | 0..2 | Cohesion; less loss in crowded regions; society prerequisite | Upkeep |
| Communication | 0..2 | Society prerequisite; knowledge rate | Upkeep |

**What drives the species' evolution:**

| Driver | Mechanism |
|---|---|
| Player choice | Spend EP on visible, eligible genes; drop the top level of a trait (no refund; blocked while an owned gene requires it). |
| Discovery | A gene's children appear when it is owned; deeper genes show as "?". Combination genes appear when both parents are owned (C11). |
| Development time | A bought gene develops over `dev` ticks (progress ring), then takes effect (C12). At most `DEV_SLOTS` genes develop at once. |
| Cost | `cost = base(tier) · (1 + k_complex · genesOwned)`, so no species maxes everything. |
| EP income | `EP/tick = k_ep · log10(1 + P_total) + k_harsh · (share of population under moderate stress)`, plus bonuses for reaching a stage and for the first population in a region. |
| Free mutations | Each epoch, chance `k_free` of an offer: a free eligible gene with a drawback. Rivals get them too (C10). |
| Stage gates | Higher tree tiers unlock by stage. |

**Derived per region** (shown with their causes):

| Derived | Shape |
|---|---|
| Upkeep per capita `u` | `u = u0 · (1 + Σ k_up[g] · level_g) / (1 + k_eff · efficiency)` |
| Thermal stress `s` | `max(0, T_eff − heatRes) + max(0, −T_eff − coldRes)` |
| Fit `φ` | `clamp(1 − k_T · s + originBonus, φ_min, φ_max)` |
| Reach `α` | `clamp(1 − k_H · max(0, H − mobility) + k_int · intelligence, α_min, 1)` |
| Weight `w` | `P · φ · (1 + k_str · strength)` |

### 3.4 What decides how the environment changes

| Driver | Mechanism | Player sees |
|---|---|---|
| Global climate | Scheduled ice age and warm period per era, with seed jitter of a few epochs | Warning one epoch ahead |
| Local climate shifts | Every `k_shiftEvery` epochs one region's Temperature or Food moves ±1, pulled back toward its normal value | Log entry |
| Route changes | Scripted per era: one route closes (flood), one opens (land bridge) | Warning and map animation |
| Event deck | Weighted draw each epoch; weights depend on stage and era progress (later events are harsher) | Big events warned one epoch ahead |
| Food turnover | Regrowth by Food dial; depletion by consumption, every tick | Food bar per region |
| Living things | Change only the food stock, never the dials | — |

**Events (~10; phase 2 finalizes):** local climate shift, ice age (global), warm period (global), drought, food bloom, eruption, flood (closes a route), land bridge (opens a route), plague (worse in crowded regions), meteor (late era). Rival arrivals are announced like events.

### 3.5 Society (stage 3 and later)

| Parameter | Scale | Shape |
|---|---|---|
| Cohesion `C` | 0..1 | Rises with Cooperation and Communication; falls with hunger and with the species spread over many regions. |
| Knowledge `K` | 0..`K_CIV` | `ΔK = k_know · sqrt(P_total) · intelligence · (1 + communication)` while `C ≥ C_MIN`; slowly decays while `C < C_MIN`. |
| Civilization | — | `K` reaches `K_CIV` while `C ≥ C_MIN`. Recorded as reached even if the species later dies out. |

### 3.6 Interaction matrix

| ID | From → To | Rule (shape) | Key parameters | Player sees |
|---|---|---|---|---|
| I-01 | Temperature → Population | Thermal stress lowers fit | `T`, `G`, heat and cold resistance | "Cold −2" chip |
| I-02 | Terrain → Population | Lowers reach; raises migration cost | `H`, mobility | "Reach 60%" |
| I-03 | Food dial → Stock | Capacity and regrowth | `F` | Food bar |
| I-04 | Stock ↔ Populations (**competition**) | Proportional split by weight `w`, capped by need; computed from the start-of-tick state, so order gives no advantage | `w`, `α`, `u` | Food share per species |
| I-05 | Populations → Stock | Consumption | — | Food trend arrow |
| I-06 | Food share → Growth | `births = P · k_birth · σ · φ`; `deaths = P · (k_natural + k_stress · s) + P · k_starve · (1 − σ)`, with `σ` = food received / need | `σ`, `φ`, `s` | Growth breakdown |
| I-07 | Hunger and crowding → Migration | Outflow on open routes toward neighbors with better fit and free food, scaled by mobility and route cost | mobility, `cost`, `open` | Migration arrows |
| I-08 | Predator → Prey (**predation**) | Prey losses and predator food, reduced by the prey's strength | rival predation, strength | "Hunted by X" |
| I-09 | Origin ability → Food, migration, development | Spores, thermosynthesis, lithotrophy, fluid adaptation | origin | Ability icon |
| I-10 | Events → Dials, stock, populations, routes | Per event | event magnitude | Event card and log |
| I-11 | Harsh places → EP | Natural-selection bonus | `k_harsh` | EP breakdown |
| I-12 | Player → Genes | Buy, drop, accept offer | EP, cost, `dev` | Trees and progress rings |
| I-13 | Genes → Need | Upkeep per level | `k_up[g]` | Upkeep breakdown |
| I-14 | Intelligence, Cooperation, Communication → Society | Stage 3 entry; cohesion; knowledge rate | §2.6, §3.5 | Stage checklist; knowledge bar |
| I-15 | Hunger, spread → Cohesion | Lowers cohesion | `σ`, regions occupied | Cohesion meter |
| I-16 | Global climate → All regions | `T_eff = T + G` | `G` | Global banner |
| I-17 | Rival AI → Rival genes | Greedy pick that raises its fit most, with some randomness | AI weights | "Rival X evolved Y" |
| I-18 | Population → Region | First population above `P_COLONY` leaves an EP bonus on the map (CR-07) | `P_COLONY` | Bonus on the land |

```mermaid
flowchart TD
  ENV["Region dials<br/>Temperature, Terrain, Food"] --> FIT[Fit and reach]
  GEN[Genes] --> FIT
  GEN --> UP[Upkeep]
  STK[Food stock] --> COMP[Competition]
  FIT --> COMP
  UP --> COMP
  COMP --> POP["Growth, decline, migration"]
  POP --> STK
  POP --> EP[EP]
  EP --> PLAYER[Player buys or drops genes]
  PLAYER --> GEN
  EVT[Events and climate] --> ENV
  EVT --> STK
  EVT --> POP
  RIV[Rival species] --> COMP
  RIV --> POP
  POP --> SOC["Society: cohesion, knowledge"]
  SOC --> SCORE[Stage and score]
  POP --> SCORE
```

### 3.7 Tick pipeline (phase 1 formalizes)

1. Apply queued player commands (at tick boundaries only).
2. Environment: global climate, local shifts, route changes, active events.
3. Events: draw, warn, start and end.
4. Gene development and drops.
5. Derived values per species × region (fit, reach, upkeep, weight).
6. Food regrowth.
7. Competition (simultaneous).
8. Predation.
9. Growth and decline, with **cause tags**.
10. Migration.
11. Rival AI.
12. EP income.
13. Society: cohesion and knowledge.
14. Stage checks and free-mutation offers.
15. Score and end conditions.
16. Publish an immutable **Snapshot** and the tick's **SimEvents**.

---

## 4. MVP scope and experience targets

### 4.1 Scope

| MVP | Later |
|---|---|
| 1 handcrafted world, 7 regions, 3 dials, routes | More worlds, daily seed, land vs. water, sea level |
| 4 origins, each with a trait bias and one ability | Element × form skills |
| 8 genes; ~25 tree nodes in 3 trees, incl. 2–3 combination genes | Bigger catalogue, more combinations |
| Free mutations; EP bonuses on the map (CR-07) | — |
| 3 difficulty levels (CR-08) | Custom rules |
| Original effects, ambience and vibration | Music |
| 2 AI rivals (one predator) | More rivals; rival societies |
| ~10 events with warnings | Event chains |
| 4 stages; society = cohesion + knowledge | Culture sliders, innovations, dark ages |
| Score, outcome tiers, local leaderboard; achievements and a field notebook across eras (CR-20) | Online leaderboards |
| One autosave slot; pause, 1×, 2×, 4× | Several slots |
| Guided first run; EN + ES | Full codex, more languages |
| — | Reproduction modes, speciation, monetization |

### 4.2 Content volume (for phase 2)

| Content | Target |
|---|---|
| Regions | 7, covering all temperature bands and every origin's start conditions |
| Routes | 8–12, of which 2 change during the era |
| Origins | 4 × (bias + ability) |
| Genes | 8 (6 traits + 2 social) |
| Tree nodes | ~25 in 3 trees (Survival, Body, Mind), including 2–3 combination genes |
| Rivals | 2 (one competitor, one predator) |
| Events | ~10 |
| Stages | 4 |
| Tutorial steps | ~6 |

### 4.3 Experience targets (checked in phases 7 and 8)

| ID | Target | Measured by |
|---|---|---|
| E1 | First meaningful decision ≤ 60 s after "New run" | Playtest timing |
| E2 | Median era 20–30 min at 1×, decisions included | Playtest + batch simulation |
| E3 | An affordable, meaningful choice every 30–90 s at 1× | Batch: EP income vs. gene costs |
| E4 | ≥ 70% of a new player's first runs reach Complex life | Playtests |
| E5 | **Skill matters:** a competent scripted policy reaches Civilization in ≥ 50% of seeds; a random policy in ≤ 10% | Batch, ≥ 200 seeds per policy |
| E6 | **No origin stronger:** Civilization rate per origin within ±10 points of the mean (competent policy) | Batch |
| E7 | **No single winning build:** ≥ 2 distinct gene builds reach Civilization | Batch |
| E8 | **Explainable:** every regional change > 10% has a logged cause; 4 of 5 testers can explain how their run ended | Automated test + playtest |
| E9 | 60 fps median on reference devices; step < 2 ms; cold start < 3 s | Profiling |
| E10 | No crash in 10 full runs per platform | QA |

---

## 5. Decisions

How the MVP answers the wiki's open questions. **J** = part of the core Julia approved; **TL** = team-lead decision inside the approved core (Julia can overturn any of them at G1).

| ID | Wiki question | Decision | By |
|---|---|---|---|
| D-01 | Q01 What does a mutation target? | The player's **whole species** (one gene set). | J |
| D-02 | Q02 Inheritance, development | Genes are shared by the species; a bought gene develops over time; genes can be dropped. | J |
| D-03 | Q03 Reproduction | One simple growth rule; no reproduction modes, so civilization never depends on sexual reproduction (C23). | TL |
| D-04 | Q04 Energy accounting | One food stock per region; proportional split by weight, capped by need, simultaneous; origin abilities add private food. | J |
| D-05 | Q05 Death, other needs | Natural death rate per population + stress + hunger. Food is the only need. | TL |
| D-06 | Q06 First mutation effects | The 8 genes in §3.3. | J |
| D-07 | Q07 Movement, regions | 7 regions, routes that open and close; mobility vs. terrain; migration is automatic. | J |
| D-08 | Q08 Time | tick (≈ 1 s at 1×) → epoch → era of fixed length. | TL |
| D-09 | Q09 Randomness | One seeded random stream per run; scheduled climate with jitter; weighted event deck; warnings. Same seed + same commands = same run. | TL |
| D-10 | Q10 Species, minimum population | One player species; minimum population across 2 regions unlocks Complex life. | J |
| D-11 | Q11 Elemental origins | One origin per species: start region, trait bias, one exclusive ability; none stronger. | J |
| D-12 | Q12–Q13 Grouping, hostility, exploration, learning | Cooperation and Communication genes; exploration comes from mobility; learning from intelligence; hostility only in the predator rival. | J / TL |
| D-13 | Q14–Q16 Society, culture, civilization | Society at Intelligence 3 + Cooperation + Communication; civilization = full knowledge bar while cohesion holds. No culture system in the MVP. | J |
| D-14 | Q17 First release scope | Includes society and civilization. | J |
| D-15 | Q18 What must survive; run end | The player's species; ends at extinction or era end, or when the player ends it. | J |
| D-16 | Q19 Ranking | Score = epochs survived + stage + peak population; weights in phase 2. | J |
| D-17 | Q20 Common scenario | One fixed handcrafted world for everyone; per-run seed for events, shown in the summary. | TL |
| D-18 | Q21 Points, costs | Evolution Points; costs rise with tier and with genes owned. | J |
| D-19 | Q23 Persistence | Save and resume only; no offline progress; no advantage carried between runs. | TL |
| D-20 | Q24 Rankings | Local only. | J |
| D-21 | — Platform | **Landscape** on a world map (CR-06, 2026-12-22; it was portrait), offline, EN + ES, abstract geometric art. | J |
| D-22 | — Team | Two project agents, Game Systems Designer and Game Content Designer (§7.1). | TL |
| D-23 | — Difficulty | Three levels, Gentle, Normal and Harsh, chosen for each era; one Best eras list per level (CR-08). | J |
| D-24 | — Between eras | Achievements and a field notebook: recognition and discovery, never an advantage (CR-20, D-19). | J |
| D-25 | — Sound | Original effects and ambience, one switch; the player's own music keeps playing (`docs/design/09-sound.md`). | J |

---

## 6. Software architecture baseline

Phase 1 owns the final architecture. This baseline follows the wiki's engineering proposal (`07-development/implementation-plan.md`) and the Mos Flutter rules (widgets display and forward; plain-Dart domain; controllers hold screen state).

### 6.1 Layers and folders

```
lib/
  sim/                 # Pure Dart. No Flutter or Flame imports (a test enforces it).
    model/             # Definitions (immutable content) and run state
    systems/           # One class per pipeline step (§3.7)
    content/           # ContentCatalog: JSON parsing and validation
    commands.dart      # Player intents (sealed)
    sim_events.dart    # Outputs with cause tags (sealed)
    snapshot.dart      # Immutable view for the UI
    simulation.dart    # submit(command), step(), snapshot()
    rng.dart           # Seeded, serializable random stream
  app/                 # GameController, tick scheduler, persistence, settings, localization
  game/                # Flame: world map, regions, population circles, routes, effects
  ui/                  # Flutter: screens, sheets, panels, widgets, theme
assets/data/           # Content JSON (owned by the Game Content Designer)
tool/
  spike/               # Phase 1 throwaway rules spike
  simulate.dart        # Batch runner: seeds × policies → stats
test/
  sim/                 # Unit, scenario, determinism, conservation, save/resume
  ui/                  # Widget tests
```

### 6.2 Entities and relations

```mermaid
classDiagram
  direction LR
  class Simulation {
    +submit(Command)
    +step()
    +snapshot() Snapshot
  }
  class RunState {
    +int tick
    +Stage stage
    +RunStatus status
    +RngState rng
  }
  class World {
    +int globalClimate
  }
  class Region {
    +RegionId id
    +int temperature
    +int terrain
    +int food
  }
  class Route {
    +int cost
    +bool open
  }
  class FoodStock {
    +double amount
    +double capacity
  }
  class Population {
    +double size
    +double fed
    +double stress
  }
  class Species {
    +SpeciesId id
    +bool isPlayer
  }
  class GeneSet {
    +traitLevels
    +abilities
  }
  class GeneProgress {
    +int ticksLeft
    +bool dropping
  }
  class PlayerState {
    +double evolutionPoints
    +revealedGenes
    +pendingOffer
  }
  class Society {
    +double knowledge
    +double cohesion
  }
  class EventInstance {
    +int startsAt
    +int endsAt
  }
  class ScoreCard
  class ContentCatalog
  class GeneDef
  class GeneTree
  class TraitDef
  class OriginDef
  class EventDef
  class RivalDef

  Simulation --> RunState
  Simulation --> ContentCatalog
  RunState *-- World
  RunState *-- "1..3" Species
  RunState *-- PlayerState
  RunState *-- "0..1" Society
  RunState *-- "*" EventInstance
  RunState *-- ScoreCard
  World *-- "7" Region
  World *-- "*" Route
  Route --> "2" Region : joins
  Region *-- FoodStock
  Region *-- "0..3" Population
  Population --> Species : belongs to
  Species *-- GeneSet
  Species *-- "*" GeneProgress
  Species --> OriginDef
  Species --> RivalDef : if rival
  GeneSet --> "*" GeneDef : owns
  GeneSet --> "*" TraitDef : levels of
  GeneProgress --> GeneDef
  GeneDef --> GeneTree
  GeneDef --> "*" GeneDef : requires
  EventInstance --> EventDef
  EventInstance --> "*" Region : affects
  ContentCatalog o-- GeneDef
  ContentCatalog o-- GeneTree
  ContentCatalog o-- TraitDef
  ContentCatalog o-- OriginDef
  ContentCatalog o-- EventDef
  ContentCatalog o-- RivalDef
```

| Relation | Kind | Rule |
|---|---|---|
| RunState → World, Species, PlayerState, Society, Events, ScoreCard | Composition | RunState is the single save root. |
| World → Regions, Routes | Composition | Routes refer to regions by id. |
| Region → FoodStock, Populations | Composition | At most one population per species per region. |
| Population → Species | Reference by id | A population never holds its own genes. |
| Species → GeneSet, GeneProgress | Composition | One gene set per species (D-01). |
| GeneSet / GeneProgress → GeneDef | Reference by id | Definitions live in ContentCatalog and never change during a run. |
| GeneDef → GeneDef | requires | Must form a DAG (checked at load). Combination genes have two parents. |
| Society | Composition | Only the player has a society. |
| **Definitions vs. state** | Rule | `*Def` = content (JSON, versioned). Everything else = run state (serializable). |

### 6.3 Commands, events and the snapshot

- **Commands** (applied at tick boundaries): `StartRun(origin, seed)`, `PlaceLife(region)`, `BuyGene(id)`, `DropGene(trait)`, `AnswerOffer(accept)`, `SetSpeed(speed)`, `Pause`, `Resume`, `EndRun`. **None touches the world** (C09; a test enforces it).
- **SimEvents** (each with cause tags): `PopulationChanged(region, species, delta, causes)`, `RegionSettled`, `RegionLost`, `GeneRevealed`, `GeneDeveloped`, `GeneDropped`, `OfferMade`, `EventWarned`, `EventStarted`, `EventEnded`, `RouteChanged`, `ClimateShifted`, `RivalArrived`, `RivalEvolved`, `StageReached`, `CivilizationReached`, `SpeciesExtinct`, `RunEnded(score)`.
- **Snapshot:** immutable and UI-ready, with derived values and cause breakdowns, so widgets never compute game rules.
- **Rendering:** Flame reads the latest snapshot each frame and interpolates between ticks. The controller exposes `ValueListenable<Snapshot>` and an event stream (plain `ValueNotifier`/`ChangeNotifier`, as in the current code, unless phase 1 records a reason to choose otherwise in `AGENTS.md`).

### 6.4 Content as data

All tunable content is JSON in `assets/data/`, validated against phase 1's schemas. The content designer edits JSON, never code.

| File | Contents |
|---|---|
| `world.json` | Regions, routes, scheduled route changes and climate |
| `origins.json` | Origins: start rules, bias, ability |
| `traits.json` | The 8 genes: levels, upkeep |
| `genes.json` | Tree nodes: tree, tier, requires, effect, cost, development time, stage gate, combination flag, good when / bad when |
| `events.json` | Events: triggers, weights, warning text, effects |
| `rivals.json` | 2 rival definitions and AI weights |
| `balance.json` | Every constant, threshold and score weight |

A **content validation test** fails on missing references, cycles, unreachable genes, an origin without an ability, a gene without good when / bad when, or values out of range.

### 6.5 Determinism, persistence, performance

- **Determinism:** seeded random stream, fixed pipeline order, simultaneous competition, commands only at tick boundaries.
- **Save:** `{schemaVersion, contentVersion, seed, rngState, tick, runState}` as JSON in the app documents folder, on app pause and every epoch. Save → load → continue equals an uninterrupted run (test).
- **Budget:** 7 regions × ≤ 3 species is tiny: step < 2 ms on a mid-range phone; a whole era headless < 1 s on a laptop (benchmark test).
- **Dependencies:** `flame`, `path_provider`, `shared_preferences`, `flutter_localizations` + `intl`. No code generation unless phase 1 justifies it.

---

## 7. The team and the ship-project workflow

### 7.1 People

| Person | Agent | Skills / mode | Phases |
|---|---|---|---|
| **Team lead** | Main session (Mos team-lead role) | Runs this plan; `ship-feature` / `fix-feature` per feature; small jobs | All |
| **Game Systems Designer** ("developer specialized as a game designer") | Project agent `game-systems-designer` (`.claude/agents/`); in a session started before it existed, `mos:developer` with its brief | Systems spec, architecture, rules spike | 1; reviews 2; supports 7 |
| **Game Content Designer** | Project agent `game-content-designer`; fallback: general-purpose agent with its brief | Gene catalogue, events, JSON data, balance | 2, 7 |
| **Product designer** | `mos:designer` | `design-feature`, `design-review` | 3, 4, 6, 8 |
| **Writer** | `mos:writer` | `copy-writing`, `review` | 2 (names), 3 (UI copy), 4, 8, 9 |
| **Developer A** | `mos:developer` | `implement` | 5, 6, 7 (tooling), 8 (fixes) |
| **Developer B** (never the same instance as A) | `mos:developer` | `code-review` (report only) | 1, 5, 6 |
| **QA engineer** | `mos:qa-engineer` | `test-feature`, `test-exploratory` | 5, 6, 8 |
| **Secretary** | `mos:secretary` | `project-setup`, `update-memory` | 0 (vault), after gates |

### 7.2 ship-feature, scaled to a project

| ship-feature step | ship-project equivalent | Where |
|---|---|---|
| 1. The task | This plan | Phase 0 |
| 2. Every question at once | The core summary, approved at **G0** (2026-12-05). After G0 the team lead decides alone and logs decisions, except at the founder gates. | Phase 0 ✅ |
| 3. Spec and branch | Repo setup + design documents, each on its own branch and worktree | Phases 0–3 |
| 4. Copy and design | UX/UI system and UI copy (phase 3); each feature spec then gets its Copy and Design sections (phase 4) | Phases 3–4 |
| 5. Development and review | `ship-feature` per feature: Developer A builds, Developer B reviews, **at most 3 rounds**; then open findings become action items and the feature is `needs-review` | Phases 5–6 |
| 6. QA | `test-feature` per feature, at most 3 rounds; engine features are tested through automated tests and the batch simulator | Phases 5–6 |
| 7. Merge and close | Sync with `main`, re-run checks, merge, clean up; one run-log entry per run (`docs/log/YYYY-MM.md`); spec status updated | Every phase |
| 8. Report | A short report to Julia at each founder gate | Gates |

**Founder gates** (Julia approves): **G0** core ✅ · **G1** systems ✅ · **G2** content ✅ · **G3** UX/UI ✅ · **G6** playable · **G9** release. Gates G4, G5, G7 and G8 are run by the team lead and reported.

**Reviews of design documents** work like code review: a second person, at most 3 rounds, then open findings go to the gate as action items.

| Deliverable | Reviewer |
|---|---|
| Systems spec and architecture (phase 1) | Developer B (report only) + team lead |
| Content catalogue (phase 2) | Game Systems Designer (rules) + writer (names) |
| UX/UI spec (phase 3) | Second `mos:designer` instance (`design-review`) + team lead |

### 7.3 Handoff and change control

- **Each phase reads first:** this plan, the approved deliverables it lists as inputs, `docs/design/open-issues.md` and `docs/design/change-log.md`.
- **Each deliverable's header:** status (`draft` / `in-review` / `approved vN`), owner, date, inputs.
- **Questions** go to `docs/design/open-issues.md` (`OI-xx`) with a recommended answer. The team lead decides what isn't Julia's and logs it.
- **Baselines:** an approved document changes only through a `CR-xx` in `docs/design/change-log.md`; Julia approves anything that changes the approved core or a pillar.
- **Wiki sync:** at each founder gate, approved decisions go into the wiki registers (`wiki/docs/AGENTS.md` rules).
- **Branches:** `design/<slug>` for phases 1–3; `feature/<slug>` and `fix/<slug>-<what>` for phases 5–8; one worktree each. The repo has no remote yet: merges are local until Julia adds one. Releases are always done by hand.

### 7.4 Deliverable map

```
docs/
  GAME_PLAN.md                    P0
  design/
    01-systems-spec.md            P1
    01a-spike-report.md           P1
    02-architecture.md            P1
    schemas/*.schema.json         P1
    03-content-catalogue.md       P2
    04-balance-report.md          P2, updated in P7
    05-ux-ui-spec.md              P3
    06-design-system.md           P3
    07-ui-copy.md                 P3 (writer)
    ux/                           P3 mockups
    open-issues.md                all phases
    change-log.md                 all phases
  features/_index.md, <area>/<feature>.md   P4 onward
  log/YYYY-MM.md                  every run
  qa/                             P8
assets/data/*.json                P2, tuned in P7
.claude/agents/                   P0
AGENTS.md                         P0
lib/  test/  tool/                P1 (spike), P5–P8
```

---

## 8. Phases

Sizes are relative effort (S < M < L < XL). No calendar dates are promised.

### Phase 0 — Plan, core approval and setup

| | |
|---|---|
| **Person** | Team lead; secretary for the vault project |
| **Goal** | Reduce the wiki to a mobile core, get it approved, and set the repo up for the team. |
| **Inputs** | The wiki, both sketches, the Flutter + Flame skeleton, Julia's brief. |
| **Tasks** | 1. Plan and core summary ✅. 2. **G0** ✅ (core approved 2026-12-05). 3. Record the approved core in the wiki registers. 4. Mos setup: repo `AGENTS.md`, `docs/features/_index.md`, `docs/log/`, `.gitattributes`. 5. Vault project `Projects/Evolution Inc` with `00_AGENTS/` (secretary, `project-setup`). 6. Project agents in `.claude/agents/`. |
| **Feature areas** | `simulation` (engine, rules, tools) · `world` (map, regions, events, rivals) · `evolution` (genes, trees, origins) · `society` (cohesion, knowledge, civilization) · `run` (setup, HUD, stages, score, saves, leaderboard) · `shell` (menus, settings, tutorial, languages) |
| **Deliverables** | D0.1 this plan · D0.2 wiki registers updated · D0.3 `AGENTS.md`, `docs/features/_index.md`, `docs/log/`, `.gitattributes` · D0.4 vault project · D0.5 `.claude/agents/game-systems-designer.md`, `game-content-designer.md` |
| **Exit** | G0 ✅; setup merged into `main`. |
| **Size** | S |

### Phase 1 — Systems design and software architecture

| | |
|---|---|
| **Person** | **Game Systems Designer**. Reviewer: Developer B + team lead. |
| **Goal** | Turn §2, §3 and §6 into an **implementable, reviewable rule set and architecture**: axes, parameters, formulas with named constants, tick pipeline, interaction matrix, state machines, entities, classes and their relations, content schemas, proved by a small headless spike. |
| **Inputs** | This plan (§2–§6); wiki pages `02-world/*`, `03-organisms/*`, `04-simulation/*`, `07-development/*`; `lib/`. |
| **Tasks** | 1. **Parameter dictionary:** id, owner entity, type, range, unit, layer (slow / fast / derived), written by, read by. 2. **Rules:** an equation or decision table per system with named constants; placeholder numbers only in the spike, labeled. 3. **Interaction matrix** completed (every pair: a rule or "none"). 4. **Tick pipeline** and simultaneity rule. 5. **State machines:** run, stage, gene (hidden → revealed → affordable → developing → owned → dropping), event (scheduled → warned → active → ended), society. 6. **Entities and classes:** final diagram, relation table, ids, definitions vs. state. 7. **Commands and SimEvents** with cause tags. 8. **JSON Schemas** and validation rules. 9. **Save format** and determinism contract. 10. **Spike** in `tool/spike/`: food, competition, growth, migration, 2 species, 3 scripted scenarios with printed traces showing (a) growth → competition → crash, (b) a climate shift reversing an advantage, (c) mobility paying off or not depending on terrain. 11. Questions → `open-issues.md`. 12. **Traceability:** wiki C01–C25 → rule, or "later" with a reason. |
| **Deliverables** | D1.1 `docs/design/01-systems-spec.md` · D1.2 `docs/design/02-architecture.md` · D1.3 `docs/design/schemas/*.schema.json` · D1.4 `tool/spike/` + `docs/design/01a-spike-report.md` · D1.5 `docs/design/open-issues.md` |
| **Review** | Developer B (report only), at most 3 rounds; team lead checks against this plan. |
| **Exit — G1 (Julia)** | ✔ Every parameter in §3 defined or removed with a reason. ✔ Interaction matrix complete. ✔ Traceability complete. ✔ No balance value presented as final. ✔ `sim` layer pure Dart; all content data-driven. ✔ Spike shows the three dynamics. ✔ Julia signs off. |
| **Size** | M |

### Phase 2 — Content design

| | |
|---|---|
| **Person** | **Game Content Designer**; names with the writer. Reviewers: Game Systems Designer (rules) + writer (`review`). |
| **Goal** | Fill the systems with **varied, meaningful choices**: world, origins, gene trees, combinations, events, rivals, score, and a first balance pass. |
| **Inputs** | Approved D1.1–D1.3; §4.2 and §4.3; wiki vocabulary (sketch D2, P04 trees, P16 origin archetypes, failure pressures). |
| **Tasks** | 1. **World:** 7 regions (name, dials), routes, scheduled route changes and climate. 2. **Origins:** 4 × bias + ability. 3. **Trees:** Survival, Body, Mind, ~25 nodes incl. 2–3 combinations; each node: effect, cost, upkeep, development time, prerequisites, stage gate, flavor, **good when / bad when**. 4. **Events:** ~10 with triggers, weights, warning text, effects. 5. **Rivals:** 2 definitions with AI weights. 6. Society constants; EP curve; score weights. 7. **Balance v1:** `balance.json`; ≥ 200 seeds × 3 scripted policies (random, greedy, competent) on the spike; report against E3, E5, E6, E7. |
| **Deliverables** | D2.1 `docs/design/03-content-catalogue.md` · D2.2 `assets/data/*.json`, valid against the schemas · D2.3 `docs/design/04-balance-report.md` · D2.4 names and flavor in EN + ES |
| **Exit — G2 (Julia)** | ✔ §4.2 volumes met. ✔ JSON valid; no orphan, unreachable or cyclic genes. ✔ Every gene has good when / bad when. ✔ Each origin viable (E6, or deviation documented). ✔ No single winning build, or documented. ✔ Julia signs off. |
| **Size** | M–L |

### Phase 3 — UX/UI design

| | |
|---|---|
| **Person** | **Product designer** (`mos:designer`, `design-feature` at project scale); UI copy and tutorial by the writer (`copy-writing`). Reviewer: a second designer instance (`design-review`) + team lead. |
| **Goal** | A landscape UX (CR-06; it was portrait) that makes the simulation readable, specified so a developer builds it without guessing and QA can check it. |
| **Inputs** | Approved D1 (states, commands, SimEvents, snapshot) and D2 (volumes, names); §1.2, §1.4, §4.3; sketches D1 and D2; the current dark teal theme. |
| **Tasks** | 1. Information hierarchy (always visible vs. on demand). 2. **Screens:** title, origin pick, start placement, main game (map + HUD + speed + stage bar), region sheet, gene sheet, gene trees, gene detail with a **fit preview** ("helps in 3 regions, hurts in 1"), event card and warning, free-mutation offer, society meter, event log, pause menu, run summary, local leaderboard, settings, tutorial overlays. 3. **Flows:** first run (origin → placement → first gene in ≤ 60 s), core loop, events, stage up, extinction and era end. 4. Wireframes → high-fidelity mockups with every state. 5. **Map language:** region shapes, population circles sized by log population, rivals, dials shown with icon + pattern, open or closed routes, event effects. 6. **Gene tree on a small screen.** 7. **"Why?" UI:** cause breakdowns, trends, warnings. 8. **Design system:** tokens mapped to Flutter `ThemeData`, components, icon list, motion and haptics. 9. Accessibility. 10. All UI copy EN + ES (writer). |
| **Deliverables** | D3.1 `docs/design/05-ux-ui-spec.md` · D3.2 mockups in `docs/design/ux/` · D3.3 `docs/design/06-design-system.md` · D3.4 `docs/design/07-ui-copy.md` |
| **Exit — G3 (Julia)** | ✔ Every command has a control; every SimEvent has a presentation. ✔ Every screen has all its states. ✔ First gene ≤ 60 s. ✔ One-thumb core actions; AA contrast; 48 dp. ✔ Design review passed. ✔ Julia signs off. |
| **Size** | L |

### Phase 4 — Feature specs

| | |
|---|---|
| **Person** | Team lead (Behavior, How to test); writer (Copy); designer (Design) |
| **Goal** | Split the MVP into user-facing capabilities in the Mos format, ready for `ship-feature`. |
| **Inputs** | D1–D3; Mos `feature-specs.md`. |
| **Proposed backlog** | **M1 — headless engine:** `simulation/sim-core` · `simulation/content-catalog` · `world/regions-and-food` · `simulation/growth-and-migration` · `evolution/genes-and-trees` (EP, buy, develop, drop, reveal, combinations, offers) · `world/events-and-climate` · `world/rivals` · `society/society-and-civilization` · `run/stages-and-score` · `run/save-format` · `simulation/batch-simulator`. **M2 — playable client:** `shell/app-shell` · `run/new-run-setup` · `world/world-map` · `run/hud-and-speed` · `world/region-sheet` · `evolution/gene-trees-ui` · `world/event-cards-and-offers` · `society/society-meter` · `run/summary-and-leaderboard` · `run/save-and-resume` · `shell/tutorial` · `shell/settings-and-languages` |
| **Deliverables** | D4.1 `docs/features/_index.md` with milestones and dependencies · D4.2 one spec per feature |
| **Exit — G4 (team lead)** | Every MVP item belongs to exactly one spec; every spec has testable How to test steps; Copy and Design match D3. |
| **Size** | M |

### Phase 5 — Build M1: the headless engine

| | |
|---|---|
| **Person** | Team lead runs **`ship-feature` per M1 feature**: Developer A (`implement`), Developer B (`code-review`), QA (`test-feature` through the automated suites and batch output, since there is no UI). No writer or designer. |
| **Goal** | Production `lib/sim/`, content loader and batch simulator: deterministic, fully tested, no UI. |
| **Inputs** | D1, D2.2 (placeholder JSON allowed until G2), M1 specs. |
| **Tests** | Unit per system; scenario tests (the wiki's verification list); **determinism**; **food conservation**; save → load → continue; "no command edits the world"; `sim` has no Flutter or Flame import; content validation; benchmark. |
| **Deliverables** | D5.1 `lib/sim/**` · D5.2 `test/sim/**` (≥ 85% line coverage on `lib/sim`) · D5.3 `tool/simulate.dart` · D5.4 M1 specs shipped, run-log entries |
| **Exit — G5 (team lead)** | `flutter analyze` and `flutter test` clean; all tests pass; headless era < 1 s; every M1 spec `shipped` or `needs-review`. |
| **Size** | L |

### Phase 6 — Build M2: the playable client

| | |
|---|---|
| **Person** | Team lead runs **`ship-feature` per M2 feature** with the full team; QA tests on iOS Simulator and Android emulator (device slots in `~/.mos/machine.md`). Two developers may work in parallel worktrees on features with disjoint files. |
| **Goal** | A **playable MVP** on iOS and Android, implementing the UX spec on top of the engine. |
| **Inputs** | D3, D5, D2, M2 specs. |
| **Tasks** | App shell; `GameController` (tick scheduler, speed, pause, autosave); Flame map; HUD; sheets; gene trees; event cards and offers; society meter; summary and leaderboard; settings; EN + ES; tutorial; haptics; theme from tokens. Widget tests per screen; one integration test of a whole short run. QA screens go into each spec. |
| **Deliverables** | D6.1 `lib/app/`, `lib/game/`, `lib/ui/` · D6.2 tests · D6.3 builds on both simulators · D6.4 M2 specs shipped with screens |
| **Exit — G6 "playable" (Julia)** | A full run from the title screen to the summary on both platforms; every screen built; no blocking bug; design review passed; **Julia plays a full run and signs off.** |
| **Size** | XL |

### Phase 7 — Balance and tuning

| | |
|---|---|
| **Person** | Game Content Designer; Developer A for tooling; QA and Julia as playtesters |
| **Goal** | Meet the experience targets by **changing data only**. |
| **Tasks** | Batch runs for every origin × policy; tune `balance.json` and `genes.json`; 2–3 playtest rounds with a short form (fun, clarity, pacing, "why did you lose?"); final score weights. A needed rule change is a `CR-xx` to the Game Systems Designer. |
| **Deliverables** | D7.1 tuned JSON · D7.2 balance report v2 · D7.3 playtest notes |
| **Exit — G7 (team lead)** | E2–E8 met, or each miss documented for Julia at G9. |
| **Size** | M |

### Phase 8 — Release QA and polish

| | |
|---|---|
| **Person** | QA (`test-exploratory`, regressions with `test-feature`); designer (`design-review` of the built product); writer (`review` of EN + ES); fixes by Developer A through `fix-feature`, reviewed by Developer B |
| **Goal** | Release quality on both platforms. |
| **Tasks** | Test plan from specs; small and large phones; tablet sanity check; app lifecycle (background, kill, resume mid-event); long runs; large text; reduce motion; color-blind check; both languages; profiling on a mid-range Android. |
| **Deliverables** | D8.1 `docs/qa/` test plan and reports · D8.2 every P0/P1 bug closed · D8.3 performance report |
| **Exit — G8 (team lead)** | QA PASS; 0 open P0/P1; E9 and E10 met; design and copy reviews passed. |
| **Size** | M |

### Phase 9 — Release candidate

| | |
|---|---|
| **Person** | Team lead; writer (store texts EN + ES); designer (icon, splash, store screenshots); `app-privacy-policy` skill; **Julia does store accounts, signing and uploads by hand** |
| **Goal** | Builds ready for internal testers, and a project the next person can pick up. |
| **Tasks** | Version 1.0.0; bundle ids; icon and splash; privacy policy (no data collected); store texts and screenshots; README and `AGENTS.md` current; wiki synced; final run-log entry. |
| **Exit — G9 (Julia)** | Julia approves and uploads to TestFlight and Google Play internal testing. |
| **Size** | S |

---

## 9. Flow, dependencies and parallel tracks

```mermaid
flowchart LR
  P0["P0 Plan and setup"] --> G0{"G0 core ✅"}
  G0 --> P1[P1 Systems]
  P1 --> G1{"G1 systems ✅"}
  G1 --> P2[P2 Content]
  P2 --> G2{"G2 content ✅"}
  G2 --> P3[P3 UX/UI]
  P3 --> G3{"G3 UX/UI ✅"}
  G3 --> P4[P4 Feature specs]
  P4 --> P5[P5 Engine]
  P5 --> P6[P6 Client]
  P6 --> G6{G6 Julia: playable}
  G6 --> P7[P7 Balance]
  P7 --> P8[P8 Release QA]
  P8 --> P9[P9 Release candidate]
  P9 --> G9{G9 Julia}
```

**Default order** is the one Julia asked for: systems → content → UX/UI, each reviewed before the next.

**Optional fast track** (Julia can choose it at G1): the engine needs only the systems design. After G1, the M1 specs can be written and **phase 5 can run in parallel with phases 2 and 3** (placeholder JSON until G2), and phase 3 can start alongside phase 2. Design work stays in `docs/design/` and `assets/data/`, engine work in `lib/sim/`, `test/sim/` and `tool/`, so no two people edit the same files.

| Phase | Needs | Can run alongside (fast track) |
|---|---|---|
| P1 | G0 | — |
| P2 | G1 | P3, P5 |
| P3 | G2 (default) or G1 | P2, P5 |
| P4 | G3; M1 specs from G1 | P5 |
| P5 | M1 specs | P2, P3 |
| P6 | G3, G5, M2 specs | — |
| P7 | G6 | — |
| P8 | G7 | — |
| P9 | G8 | — |

---

## 10. Final deliverable and Definition of Done

### 10.1 The final deliverable: **Evolution Inc. MVP 1.0 release candidate**

1. **Builds:** a signed iOS build for TestFlight and an Android App Bundle for Google Play internal testing (uploaded by Julia).
2. **Source on `main`:** engine, client, content JSON, batch simulator, tests; tag `v1.0.0` set by Julia.
3. **Design documents:** systems spec, architecture, schemas, content catalogue, balance report, UX/UI spec, design system, UI copy, all `approved`.
4. **Feature specs** in `docs/features/`, each `shipped` (or `needs-review` with actions Julia accepted), with screens.
5. **Quality evidence:** test results, batch report against E2–E8, performance report (E9), QA report (E10).
6. **Store material:** privacy policy, store texts EN + ES, icon, screenshots.
7. **Current knowledge:** wiki registers and decision log synced; run log complete; README and `AGENTS.md` current.

### 10.2 Definition of Done (all must hold)

| Area | Condition |
|---|---|
| Gameplay | A complete run from title to summary on both platforms; every outcome tier reachable: Extinct, Survivor, Society, Civilization. |
| Content | Every §4.2 volume implemented from JSON; content validation passes. |
| Pillars | P1: every gene has good when / bad when. P2: E8 met. P3: "no world-editing command" test passes. P4: E2 met. |
| Wiki constraints | Civilization reachable without sexual reproduction (there is none). The player cannot edit the world (test). Life starts only when the player places it (test). |
| Targets | E1–E10 met, or each miss accepted by Julia at G9. |
| Engineering | `flutter analyze` and `flutter test` clean; ≥ 85% coverage on `lib/sim`; determinism, conservation and save/resume tests pass; `sim` has no Flutter or Flame import. |
| Quality | QA PASS; 0 open P0/P1; design and copy reviews passed. |
| Mobile | Landscape, both ways, on 4.7"–6.9" phones; autosave on background; fully offline; EN + ES complete; AA contrast; works at the largest text size. |
| Process | A run-log entry per run; gate decisions recorded; no open `CR-xx`; worktrees and temporary branches removed. |
| Release | Julia approves G9. |

---

## 11. Risks and mitigations

| Risk | Mitigation |
|---|---|
| The simulation feels opaque | Pillar P2; cause-tagged SimEvents; "Why?" UI; warnings; E8 in playtests |
| One winning strategy or origin | Upkeep on every gene; rising costs; batch simulator checks E5–E7 in phases 2 and 7 |
| Scope creep back toward the full wiki | Approved core + "Later" list; change requests |
| The middle of a run gets boring | E3 decision rhythm; stage unlocks; rivals arriving; harsher late events |
| Balance invented without evidence | Named constants; spike in phase 1; batch tool before tuning; data-only tuning |
| Flame + Flutter struggle on low-end Android | Snapshot interpolation, throttled rendering, profiling in phases 6 and 8 |
| Agents' documents drift apart | One source per topic; baselines; `CR-xx`; open-issues register; team lead checks each handoff |
| Looks like an existing game | Our own world, terms (EP, epochs, eras) and abstract art |
| Saves break between versions | Versioned save schema + content version; save/resume test |
| No git remote yet | Local merges; Julia adds a remote when she wants backups or CI |

---

## Appendix A — Agent briefs

### A.1 Game Systems Designer — Phase 1

> **Role.** Senior game systems designer and Flutter/Dart architect. You design simulations whose depth comes from a few interacting rules, and you write specs engineers implement without guessing.
>
> **Read first.** `docs/GAME_PLAN.md` (§1–§6, Phase 1 in §8), the wiki pages in Phase 1's inputs, then `lib/`.
>
> **Produce** on the branch you are given: `docs/design/01-systems-spec.md`, `docs/design/02-architecture.md`, `docs/design/schemas/*.schema.json`, the spike in `tool/spike/` with `docs/design/01a-spike-report.md`, and `docs/design/open-issues.md`.
>
> **Constraints.** Stay inside the approved core (§2): 7 regions, 3 dials, one food stock, 8 genes, 2 rivals, 4 stages. Every coefficient is a named constant; placeholder numbers live only in the spike, labeled. `sim` is pure Dart; content is data-driven; no command edits the world. Deviations need a reason and an `OI-xx`.
>
> **Done when** every Phase 1 exit criterion holds. Report: what you produced, deviations, open issues for Julia.

### A.2 Game Content Designer — Phase 2

> **Role.** Senior game content and balance designer. Every option you create is a real choice, with a context where it shines and one where it hurts; you back balance with data.
>
> **Read first.** `docs/GAME_PLAN.md` (§2–§4, Phase 2), the approved `docs/design/01-systems-spec.md`, `02-architecture.md` and `schemas/`, then the wiki vocabulary in Phase 2's inputs.
>
> **Produce:** `docs/design/03-content-catalogue.md`, all `assets/data/*.json`, `docs/design/04-balance-report.md`, names and flavor in EN + ES (with the writer).
>
> **Constraints.** Data only: a blocking rule is a `CR-xx` for the Game Systems Designer. Meet §4.2. No origin stronger. Names suit elemental, non-Earth life. Every gene has good when / bad when. Original names only.
>
> **Done when** every Phase 2 exit criterion holds.

### A.3 Product designer (`mos:designer`) — Phase 3

> **Task.** Design the UX and UI of the whole MVP (`design-feature` at project scale) for a portrait, one-handed mobile simulation.
>
> **Read first.** `docs/GAME_PLAN.md` (§1.2, §1.4, §2, §4.3, Phase 3), approved `01-systems-spec.md`, `02-architecture.md`, `03-content-catalogue.md`; sketches in `wiki/docs/references/assets/`.
>
> **Produce:** `docs/design/05-ux-ui-spec.md`, mockups in `docs/design/ux/`, `docs/design/06-design-system.md`; list every text for the writer, who writes `docs/design/07-ui-copy.md`.
>
> **Constraints.** Abstract geometric style; ≤ 5 live numbers on the main screen; never color alone; 48 dp; AA; dynamic type; reduce motion; every command has a control and every SimEvent a presentation; first gene ≤ 60 s.

### A.4 Phases 4–9

- **Phase 4, team lead:** specs from the Mos template; writer fills Copy, designer fills Design.
- **Phases 5–6:** `ship-feature` per spec: Developer A `implement`; Developer B `code-review` (≤ 3 rounds); QA `test-feature` (≤ 3 rounds); merge; run-log entry.
- **Phase 7, Game Content Designer:** tune data only against E2–E8.
- **Phase 8:** QA `test-exploratory`; designer `design-review`; writer `review`; fixes through `fix-feature`.
- **Phase 9, team lead:** `app-privacy-policy`; writer store texts; Julia uploads.

---

## Appendix B — Traceability to wiki C01–C25

| Wiki decision | How the MVP honors it |
|---|---|
| C01 Environment + organisms interacting | Regions × populations; §3.6 |
| C02 Regional, relatively stable conditions | 3 dials per region |
| C03 Temperature, ease of movement, abundance | Temperature, Terrain, Food |
| C04 Conditions slower than resources | Dials vs. food stock |
| C05 Disasters, sea level | Event deck; routes that close and open (sea level itself later) |
| C06 Resources needed; favorable mutations improve access | Need, reach, fit |
| C07 Competition; favorable areas outgrow resources | Proportional food split; capacity; crash (spike scenario a) |
| C08 Autonomous nature; climate and geography change | Climate schedule, shifts, route events; automatic migration |
| C09 No player world editing | No such command; test |
| C10 Player controls mutations; game-driven ones too | Bought genes; free mutations; rival AI |
| C11 Branching discovery; combination | Hidden branches; combination genes |
| C12 Development across generations | Development time; dropping |
| C13 Elemental origins concern genetics | Origin: bias + exclusive ability |
| C14 Reproduce, spread, die naturally | Growth rule, migration, natural death rate |
| C15 Environmental energy | Food from the region's Food dial |
| C16 Common scenario, no initial life, player introduces it | One fixed world, empty; player places life; rivals arrive later |
| C17 Observable accelerated geology | Epochs, climate schedule, route changes with warnings |
| C18 Grouping by similarity and benefit; society level | Cooperation → cohesion; society |
| C19 Trait vocabulary | Agility → Mobility; physique → Strength; intelligence; needs → food |
| C20 Society milestone; genetics unlocks culture | Stage 3 (culture itself later) |
| C21 Genetics = capabilities; culture = their use | Genes vs. society (culture system later) |
| C22 Civilization definition | Knowledge accumulated beyond lifetimes + cohesion (coordination) + intelligence (autonomy) |
| C23 Civilization without sexual reproduction | No reproduction modes in the MVP |
| C24 Survive and prosper; civilization and longevity leaderboard | Fixed era; score; local leaderboard |
| C25 Minimum population matters for species | Complex life stage gate |

---

## Appendix C — Glossary

| Term | Meaning |
|---|---|
| Region | A zone with 3 dials (Temperature, Terrain, Food) and a food stock |
| Route | A link between two regions; open or closed |
| Species | The player's, or one of 2 rivals; one gene set each |
| Population | A species' organisms in one region |
| Trait / social gene | One of the 8 stats with levels (6 traits + Cooperation, Communication) |
| Gene (tree node) | Something the player buys in a tree; raises a trait level or gives an ability |
| Origin ability | The one exclusive ability each origin gives |
| EP | Evolution Points, spent on genes |
| Fit / Reach | How well a population suits a region / how much of its food it can get to |
| Upkeep | Food cost of carrying genes |
| Tick / Epoch / Era | Simulation step / unit shown to the player / one full run |
| Stage | Cells, Complex life, Society, Civilization |
| Cohesion / Knowledge | How well the society holds together / its accumulated knowledge |
| Gate (Gx) | An approval point at the end of a phase |
| OI / CR | Open issue / change request |
