---
type: report
project: Evolution Inc
document: pacing and stakes audit, difficulty levels tuned (content 0.5.0; retuned for 0.7.0 in §10)
status: ready for review (team lead); playtest pending
owner: Game Content Designer
date: 2026-12-24
inputs:
  - docs/GAME_PLAN.md §1–§4
  - docs/design/01-systems-spec.md §5.19 (CR-07), §5.20 (CR-08)
  - docs/design/04c-balance-report-v2.md, QA's first full playtest of content 0.2.0
  - tool/pacing.dart (new), tool/simulate.dart
  - assets/data/ content 0.2.0 → 0.5.0
---

# Pacing and stakes audit

## 1. Summary

**What was wrong.** After epoch 14 a first-time player had EP but no visible reason to spend it. The previews measure food and growth, so in Society the genes that win show as «Hurts». Nothing happened between the Warm Pulse and the end, idling was safe, and three of four offers looked bad.

**What changes in data.** A second Long Winter in the last third, a faster start, fewer offers, flatter late prices, two small origin corrections, and real values for Normal and Harsh.

**What data can't fix.** Two causes are rules: what a preview says (CR-09) and which gene an offer draws (CR-10). A third request gives late EP a use (CR-11). CR-09 matters most.

| Target | Before | After (content 0.5.0) | Met |
|---|---|---|---|
| Gentle: competent reaches Civilization ≥ 90% | 97% | 99% | yes |
| Normal: competent 60–80% | 55% (first values) | 77% | yes |
| Harsh: competent 30–50%, every origin above 15% | 31%, Air 0% ¹ | 46%, lowest Air 23% | yes |
| Normal: every origin within ±10 of the mean | Air 45, Fire 63, Earth 80, Water 32 | Air 67, Fire 85, Earth 73, Water 84 (−10 / +8 / −4 / +7) | yes, at the edge |
| Normal: idle dies out ≥ 50%, never before epoch 6 | 59%, earliest 12 | 52%, earliest 14 | yes, narrowly |
| Normal: random dies out 20–40% | 4% ¹ | 0% | **no: drop it (§6)** |
| E3: an affordable gene every 30–90 s | 31 / 42 / 46 s (0.2.0) | Normal 34 / 42 / 45 s, p90 ≤ 80 | yes |
| Competent ends with less than one purchase unspent | 241 EP against a price of 148 | Normal 139 against 111; Gentle 194 against 121 | **no**, closer |
| First-time player ends with less than one purchase unspent | 737 EP | Gentle 630, Normal 338 | **no: CR-09** |
| Half of the offers tempt, drawback included | 21% (competent) | 21% | **no: CR-10** |
| E7: at least 2 winning builds | 8 | 8 on every level | yes |
| E8: every change explained | yes | 0 unexplained in 538,303 | yes |

¹ Measured by the team lead on the engine branch, with the earlier scripted builds (§2).

## 2. How it was measured

`tool/pacing.dart` plays the real engine and reports each epoch. «Before» is content 0.4.0 of the engine branch: Gentle there is 0.2.0's balance plus pickups (CR-07).

| Batch | Seeds × 4 origins |
|---|---|
| New content, competent and idle, each level | 200 |
| New content, random, greedy, reader and guided, Gentle and Normal | 100 |
| New content, random, greedy and reader, Harsh (with `knowledgeNeeded` 1.35, one step before the final 1.4) | 60 |
| Before, Gentle | 100 |
| Before, Normal | 60 |
| E3, E8 and play without pickups | 60 |

The first diagnosis used 200 seeds × 4 origins × 5 policies on content 0.2.0. Exploration used 15–100 seeds. At 200 seeds one origin's rate still carries about ±6 points; at 60 seeds, ±12.

**Two new scripted players.** `reader` is a first-time player: it buys what the preview says helps, or what the stage checklist asks for, never drops, and otherwise waits. It reproduces QA's run. `guided` is the same player who is also told which genes speed knowledge or raise cohesion.

**The competent player's default builds changed.** They are now Air tall, Water wide, Fire and Earth strong (before: Air wide, Water tall). They were picked by comparing builds on Normal, so part of the improvement in E6 is better play, not better content. §5 gives all three builds, and the «before» figures without ¹ use the new defaults too.

## 3. Diagnosis: the era on content 0.2.0

First-time player (`reader`), medians. «With a reason» counts affordable genes whose preview helps, or that the next stage needs.

| Shown epoch | EP unspent (0.2.0 + pickups) | Genes affordable / with a reason | Regions |
|---|---|---|---|
| 3 | 132 | 5.5 / 0.7 | 2.7 |
| 6 | 81 | 2.3 / 0.1 | 4.5 |
| 10 | 137 | 3.0 / 0.1 | 4.4 |
| 14 | 195 | 3.4 / 0.2 | 3.6 |
| 18 | 354 | 5.1 / 1.0 | 3.6 |
| 21 | 542 | 6.2 / 1.4 | 3.5 |
| 24 | 742 | 6.5 / 1.1 | 3.1 |

| QA saw | Cause |
|---|---|
| 14–24 empty, EP piling up | Money is not the problem: 5–6 genes are affordable, about one shows a benefit. Cheaper genes made the pile bigger (831 EP in one trial). The reader buys 1.0 genes after epoch 15; the competent player buys 3.6 |
| Knowledge bar almost full, nothing said what was missing | The reader reaches Society around epoch 14 and ends near 720 of 1,000 knowledge. Far Mind or Chorus would finish it, and their preview says «Hurts», because it measures only food and growth |
| Mostly «Hurts N» offers | An offer is drawn uniformly from every eligible gene, and most are thermal or strength genes that don't help now. Drawbacks change little: 26% of cards tempt a competent player, 21% with the drawback |
| Idling is safe | Hunger never kills a species: a hungry population shrinks until it can feed itself. Only cold, heat, the predator and events can finish it, and after the first Long Winter nothing does. Idle died out in 4% of runs |
| Epochs 2–3 are waiting | 10 founders need two epochs to fill the first region; before that nothing spreads and no gene shows a benefit |
| Complex life arrives unprompted | 350 population and 2 regions come by themselves by epoch 4, whatever the player does |

**Keep the era at 24 epochs (24 minutes at 1×).** The last third lacked reasons, not time: with a second winter to answer, the competent player acts in it, and a shorter era would cut Civilization, which arrives at a median of epoch 21 on Normal.

## 4. Proposal: global data changes

They move every level, Gentle included.

| Change | Before → new | Why | Measured | Serves |
|---|---|---|---|---|
| Second Long Winter, epoch 20 ± 1 | none → added | A warned threat in the dead third: buy Cold, or lose the cold regions | Alone, in an early trial: competent late buys 3.6 → 4.0, Gentle idle dies out 5% → 18% | P1, E3 |
| Warm Pulse | epoch 18 → 15 ± 1 | Makes room for the winter; heat, then cold, asks for drops | Together with the winter | P1 |
| `pStart` | 10 → 30 | The first region fills an epoch sooner | Population at the end of epoch 3: 314 → 598 (reader) | E1 |
| `pComplex` | 350 → 450 | Keeps Complex life from coming even sooner with the faster start | Complex life at epoch 3 for 99% of competent runs | E4 |
| `kFree` | 0.3 → 0.2 | Fewer interruptions while offers are mostly bad | 7.1 → 4.6 offers per era | E3 |
| `kEp`, `kHarsh` | 0.06 → 0.052, 0.275 → 0.24 | With flatter prices, the same rhythm and a smaller pile | Competent leftover on Gentle 241 → 194 | E3 |
| `kComplex` | 0.15 → 0.11 | Late genes stay within reach | Late buys 3.6 → 4.3, all buys 15.1 → 16.6 | E3, E7 |
| Glare Flats, food | 3 → 4 | A second flat home for Air, which was squeezed into the basin | Air on Normal 48% → 65% (60 seeds) | E6 |
| Rock Feeding, share of need | 40% → 45% | Earth was the lowest origin with its strong build | Earth on Normal 55% → 75% | E6 |

**Tried and dropped.** A new «lean years» famine did almost nothing. Higher `kStress` killed Air (20–25% extinct for a competent player). Stronger Windseed, a richer Chill Drift and a weaker Heat Feeding did little or nothing for the balance between origins.

## 5. Proposal: the three levels

| Lever | Gentle | Normal: first → new | Harsh: first → new |
|---|---|---|---|
| `epIncome` | 1 | 1 → 0.87 | 0.95 → 0.85 |
| `knowledgeNeeded` | 1 | 0.85 → 1.3 | 1.05 → 1.4 |
| `eventChance` | 1 | 1.2 | 1.4 |
| `rivalArrivalShift` | 0 | −2 → 0 | −3 |
| `rivalPopulation` | 1 | 1.5 → 1.25 | 2 |
| `rivalStrength` | 0 | 1 → 0 | 1 → 0 |
| `playerModifiers` | none | `starvation` 1.4, `stress_deaths` 1.25 → `stress_deaths` 1.35, `predation_loss` 1.25 | `starvation` 1.5, `stress_deaths` 1.35 → `stress_deaths` 1.35, `predation_loss` 2 |

- **Rival Strength 0** on both: one level more collapses Air (OI-47).
- **No hunger lever:** hunger slows every plan and hits Air hardest, but never finishes anyone. Cold, heat and the predator are dangers a gene can answer.
- **`stress_deaths` 1.35** stays under the 1.375 limit where one level of stress becomes unlivable.

| Result (Civilization / extinct) | Gentle | Normal | Harsh |
|---|---|---|---|
| Competent | 99% / 0% | 77% / 1% | 46% / 3% |
| … Air | 98 / 0 | 67 / 2 | 23 / 6 |
| … Fire | 100 / 0 | 85 / 0 | 66 / 0 |
| … Earth | 99 / 0 | 73 / 0 | 44 / 0 |
| … Water | 100 / 0 | 84 / 2 | 51 / 6 |
| Competent, no pickup collected (60 seeds) | 96% | 51% | not measured |
| Greedy | 70 / 2 | 25 / 5 | 13 / 11 |
| First-time player (reader) | 40 / 6 | **5** / 9 | 2 / 22 |
| … told what genes do for the society (guided) | 74 / 6 | 17 / 11 | not measured |
| Random | 0 / 0 | 0 / 0 | 0 / 0 |
| Idle | 0 / 22 | 0 / 52 | 0 / 75 |
| Idle, earliest extinction | epoch 14 | epoch 14 | epoch 12 |

**Builds on Normal** (50 seeds × 4 origins, one step before the final values: `knowledgeNeeded` 1.25, arrival −1, predation 1.5, Rock Feeding 40%):

| Build | Mean | Air | Fire | Earth | Water |
|---|---|---|---|---|---|
| Tall | 68% | 66 | 88 | 64 | 52 |
| Strong | 64% | 58 | 82 | 64 | 50 |
| Wide | 72% | 38 | 92 | 90 | 66 |

No build is best everywhere. Two things to watch in playtests: **Fire is comfortable with any build**, and **Air's wide build is still its weakest** (38%, 14% extinct).

## 6. What misses, and why

- **Late unused EP and tempting offers** need rules (§7). Data only trimmed the pile.
- **Random extinction (OI-49): drop the target.** Random play buys about 15 genes of every kind, heat and cold included, so it is armored by accident and holds 6–7 regions to the end. Nothing tried moved it without breaking the competent player. Its careless play costs stages, not regions: Society at a median of epoch 20 and never Civilization. Use the reader, greedy and idle players as danger gauges: 9%, 5% and 52% extinct on Normal.
- **Normal is hard for a first era.** The reader reaches Civilization in 5% of runs. Normal is the picker's default (LX-06). Until CR-09 is built, I recommend that the first era ever defaults to Gentle.
- **Gentle is less safe for someone who never plays:** idle dies out in 22% of runs, against the 5% proposed in the spec. It never happens before epoch 14, and a first-time player who plays dies out in 6%. That is the price of a last third with a threat in it.
- **Pickups matter more on Normal:** a player who never collects one falls from 77% to 51% (in 60 seeds). The accessibility setting that collects them automatically covers this.

## 7. Rule changes proposed

Rows CR-09 to CR-11 in `change-log.md`, in my order of priority.

1. **CR-09 Previews say what a gene does for the society.** Evidence: guided against reader, the same player with that information. Gentle: Civilization 40% → 74%, EP left 630 → 296. Normal: 5% → 17%, 338 → 159.
2. **CR-10 Offers prefer genes that fit.** A prototype drew, 70% of the time, among genes that help at least as many populations as they hurt or that the next stage needs. Offers that tempt a competent player, drawback included: 18% → 59%; a first-time player: 14% → 30%. Competent Civilization didn't move. It meets the target for a careful player only.
3. **CR-11 Settle a gene.** Pay a gene's current price once: its upkeep falls by a third and it can never be dropped. Prototype: competent leftover 170 → 58 EP, late buys 4.1 → 5.3, Civilization 96% → 94%. **Risk:** the scripted guided player, who settles whenever it can, fell from 64% to 37%, because it spent savings the society needed. It needs a clear preview, so only after CR-09.

The two prototypes ran in a scratch copy at 20–25 seeds × 4 origins and are not in the repository.

## 8. Texts to change (writer)

| Where | Now | Proposed EN | Proposed ES |
|---|---|---|---|
| `07-ui-copy.md` §17.4 `difficultyGentleHelp` | Rivals come later; hunger, heat and cold kill less. | Fewer rivals; heat, cold and predators kill less. | Menos rivales; calor, frío y caza matan menos. |
| … `difficultyNormalHelp` | Stronger rivals, more events. Survival takes care. | Larger rival groups, more events. Survival takes care. | Rivales más numerosos, más eventos. Sobrevivir cuesta. |
| … `difficultyHarshHelp` | Rivals come soon and in numbers. Hunger kills faster. | Rivals come soon and in numbers. Genes come slower. | Los rivales llegan pronto y son muchos. Menos genes. |

All fit the 60-character limit. They are not applied: §17.4 is not on this branch.

- **`origins.json`, Rock Feeding:** «40%» → «45%», **already changed** in both languages (OI-37).
- **Checked and still true:** Long Winter and Warm Pulse (steps and durations unchanged), every drawback, and «The Long Winter comes» in Fire's card, although there are now two.

## 9. Tests updated

Tests that pinned old values, not rules: the climate schedule (three entries, Warm Pulse at 14–16), the populations that trigger Complex life (260 each), the stage on a saved era's card at epoch 4 (Complex life), and three runs that now use seed 11: on seed 7 an untouched Water run dies in the second winter, and the map test needs every dial at normal.

**Batch tool:** `--difficulty` covers everything the levels need. Nothing more is asked of it.

## 10. After CR-09 and CR-10 (content 0.7.0)

Previews that name the society and offers that fit helped every player, so Normal and Harsh were tuned again. Only `difficulty.normal` and `difficulty.harsh` changed; Gentle is untouched.

| Lever | Normal | Harsh |
|---|---|---|
| `epIncome` | 0.87 | 0.85 → 0.86 |
| `knowledgeNeeded` | 1.3 → 1.35 | 1.4 → 1.7 |
| `eventChance` | 1.2 → 1.6 | 1.4 → 1.9 |
| `rivalArrivalShift` | 0 | −3 → −2 |
| `rivalPopulation` | 1.25 → 2 | 2 → 2.5 |
| `stress_deaths` | 1.35 → 1.05 | 1.35 → 1.1 |
| `predation_loss` | 1.25 → 1.5 | 2 |

Civilization / extinct, 4 origins; 200 seeds on Normal and Harsh, 60 on Gentle and for greedy and random:

| | Gentle | Normal | Harsh |
|---|---|---|---|
| Competent | 100 / 0 | 80 / 2 | 50 / 5 |
| … Air | 98 / 0 | 61 / 5 | 27 / 9 |
| … Fire | 100 / 0 | 92 / 0 | 67 / 1 |
| … Earth | 100 / 0 | 86 / 0 | 61 / 0 |
| … Water | 100 / 0 | 82 / 3 | 48 / 10 |
| Guided | 88 / 4 | 38 / 17 | 17 / 23 |
| Reader | 57 / 4 | 11 / 10 | 3 / 15 |
| Greedy | not measured | 51 / 9 | 23 / 19 |
| Random | not measured | 0 / 0 | 0 / 0 |
| Idle | 0 / 21 | 0 / 52 | 0 / 66 |
| Earliest extinction, any player | epoch 14 | epoch 13 | epoch 12 |

**The scripts changed too, so these rows don't compare exactly with §5.** `guided`, told that cohesion is too low, now buys or saves for a cohesion gene first (39% against 41% on Normal in 50 seeds). `competent` now plays Air strong instead of tall. That choice doesn't move the result: with 200 other runs of Air each, tall gave 64% and strong 62% on Normal, 30% and 31% on Harsh.

**What misses:**

- **Air on Normal: 61% against a mean of 80%**, outside the ±10. Fire is 12 above it. Fewer events, smaller rival groups, less hunting, richer Glare Flats and a stronger spore ability were each tried and left Air between 59% and 68%. Its wide build is the weakest (43% in 80 seeds, one step before the final values). It needs a content change to Air, which would move Gentle too.
- **Guided on Harsh: 17%**, one point under the target. Guided Air reaches it in 4% of runs.
- **Threats don't favor the careful player.** Events, rivals and hunting cost guided at least as much as competent. Less stress death helped guided most, which is why that lever went down while the others went up.
- **Holding several regions:** 4% of competent and 14% of guided Civilizations on Normal come with one region. No level lever made it matter more; that needs a rule.
- **The deck runs dry late.** Each event has a maximum per era, so with a higher `eventChance` the last four epochs of Normal hold 110 deck events in 800 competent runs, and those of Harsh 16. **Proposed, not applied, because `events.json` is shared with Gentle:** `maxCount` of Drought 3 → 5, Mineral Bloom 3 → 4, Eruption 2 → 3, Blight 2 → 4. Measured with the same seeds, they rise to 273 and 236, and Civilization stays the same (competent 80 and 49, guided 38 and 16; Gentle 100 and 88).

**Texts:** the three `difficulty*Help` are still true. «Heat, cold … kill less» on Gentle now rests on 5% against Normal and 10% against Harsh. If the writer wants it stronger: «Fewer rivals and events; predators kill less.» / «Menos rivales y eventos; la caza mata menos.»
