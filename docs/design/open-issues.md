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

Status after review round 1 (2026-12-05): the team lead decided every team-lead issue as recommended; OI-01, OI-02 and OI-06 go to Julia at G1; OI-18 goes to phase 2 as a content guideline. OI-26..OI-29 record the team lead's decisions on review findings.

| ID | Question | Answer (or recommendation, while open) | Status |
|---|---|---|---|
| OI-01 | Does reaching Civilization end the run? | No: celebrate, offer "End the era now" or "Keep going"; continuing adds epochs survived | Decided — Julia (G1), 2026-12-05 |
| OI-02 | How should the score rank advancement against longevity, and what tier does a species get that reached Society and then died out? | Stage first: a higher stage always outranks a lower one; epochs and peak population rank runs within a stage. Society-then-extinct is tier Extinct, its stage still scores | Decided — Julia (G1), 2026-12-05 |
| OI-03 | EP from population uses `sqrt` instead of `log10` | Accepted (determinism across devices) | Decided — team lead, 2026-12-05 |
| OI-04 | Competition gains a gather share (`GATHER_SHARE`) | Accepted (spike F1) | Decided — team lead, 2026-12-05 |
| OI-05 | Reach means "food costs 1/α to gather here", not "share of the stock it can reach" | Accepted (spike F3) | Decided — team lead, 2026-12-05 |
| OI-06 | Should thermal stress, not only hunger, make populations migrate? (core rule §2.3: "hungry populations migrate") | Yes: hungry or stressed populations migrate (push = 1 − fed × fit). The approved core rule now reads "hungry or stressed populations migrate" | Decided — Julia (G1), 2026-12-05 |
| OI-07 | Pause, resume and speed are app controls, not simulation commands | Accepted | Decided — team lead, 2026-12-05 |
| OI-08 | Pipeline order differs from plan §3.7 | Accepted (spec §7.1, as revised in round 1) | Decided — team lead, 2026-12-05 |
| OI-09 | Rivals raise trait levels directly (no trees, no EP) | Accepted | Decided — team lead, 2026-12-05 |
| OI-10 | Accepted free mutations develop without a slot; drawbacks are a closed list of three kinds | Accepted; acceptance re-checks eligibility (round 1) | Decided — team lead, 2026-12-05 |
| OI-11 | Populations at capacity are always partly hungry; how is that shown? | Accepted: the snapshot gives a fed band (thriving, at capacity, starving) relative to σ*; phase 3 sets the band edges and the display | Decided — team lead, 2026-12-05 |
| OI-12 | Where do content texts live? | Accepted: inline `{en, es}` in content JSON; UI chrome in ARB | Decided — team lead, 2026-12-05 |
| OI-13 | Drop details | Accepted: effect and upkeep stay until the drop completes; no cancel; origin bias and modifier-only genes cannot be dropped; a drop clears the gene's surcharge | Decided — team lead, 2026-12-05 |
| OI-14 | How does an origin "give a start region"? | Accepted: its `startRule` filters regions; the player picks one of them | Decided — team lead, 2026-12-05 |
| OI-15 | When do rivals arrive? | Accepted: first epoch with `epoch ≥ minEpoch` and `stage ≥ minStage`, at the latest at `maxEpoch`; warned one epoch ahead; values in phase 2 | Decided — team lead, 2026-12-05 |
| OI-16 | Is the local climate shift a deck event? | Accepted: no, a rule every `SHIFT_EVERY_EPOCHS` (ENV-2) | Decided — team lead, 2026-12-05 |
| OI-17 | Events start and end only at epoch boundaries | Accepted | Decided — team lead, 2026-12-05 |
| OI-18 | Thermal genes vs. one-epoch warnings | Content guideline for phase 2: thermal genes develop within about one epoch | Sent to phase 2 (content), 2026-12-05 |
| OI-19 | Saves across content versions | Accepted: same major resumes with new numbers; new major (including any change of `TICKS_PER_EPOCH` or `EPOCHS_PER_ERA`) records a leaderboard entry and clears the slot | Decided — team lead, 2026-12-05 |
| OI-20 | Population units on screen | Accepted: abstract units in the sim; phase 3 picks the display scale | Decided — team lead, 2026-12-05 |
| OI-21 | Incumbent advantage from `MIG_MARGIN` (spike F6) | Accepted as "keep and watch"; **premise changed in round 1:** growth-based migration lets a better competitor invade, so incumbents no longer keep a region they would lose; nothing special to watch | Decided — team lead, 2026-12-05 |
| OI-22 | How far does determinism go? | Accepted: bit-identical for the same engine and content; no promise across engine or content versions | Decided — team lead, 2026-12-05 |
| OI-23 | Architecture deviations from plan §6 | Accepted (list below, one row added in round 1) | Decided — team lead, 2026-12-05 |
| OI-24 | Cooperation's "less loss in crowded regions" | Accepted: fewer hunger losses | Decided — team lead, 2026-12-05 |
| OI-25 | Phase 0 vault project is missing | **Resolved 2026-12-05:** created by the secretary while phase 1 ran | Resolved |
| OI-26 | What happens to a command submitted while paused? | It takes effect at once, without advancing time (a gene bought while paused shows as developing); nothing is lost on save | Decided — team lead, 2026-12-05 |
| OI-27 | Can a deck event be drawn or warned at the last boundary? | Never draw or warn a deck event that cannot start before the era ends | Decided — team lead, 2026-12-05 |
| OI-28 | Can the trickle exemption (MIG-6) feed a predator? | Closed by the growth-based migration fix; documented | Decided — team lead, 2026-12-05 |
| OI-29 | What does "worse in crowded regions" mean in practice? | "Worse in regions at capacity"; noted in the spec for phase 2 | Decided — team lead, 2026-12-05 |
| OI-30 | Founder cap is per flow, not per destination | Keep; phase 5 scenario test for simultaneous founding | Team lead → phase 5 |
| OI-31 | How does the gene sheet show a gene's effects? | Every effect with its number, generated from data, side effects included (e.g. "Births −10%"); good when / bad when carry no numbers | Decided — team lead (phase 2 review), 2026-12-05 → phase 3 |
| OI-32 | How does the UI say a combination gene is permanent? | A "Permanent" line built by a UI template from data, listing the parents it locks; no content field | Decided — team lead (phase 2 review), 2026-12-05 → phase 3 |
| OI-33 | Event warnings say "this region": what does the event log show? | Log lines and banners name the region (`banner.eventWarned`, `banner.inRegion`; UX-12) | Resolved — phase 3, 2026-12-05 |
| OI-34 | Temperatures −3 and +3 have no dial name | Glacial (−3) and Infernal (+3), the same word in English and Spanish (UX-09, UI copy §6) | Resolved — phase 3, 2026-12-05 |
| OI-35 | Trait names are too long for narrow chips | Heat / Calor and Cold / Frío only where space is tight; elsewhere icon + full name; screen readers always get the full name (UX-10) | Resolved — phase 3, 2026-12-05 |
| OI-36 | Labels for good when / bad when | "Good when / Bad when", "Conviene / No conviene" | Decided — team lead (phase 2 review), 2026-12-05 → phase 3 |
| OI-37 | Texts that contain tunable numbers | Listed in the balance report (§9); every tuning pass checks them against the data | Decided — team lead (phase 2 review), 2026-12-05 → phases 3 and 7 |
| OI-38 | How hard should Civilization be? | Keep the v1.1 difficulty (scripted competent 94%); set the final one in phase 7 from playtests and fix any origin gap it exposes (balance report §5.1–5.2). Phase 7 batch: competent 93%, origins within ±6 (`04c`). **2026-12-22: the player chooses (CR-08)**; that difficulty is Gentle, Normal and Harsh go beyond | Resolved — Julia (plan of 2026-12-22), values by the Game Content Designer |
| OI-39 | How dangerous should survival be? | Keep it gentle now (only idle or very spread-out play dies out); decide in phase 7 playtests whether to use the §5.3 levers. Phase 7 batch: only idle play dies out (4%). **2026-12-22: the player chooses (CR-08)**; Normal carries real danger, Gentle stays as it was | Resolved — Julia (plan of 2026-12-22), values by the Game Content Designer |
| OI-40 | Light theme? | Dark only in the MVP; a light theme only if players ask (UX-13) | Decided — Julia (G3), 2026-12-05 |
| OI-41 | Air reaches Civilization far less often than the other origins on the real engine (E6) | The cause was the wide build on open ground, which the batch played for Air without reading gene previews; Air tall was 97%. Mobility upkeep 0.08 → 0.05 and a preview-reading script: Air 88%, all origins within ±6 (`04c-balance-report-v2.md`). Playtests check whether people fall into the same trap | Resolved — team lead (phase 7), 2026-12-07 |
| OI-42 | Do the stage bonuses become pickups too (CR-07)? | No, they stay automatic: they belong to the species, not to a region, they are large, and the stage has its own moment | Decided — Game Systems Designer, 2026-12-22 (Julia away) |
| OI-43 | Pickups draw random numbers inside an epoch, against «only at boundaries» (spec §7.2) | Accepted for this system only: its stream is its own and only EP depends on it. Drawing at boundaries would bunch pickups or need a saved plan | Decided — Game Systems Designer, 2026-12-22 (Julia away) |
| OI-44 | Must collecting late cost EP? | No: the lifetime never exceeds the rhythm (V-20), so automatic collection at the last moment gives full value | Decided — Game Systems Designer, 2026-12-22 (Julia away) |
| OI-45 | How do eras of different levels compare (CR-08)? | They don't: same formula, no multiplier (it would break «stage first»), one Best eras list per level. **Changes `08-landscape-ux.md`**, which has a single labeled list: it needs a level switch | Decided — Game Systems Designer, 2026-12-22 (Julia away) → designer |
| OI-46 | Should levels change how hard events hit? | Not as a lever: warnings state the loss in words («a quarter of each population»). Frequency is a lever. To lever magnitude, first generate those numbers in the texts from data | Decided — Game Systems Designer, 2026-12-22 (Julia away) |
| OI-47 | Air's wide build collapses against stronger rivals (0% Civilization at the first values of Normal and Harsh), so E6 fails there | Tune Normal with `rivalStrength` 0 first, or let the batch's Air answer rivals with Strength and measure again; if Air still falls, a content fix for the wide build | **Resolved — Game Content Designer, 2026-12-24 (content 0.5.0):** `rivalStrength` 0 on Normal and Harsh, Glare Flats food 3 → 4, and the batch plays Air tall. Air reaches Civilization in 67% of Normal runs (mean 77%). Its wide build is still its weakest: watch it in playtests. **Content 0.7.0:** Air 61% on Normal against a mean of 80%, outside the ±10 again (`04d` §10) |
| OI-48 | Which level do older saves and records get? | Gentle: they were played at its values. **Changes `08-landscape-ux.md`**, which shows Normal | Decided — Game Systems Designer, 2026-12-22 (Julia away) → designer |
| OI-49 | On Normal, random play should die out in 20–40% of runs, but no lever combination tried got it above 13% | It buys many genes of every kind and is well armored by accident. Reaching the target probably needs a global change (gene upkeep or cost, late events), which also moves Gentle, or a lower target for random; idle and greedy (32% extinct at the first values) measure danger better | **Decided — team lead, 2026-12-24 (Julia away): the target is dropped.** Random still dies out in 0% on Normal and nothing tried moved it without breaking competent play (`04d` §6). Danger is measured with the idle, greedy and first-time (`reader`) players instead → team lead to confirm |
| OI-60 | Should an era closed at once be ranked in Best eras (QA, 2026-12-22)? | No: an era the player closes counts from its fourth epoch (`MIN_ERA_EPOCHS` 3 epochs survived); extinction and a full era always count. The summary says why there is no rank. Stored records stay (`10-achievements.md` §5) | Decided — Game Systems Designer, 2026-12-24 (Julia away) |
| OI-61 | Are the achievements' thresholds right on the final Normal and Harsh? | Measured with the first difficulty values and before the pacing audit. Measure again once both are merged: six regions, ten genes, five regions, half the peak are content. `far_voices` drops to four regions if it stays under 5% on Normal in playtests too | **Resolved — Game Content Designer, 2026-12-24 (content 0.7.0):** measured with 60 seeds × 4 origins (`10-achievements.md` §8). Changed: `few_and_enough` ten → eleven genes; `stubborn_life` asks for three regions at the end. `far_voices` stays at five (6% guided, 19% competent on Normal) |
| OI-62 | Can older eras fill the notebook? | Partly: origins, rivals, world-wide events and seven achievements (`stubborn_life` left the list in CR-21: records don't keep the regions) come from Best eras. Genes can't (records keep how many, not which) and start empty | Decided — Game Systems Designer, 2026-12-24 (Julia away) |
| OI-63 | Which difficulty does a first-ever era start on? | Gentle, until the player has finished an era; from then on the picker remembers the last choice, and Normal is what it shows if there is none. The scripted first-time player reaches Civilization in 40% of Gentle runs and 5% of Normal ones (04d) | Decided — team lead, 2026-12-24 (Julia away) |

## Details

### OI-01 — Does reaching Civilization end the run? (Julia)

**Decided by Julia at G1 (2026-12-05): the recommendation below.**

**Context.** The core says a run ends at extinction, at era end, or when the player ends it (§2.6), and that Civilization is "recorded as reached even if the species later dies out" (§3.5). It does not say whether Civilization itself ends the run.

**Options.** (a) Civilization ends the run as a victory. (b) The run continues to era end; the player may end it.

**Recommendation: (b), with a moment.** Show a celebration with two choices, "End the era now" and "Keep going". Continuing adds epochs survived (score) and keeps the era a complete story; ending early is always allowed. It needs no new end condition (the core's three stay as they are).

### OI-02 — Score: advancement vs. longevity; the Society-then-extinct tier (Julia)

**Decided by Julia at G1 (2026-12-05): the recommendation below.**

**Context.** Score = epochs survived + stage reached + peak population, weights set in phase 2 (D-16). The weights decide a philosophy: can a long-lived Survivor outrank a short-lived Society? C24 names both "civilization advancement and longevity".

**Recommendation.** **Stage dominates:** `W_STAGE` steps larger than the most that epochs and peak population can add, so the leaderboard reads by stage first and by longevity and size within a stage. **Tier:** a species that reached Society and then died out is *Extinct* (spec END-4), but its stage still counts in the score. Civilization is the only tier kept after extinction, as §3.5 says.

### OI-03 — `sqrt` instead of `log10` in EP income

`log` comes from the platform math library and can differ by the last bit between iOS, Android, macOS and CI; golden-trace and replay tests would then fail on some machines. `sqrt` is exact under IEEE 754 and keeps the intent (diminishing returns from population). Phase 2 tunes `K_EP` for the new curve.

### OI-04 — Gather share in competition

Without it, a region whose stock was drained stays at zero forever (spike F1). It is one constant inside the competition rule; no new system. It also sets how deep crashes go (spike F2), which makes it the main dial for "favorable areas outgrow their resources" (C07).

### OI-05 — Reach is a gather cost

The literal reading ("share of the food it can get to") makes a lone species on rough terrain *better* off (spike F3). As a gather cost it always hurts, scales carrying capacity with reach, and reads clearly: "Reach 60%: food costs 1.7× to gather here". The writer and designer phrase it in phase 3.

### OI-06 — Should thermal stress also make populations migrate? (Julia)

**Decided by Julia at G1 (2026-12-05): the recommendation below.**

**Context.** The core rule (§2.3) ends with "hungry populations migrate to neighboring regions" (push = 1 − fed). The spec recommends "hungry **or** thermally stressed populations migrate" (push = 1 − fed × fit). Round 1 of the review showed that the first report overstated the case: the run that "stayed stuck" was stuck because of a founding minimum, since fixed (spike F4). With today's migration rule (move toward faster growth, spike F10), the evidence is (spike F11, check `push`):

| Case | Hunger only (core) | Hunger or stress (recommended) |
|---|---|---|
| Ice age, cold-adapted species next door (Cold 2) | Takes over; warm species left 18.3 at t = 450, 0 at t = 550 | Takes over faster; 11.3 at t = 450, 0 at t = 550 |
| Same, cold-adapted species itself stressed (Cold 1) | 26.8 left at t = 450 | 7.1 left at t = 450 |
| **Fed but shrinking**: fully fed, losing more to cold than it gives birth to, next to an empty mild region | Never leaves; dies in place (4.1 at t = 150, 0 at t = 600) | Moves and settles the mild region (98.8) |

**The trade-off.** The core wording is simpler and already lets climate shifts redistribute species. Adding stress (1) makes climate refugees move faster (table above), which makes climate shifts more visible on the map, and (2) removes a trap where a well-fed population freezes to death next to a better region, which players would read as a bug ("why didn't they move?", pillar P2). It costs one changed sentence in the core rule and no new parameter. At rest it changes nothing: flows fade either way.

**Recommendation: hunger or stress.** If Julia keeps the core wording, MIG-1 changes one line and the fed-but-shrinking case becomes a known behavior for the tutorial and the "Why?" UI to explain.

### OI-07 — Pause, resume and speed are not simulation commands

They change no simulation state; keeping them out of the command log keeps saves and replays independent of how fast someone played. Plan §6.3 listed them as commands; the app scheduler owns them (architecture §13.3).

### OI-08 — Pipeline order

Spec §7.1 groups the epoch-boundary work (events, shifts, offers, rival decisions happen only at boundaries) and runs predation before competition, so the predator's prey food lowers its claim on the stock instead of feeding it twice. Both read start-of-tick sizes, so neither order gives an advantage.

### OI-09 — Rivals evolve trait levels

A second economy (EP, trees) for the AI would double the rules for no visible gain. Rivals raise one trait level at a time, chosen by one scoring rule (RIV-3) that counts upkeep, plus free mutations (C10).

### OI-10 — Free mutations

An accepted gene develops like a bought one (C12) but needs no slot, so an offer is never unanswerable because the player is busy. Drawbacks are a closed list (upkeep surcharge, timed modifier, one-off population loss) so the content designer composes them from data. Round 1: accepting re-checks eligibility (the player may have bought the gene, dropped its parent or filled its trait since the offer); a failed re-check rejects the command with its reason and withdraws the offer.

### OI-11 — Hunger at capacity

With the core's growth law a population at capacity settles about a quarter hungry (spike F5); "hunger" deaths never stop. If the UI shows raw hunger, every healthy population looks like it is starving. Recommendation: the snapshot carries a fed band computed in the simulation, relative to the equilibrium σ*: *thriving*, *at capacity*, *starving*; the UI shows the band.

### OI-12 — Content texts

Inline `{ "en": …, "es": … }` keeps a gene's data and words in one place for the content designer and the writer, and the content test checks both languages are present (V-16). UI chrome stays in ARB files.

### OI-13 — Drop details

One rule keeps it simple: a dropping gene works and costs until the drop completes; then it is gone and can be bought again. No cancel. The origin bias is not a gene and cannot be dropped; combination genes and other modifier-only genes have no trait level to drop (§3.3 drops "the top level of a trait"), so they are permanent once owned. A drop clears the gene's free-mutation surcharge; buying it again gives a normal gene.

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

Ids never change once released, so a balance patch can resume a run with the new numbers. Only a major content version (an id removed or renamed, or a change of `TICKS_PER_EPOCH` or `EPOCHS_PER_ERA`, which would change what the saved epoch numbers mean) makes a save unresumable; then the run is scored from its saved records and the slot is cleared (architecture §11.3).

### OI-20 — Population units

The simulation uses abstract population units. How they are displayed (e.g. "12.4k", circle sizes by log population) is a phase 3 decision.

### OI-21 — Incumbent advantage

Decided as recommended ("keep; watch in batch runs"). **Premise changed in round 1.** With the first migration rule, a region held by one species was invaded only when it *looked* clearly better, so a less efficient species that arrived first kept it forever (spike F6, first run). Migration now compares the growth a newcomer would get (spike F10); a better competitor's newcomers grow in the incumbent's region, so it invades and wins (open map: the efficient species now takes every region). `MIG_MARGIN` only filters negligible gaps. Mobility still buys a head start, which is the edge worth keeping.

### OI-22 — Determinism scope

Contract (architecture §10): same engine version, content hash, seed, origin and command log ⇒ the same run, bit for bit. With only exact arithmetic in `lib/sim`, runs should also match across platforms, but no test runs on devices. Saves never move between devices and the leaderboard is local, so nothing depends on cross-device equality.

### OI-23 — Architecture deviations from plan §6

| Plan §6 | Architecture | Reason |
|---|---|---|
| `Region *-- Population` | `Species *-- Population`, by region id | World state then holds only what the player can never change, so "no command edits the world" is a type-level fact (architecture §6.2). |
| `Population.fed`, `.stress` fields | Derived each tick | One source of truth. |
| `World.globalClimate` field | Derived from active climate events | One source of truth. |
| `StartRun`, `SetSpeed`, `Pause`, `Resume` commands | `Simulation.newRun` parameters; app scheduler controls | OI-07. |
| One random stream | One seed; named streams `climate`, `events`, `offers`, and one per rival seeded by its id (round 3) | A new draw in one system never shifts another's randomness, so content changes stay local; per-rival streams make the relabel property hold for rivals. |
| Save `{schemaVersion, contentVersion, seed, rngState, tick, runState}` | Same, plus `contentHash`, `engineVersion` and the command log | Detects content drift; allows replay and bug reproduction. |
| `RivalDef` AI weights | `ai: {thinkEveryEpochs, noise, traits}` | The scoring rule needs only these (RIV-3). |
| `lib/sim/model/` for definitions and run state | `content/defs/` (definitions), `state/` (run state, internal), `rules/` (pure formulas shared by systems and previews) | Definitions and state change for different reasons and are owned by different people; shared formulas in one place keep previews and systems from drifting apart. |
| Commands applied in tick step 1 | Applied by `submit` between ticks (OI-26) | Commands work while paused; no queue to save. |

### OI-24 — Cooperation

Plan §3.3: "less loss in crowded regions". A crowded region is a hungry region, so Cooperation reduces hunger losses (GROW-2). No second crowding measure enters the ecology; crowding is used only by plague.

### OI-25 — Vault project missing

`AGENTS.md` points to `/Users/julia/Documents/Claude OS/Projects/Evolution Inc/00_AGENTS/company.md` and the role briefs, but that folder does not exist (phase 0, D0.4). Phase 1 used the plan and the repository instead. The secretary's `project-setup` should create it before phase 2 briefs point to it.

**Resolved 2026-12-05.** The secretary created the folder (company.md, role briefs for every role including both project agents) while phase 1 was running.

### OI-26 — Commands while paused (decided, team lead)

**Decision.** While paused, commands still take effect right away, without advancing time, so a gene bought while paused shows as developing at once; queued commands must not be lost on save.

**How the spec implements it.** Every moment between two ticks is a tick boundary, so `submit` applies every command at once, paused or not (spec CMD, architecture §6.1). Nothing ever waits in a queue, so the save has nothing pending to store; replay applies each logged command just before the tick it was logged with. If the team lead prefers an explicit queue that is also saved, the change is local to `Simulation.submit` and the save format.

### OI-27 — Deck events at the last boundary (decided, team lead)

Never draw or warn a deck event that cannot start before the era ends. Spec EVT-2 condition 6: a warned draw needs `e + 1 ≤ EPOCHS_PER_ERA − 1`; an unwarned draw starts at once and is always in time. Rival warnings are bounded by V-14, scheduled events by ENV-3's clamp.

### OI-28 — Predation trickle (decided, team lead)

The MIG-6 exemption keeps a sub-`P_MIN` population alive while migrants keep arriving, which could have let a predator feed on a perpetual trickle of prey. Closed by the round-1 migration rule: a destination is chosen by the growth a migrant would get there, predation included (spec MIG-2), so no flow goes into a region where the predator keeps prey declining unless the source is declining even faster, which cannot last. Not exercised by the spike (it has no predator); the phase 5 scenario tests should include it.

### OI-29 — Crowding means "at capacity" (decided, team lead)

Every food-limited population settles at the same fed ratio σ*, so crowding (claims over available food) is about `1 / σ*` in every region at capacity, whatever its size. A crowding-scaled plague therefore hits every settled region about equally and spares regions still growing. Noted in spec COMP-5 for phase 2.


### OI-30 — Founder cap per flow, not per destination (phase 5)

Final review, round 3: two source regions or two species founding the same empty region in one tick each get the full founder cap (11.9 founders where one cap allows about 7 in the reviewer's hub test). Harmless there, since the founders were fully fed the next tick. **Decided — team lead, 2026-12-05:** keep the per-flow cap; phase 5 adds a scenario test for simultaneous founding, and the cap is split across flows only if that test shows harm.


### OI-31 to OI-37 — Phase 3 inputs from the phase 2 review (round 1)

Recorded by the Game Content Designer from the review of the content catalogue (writer and Game Systems Designer). OI-31, OI-32, OI-36 and OI-37 are team-lead decisions; OI-33, OI-34 and OI-35 are inputs for the phase 3 designer and writer, with the recommendation in the summary table.

- **OI-31 Gene sheet effects.** The writer removed every number from good when / bad when, because a number in prose goes stale with each tuning pass. The gene sheet shows the effects instead, generated from `genes.json` and `traits.json`: the trait level, its upkeep, and each modifier as a signed percentage ("Births −10%", "Migration +25%").
- **OI-32 Permanent line.** Combination genes can never be dropped, and they pin their parents and, through them, the earlier levels of each parent's trait chain (spec GENE-7). The sheet adds a line from a phase 3 UI copy template, filled with the parents' names; the content has no field for it.
- **OI-33 Region names in the log.** Deck warnings say "this region" because the card points at the region on the map; the event log has no map, so its line needs the region's name.
- **OI-34 Labels for −3 and +3.** `T_EFF_LIMIT` is 3: the Pale Crown reaches −3 in the Long Winter and the Furnace Spires +3 in the Warm Pulse. The dial names stop at Frozen and Scorching.
- **OI-35 Short trait names.** "Resistencia al calor" does not fit a narrow chip.
- **OI-36 Labels.** "Good when / Bad when"; "Conviene / No conviene".
- **OI-37 Texts with tunable numbers.** Some texts must state a number (an ability's share, a drawback's factor, an event's duration). `04-balance-report.md` §9 lists them; every tuning pass (phase 7) checks them against the data.
