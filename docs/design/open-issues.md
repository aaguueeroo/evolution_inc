---
type: register
document: D1.5 open issues
status: open
owner: Game Systems Designer (phase 1); team lead decides or forwards
date: 2026-12-05
inputs:
  - docs/GAME_PLAN.md §2–§6
  - docs/design/01-systems-spec.md, 02-architecture.md, 01a-spike-report.md
---

# Open issues

Questions raised by the design, each with a recommended answer. **Decider:** *Julia* when the answer changes the approved core, a pillar or what the player experiences at the end of a run; otherwise *team lead* (plan §7.3), or the phase named. Until decided, the spec follows the recommendation.

## Summary

| ID | Question | Recommendation | Decider |
|---|---|---|---|
| OI-01 | Does reaching Civilization end the run? | No: celebrate, offer "End the era now" or "Keep going"; continuing adds epochs survived | **Julia** |
| OI-02 | How should the score rank advancement against longevity, and what tier does a species get that reached Society and then died out? | Stage dominates (a higher stage always outranks a lower one); epochs and peak population rank runs within a stage. Society-then-extinct is tier Extinct, its stage still scores | **Julia** |
| OI-03 | EP from population uses `sqrt` instead of `log10` | Accept (determinism across devices) | Team lead |
| OI-04 | Competition gains a gather share (`GATHER_SHARE`) | Accept (spike F1) | Team lead |
| OI-05 | Reach means "food costs 1/α to gather here", not "share of the stock it can reach" | Accept (spike F3) | Team lead |
| OI-06 | Thermally stressed populations also migrate (core rule §2.3 says "hungry") | Accept: push = 1 − fed × fit | **Julia** (confirm; changes a sentence of the core rule) |
| OI-07 | Pause, resume and speed are app controls, not simulation commands | Accept | Team lead |
| OI-08 | Pipeline order differs from plan §3.7 | Accept spec §7.1 | Team lead |
| OI-09 | Rivals raise trait levels directly (no trees, no EP) | Accept | Team lead |
| OI-10 | Accepted free mutations develop without a slot; drawbacks are a closed list of three kinds | Accept | Team lead |
| OI-11 | Populations at capacity are always partly hungry; how is that shown? | The snapshot gives a fed band (thriving, at capacity, starving) relative to σ*; the UI shows bands, not raw hunger | Team lead → phase 3 |
| OI-12 | Where do content texts live? | Inline `{en, es}` in content JSON; UI chrome in ARB | Team lead |
| OI-13 | Drop details | Effect and upkeep stay until the drop completes; no cancel; origin bias and combination genes cannot be dropped | Team lead |
| OI-14 | How does an origin "give a start region"? | Its `startRule` filters regions; the player picks one of them | Team lead |
| OI-15 | When do rivals arrive? | First epoch with `epoch ≥ minEpoch` and `stage ≥ minStage`, at the latest at `maxEpoch`; warned one epoch ahead | Team lead (values: phase 2) |
| OI-16 | Is the local climate shift a deck event? | No: a rule every `SHIFT_EVERY_EPOCHS` (ENV-2); the ~10 events are deck and scheduled ones | Team lead |
| OI-17 | Events start and end only at epoch boundaries | Accept | Team lead |
| OI-18 | Thermal genes vs. one-epoch warnings | Content guideline: thermal genes develop within about one epoch | Phase 2 (content) |
| OI-19 | Saves across content versions | Same major: resume with new numbers; new major: record a leaderboard entry and clear the slot | Team lead |
| OI-20 | Population units on screen | Abstract units in the sim; phase 3 picks the display scale | Team lead → phase 3 |
| OI-21 | Incumbent advantage from `MIG_MARGIN` (spike F6) | Keep; watch "first mover takes all" in the batch runs | Team lead → phase 2 |
| OI-22 | How far does determinism go? | Bit-identical for the same engine and content; no promise across engine or content versions | Team lead |
| OI-23 | Architecture deviations from plan §6 | Accept (list below) | Team lead |
| OI-24 | Cooperation's "less loss in crowded regions" | Implemented as fewer hunger losses | Team lead |
| OI-25 | Phase 0 vault project is missing | **Resolved 2026-12-05:** created by the secretary while phase 1 ran | Team lead (phase 0, D0.4) |

## Details

### OI-01 — Does reaching Civilization end the run? (Julia)

**Context.** The core says a run ends at extinction, at era end, or when the player ends it (§2.6), and that Civilization is "recorded as reached even if the species later dies out" (§3.5). It does not say whether Civilization itself ends the run.

**Options.** (a) Civilization ends the run as a victory. (b) The run continues to era end; the player may end it.

**Recommendation: (b), with a moment.** Show a celebration with two choices, "End the era now" and "Keep going". Continuing adds epochs survived (score) and keeps the era a complete story; ending early is always allowed. It needs no new end condition (the core's three stay as they are).

### OI-02 — Score: advancement vs. longevity; the Society-then-extinct tier (Julia)

**Context.** Score = epochs survived + stage reached + peak population, weights set in phase 2 (D-16). The weights decide a philosophy: can a long-lived Survivor outrank a short-lived Society? C24 names both "civilization advancement and longevity".

**Recommendation.** **Stage dominates:** `W_STAGE` steps larger than the most that epochs and peak population can add, so the leaderboard reads by stage first and by longevity and size within a stage. **Tier:** a species that reached Society and then died out is *Extinct* (spec END-4), but its stage still counts in the score. Civilization is the only tier kept after extinction, as §3.5 says.

### OI-03 — `sqrt` instead of `log10` in EP income

`log` comes from the platform math library and can differ by the last bit between iOS, Android, macOS and CI; golden-trace and replay tests would then fail on some machines. `sqrt` is exact under IEEE 754 and keeps the intent (diminishing returns from population). Phase 2 tunes `K_EP` for the new curve.

### OI-04 — Gather share in competition

Without it, a region whose stock was drained stays at zero forever (spike F1). It is one constant inside the competition rule; no new system. It also sets how deep crashes go (spike F2), which makes it the main dial for "favorable areas outgrow their resources" (C07).

### OI-05 — Reach is a gather cost

The literal reading ("share of the food it can get to") makes a lone species on rough terrain *better* off (spike F3). As a gather cost it always hurts, scales carrying capacity with reach, and reads clearly: "Reach 60%: food costs 1.7× to gather here". The writer and designer phrase it in phase 3.

### OI-06 — Stressed populations migrate too (Julia, confirm)

**Context.** The core rule (§2.3) ends with "hungry populations migrate to neighboring regions". The spike showed that a population suffering from cold is *not* hungry (its births fall, so its food lasts), so it never leaves even when a better region is next door (spike F4).

**Recommendation.** Push = 1 − fed × fit: hungry **or** thermally stressed populations move toward better places. It serves C08 (climate forces organisms to move) and makes climate shifts visible on the map. One rule, no new parameter.

### OI-07 — Pause, resume and speed are not simulation commands

They change no simulation state; keeping them out of the command log keeps saves and replays independent of how fast someone played. Plan §6.3 listed them as commands; the app scheduler owns them (architecture §13.3).

### OI-08 — Pipeline order

Spec §7.1 groups the epoch-boundary work (events, shifts, offers, rival decisions happen only at boundaries) and runs predation before competition, so the predator's prey food lowers its claim on the stock instead of feeding it twice. Both read start-of-tick sizes, so neither order gives an advantage.

### OI-09 — Rivals evolve trait levels

A second economy (EP, trees) for the AI would double the rules for no visible gain. Rivals raise one trait level at a time, chosen by one scoring rule (RIV-3) that counts upkeep, plus free mutations (C10).

### OI-10 — Free mutations

An accepted gene develops like a bought one (C12) but needs no slot, so an offer is never unanswerable because the player is busy. Drawbacks are a closed list (upkeep surcharge, timed modifier, one-off population loss) so the content designer composes them from data.

### OI-11 — Hunger at capacity

With the core's growth law a population at capacity settles about a quarter hungry (spike F5); "hunger" deaths never stop. If the UI shows raw hunger, every healthy population looks like it is starving. Recommendation: the snapshot carries a fed band computed in the simulation, relative to the equilibrium σ*: *thriving*, *at capacity*, *starving*; the UI shows the band.

### OI-12 — Content texts

Inline `{ "en": …, "es": … }` keeps a gene's data and words in one place for the content designer and the writer, and the content test checks both languages are present (V-16). UI chrome stays in ARB files.

### OI-13 — Drop details

One rule keeps it simple: a dropping gene works and costs until the drop completes; then it is gone and can be bought again. No cancel. The origin bias is not a gene and cannot be dropped; combination genes have no trait level to drop (§3.3 drops "the top level of a trait").

### OI-14 — Start region

§2.2 says the origin "gives a start region"; P3 says the player "picks an origin and a start region". Both hold if the origin restricts the choice (a region filter in `origins.json`) and the player picks among the matching regions; the content test guarantees at least one.

### OI-15 — Rival arrival

Arrival depends on progress (stage) so rivals do not ambush a struggling start, with an epoch window so they always arrive "mid-game" (§2.5). Values come from phase 2.

### OI-16 — Local climate shifts

Plan §3.4 lists "local climate shift" both as a driver (every `k_shiftEvery` epochs) and among the ~10 events. It is specified as a rule (ENV-2) so it happens on a steady rhythm; it shows in the log as `ConditionsChanged`. The ~10 events are the deck and scheduled ones.

### OI-17 — Event timing

Events start and end at epoch boundaries only: one warning rule (one epoch ahead) for everything, and a world that changes on a readable rhythm (slow layer, C04).

### OI-18 — Thermal genes and warnings (phase 2 input)

A climate reversal completes in about 150 ticks in the spike, and big events are warned one epoch ahead. If a thermal gene takes longer than about an epoch to develop, a warned ice age cannot be answered. Guideline for phase 2: thermal genes develop within about one epoch (Water's ability halves it).

### OI-19 — Saves across content versions

Ids never change once released, so a balance patch can resume a run with the new numbers. Only a major content version (an id removed) makes a save unresumable; then the run is scored from its saved records and the slot is cleared (architecture §11.3).

### OI-20 — Population units

The simulation uses abstract population units. How they are displayed (e.g. "12.4k", circle sizes by log population) is a phase 3 decision.

### OI-21 — Incumbent advantage

`MIG_MARGIN` means a region held by one species is invaded only when it is clearly better (spike F6). It rewards spreading early and gives Mobility a role even on open maps. Risk: "first mover takes all". The batch runs in phase 2 should report how often a rival is locked out of the map, and phase 7 can lower the margin.

### OI-22 — Determinism scope

Contract (architecture §10): same engine version, content hash, seed, origin and command log ⇒ the same run, bit for bit. With only exact arithmetic in `lib/sim`, runs should also match across platforms, but no test runs on devices. Saves never move between devices and the leaderboard is local, so nothing depends on cross-device equality.

### OI-23 — Architecture deviations from plan §6

| Plan §6 | Architecture | Reason |
|---|---|---|
| `Region *-- Population` | `Species *-- Population`, by region id | World state then holds only what the player can never change, so "no command edits the world" is a type-level fact (architecture §6.2). |
| `Population.fed`, `.stress` fields | Derived each tick | One source of truth. |
| `World.globalClimate` field | Derived from active climate events | One source of truth. |
| `StartRun`, `SetSpeed`, `Pause`, `Resume` commands | `Simulation.newRun` parameters; app scheduler controls | OI-07. |
| One random stream | One seed, four named streams | A new draw in one system never shifts another's randomness, so content changes stay local. |
| Save `{schemaVersion, contentVersion, seed, rngState, tick, runState}` | Same, plus `contentHash`, `engineVersion` and the command log | Detects content drift; allows replay and bug reproduction. |
| `RivalDef` AI weights | `ai: {thinkEveryEpochs, noise, traits}` | The scoring rule needs only these (RIV-3). |

### OI-24 — Cooperation

Plan §3.3: "less loss in crowded regions". A crowded region is a hungry region, so Cooperation reduces hunger losses (GROW-2). No second crowding measure enters the ecology; crowding is used only by plague.

### OI-25 — Vault project missing

`AGENTS.md` points to `/Users/julia/Documents/Claude OS/Projects/Evolution Inc/00_AGENTS/company.md` and the role briefs, but that folder does not exist (phase 0, D0.4). Phase 1 used the plan and the repository instead. The secretary's `project-setup` should create it before phase 2 briefs point to it.

**Resolved 2026-12-05.** The secretary created the folder (company.md, role briefs for every role including both project agents) while phase 1 was running.
