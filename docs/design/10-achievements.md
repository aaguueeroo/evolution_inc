---
type: design
document: D10 achievements and field notebook
status: logic built, screens not (CR-20, 2026-12-24); names and descriptions reviewed by the writer, screen texts in 07 §18 (2026-12-24)
owner: Game Systems Designer
date: 2026-12-24
inputs:
  - docs/log/2026-12.md (plan of 2026-12-22, phase 4), docs/GAME_PLAN.md §2, D-19, D-20
  - docs/design/01-systems-spec.md §5.8, §5.14, §5.15, §5.19, §5.20; 02-architecture.md §8, §9, §11, §13, §14
  - docs/design/08-landscape-ux.md §2.3, §6.1, §6.10; docs/features/run/summary-and-leaderboard.md
data: assets/data/achievements.json, docs/design/schemas/achievements.schema.json
---

# Evolution Inc. — Achievements and the field notebook

Reasons to come back: **24 achievements**, each a different way to play, and a **field notebook** that keeps every gene, origin, rival and event the player has met, across eras.

**They give recognition and discovery, never power** (D-19). Nothing here changes a run: no EP, no gene, no unlocked option, no rule. The simulation doesn't know it exists.

## Contents

1. [Rules](#1-rules) · 2. [Condition kinds](#2-condition-kinds) · 3. [The 24 achievements](#3-the-24-achievements) · 4. [The field notebook](#4-the-field-notebook) · 5. [Which eras count](#5-which-eras-count) · 6. [Storage](#6-storage) · 7. [Where the player meets it](#7-where-the-player-meets-it) · 8. [Measured rates](#8-measured-rates) · 9. [Decisions](#9-decisions) · 10. [Implementation checklist](#10-implementation-checklist) · 11. [Tests](#11-tests)

## 1. Rules

**ACH-1 Observer.** An `AchievementObserver` in `lib/app/` receives **every** `StepResult` (snapshot and events) of the run, one by one and in order: each `submit`, and each `step` inside a frame, not only the last. At 4× one frame runs several ticks; observing only the published snapshot would make the result depend on the frame rate. It only reads.

**ACH-2 Tally.** What the observer remembers of the current era:

| Field | Meaning |
|---|---|
| `startedAt` | From the `Clock` at placement. Identifies the era |
| `complete` | False when the tally had to be rebuilt from a log that had already lost lines (ACH-7) |
| `moments` | Ordered list of what happened (§2, `history`): what, ref |
| `peak` | Highest total population so far |
| `low` | Lowest total population since `peak`, tracked from Complex life on; none before |

**ACH-3 One observation**, in this order:

1. Append the observation's events to `moments`, in event order, and add new entries to the notebook (§4).
2. Stop here if the run awaits placement, or if it has just ended in extinction: nothing is earned on the tick the species dies.
3. The moments of this observation: `any` always; `stage_reached(s)`, `event_ended(e)` and `era_end` (`RunEnded` with outcome `era_end`) if their event is in it.
4. For each achievement **not yet earned**, in content order: its `at` is one of those moments, its `era` filter passes, and **every** condition in `all` holds now → earned.
5. Update `peak` and `low`: a total above `peak` becomes the new `peak` and clears `low`; otherwise, from Complex life on, `low = min(low, total)`.

Several can be earned in one observation. Order gives no advantage: no condition reads whether another achievement is earned.

**ACH-4 Earned is forever, and once.** An earned achievement is written to the notebook file at once (§6) and never evaluated again. There is no reset in the app.

**ACH-5 Continue after a kill.** The tally travels **inside the run's save**, written in the same file write, so run and tally always describe the same tick. After a kill the run goes back to its last autosave and so does the tally; the notebook does not go back.

- Nothing is lost: what was earned after that autosave is already in the notebook, even if the replayed stretch goes differently.
- Nothing is earned twice, and no second news line shows: earned is skipped in ACH-3 step 4.
- The summary's «new in this era» lists the achievements whose `run` equals the tally's `startedAt`, so it includes those earned before the kill.

**ACH-6 From Best eras.** At every app start, the stored records grant what they prove, silently (no news; marked new on the Title):

- An achievement whose moment is `stage_reached` or `era_end` and whose `all` is empty, when a record passes its `era` filter: `complex_life`, `first_society`, `first_civilization`, `whole_era`, `stubborn_life`, `in_spite_of_it_all`.
- `notebook` achievements over `origins`, once the records have filled that page: `four_beginnings`, `twice_over`.

`stage_reached` reads the record's `maxStage`, `era_end` its `outcome`. Records without a level are Gentle (DIFF-5), so they never grant a Harsh one. Everything else is earned from the next era on. Running it at every start is safe (ACH-4) and also covers achievements added by an update, and a lost notebook file.

**ACH-7 A save without a tally** (from before this feature, or with an unreadable one). It is rebuilt by feeding the save's log through ACH-3 step 1 (achievements are not evaluated). `complete` is true only if the log holds fewer than `LOG_SIZE` lines, because then nothing was dropped. `peak` starts at the current total. With `complete` false, `without` conditions fail; and `comeback` fails in **every** rebuilt tally, since the old peak is unknown. Everything else works normally. (To tell them apart: a rebuilt tally stores `rebuilt: true`.)

**ACH-8 Never in the way.** If the observer throws, it logs the error and stops observing for this era; play goes on.

**Deterministic:** for one `achievements.json`, notebook state and origin, seed, level and command log, the same achievements are earned at the same ticks, at any speed and with any number of kills.

## 2. Condition kinds

Five kinds, all read from the snapshot, the tally or the notebook. No code in content.

| Kind | Fields (all given must hold) | Holds when |
|---|---|---|
| `regions` | `min`, `max`, `include` | The number of regions with a **settled** player population (`PopulationView.settled`) is in range, and the named regions are among them |
| `genes` | `max`, `combinations`, `trait` + `minLevel` | Over genes `owned` or `dropping` (not developing): at most `max` in all; at least `combinations` combination genes; the trait's level, origin bias included |
| `history` | `steps`, `without` | `steps` happened earlier in this era in that order, other things allowed in between; nothing in `without` has happened |
| `comeback` | `share` | This observation's total is above `peak`, and `low ≤ share · peak` (both as they were before step 5) |
| `notebook` | `page`, `stage`, `minDifficulty`, `count` | At least `count` entries of the page: `genes` developed, or `origins` that reached `stage` at `minDifficulty` or above. Without `count`: every entry the content has |

`history` happenings: `event_warned`, `event_started`, `event_ended`, `rival_arrived`, `rival_extinct`, `trait_developed` and `trait_dropped` (the trait of the gene that finished developing or dropping, bought or offered). `ref` absent means any. An instant event starts and ends in the same observation, start first.

**Moments** (`at`): `any`, `stage_reached`, `event_ended`, `era_end`. Only `era_end` waits for the end of the era.

**Era filter** (`era`): `origin`, `minDifficulty` (Gentle < Normal < Harsh).

Every threshold (6 regions, 10 genes, 0.5 of the peak) is content in `achievements.json`, open to tuning. Validation rules: `schemas/README.md` A-01..A-08.

## 3. The 24 achievements

In content order, which is the curve and the order on screen: **6 first** (1–6), **12 middle** (7–18), **6 hard** (19–24). All but `whole_era` and `stubborn_life` are earned during the era.

| # | Id | Name EN / ES | Description EN / ES | Exact condition | What it teaches or celebrates |
|---|---|---|---|---|---|
| 1 | `complex_life` | More Than Cells / Más que células | Reach Complex life: a large population across two regions or more. / Llega a la Vida compleja: una población grande en dos regiones o más. | on reaching complex_life | Two regions and enough population: the first goal |
| 2 | `after_the_winter` | After the Winter / Tras el invierno | Keep your species alive until the Long Winter ends. / Mantén viva tu especie hasta que acabe el Largo Invierno. | when `long_winter` ends | A warned climate event can be ridden out |
| 3 | `grown_together` | Grown Together / Raíces unidas | Develop a combination gene, one that grows from two others. / Desarrolla un gen combinado, de los que nacen de otros dos. | any time · combination genes ≥ 1 | Genes combine |
| 4 | `first_society` | Life in Common / Vida en común | Form a society: Intelligence 3, Cooperation and Communication. / Forma una sociedad: Inteligencia 3, Cooperación y Comunicación. | on reaching society | Thinking and living together have a price and a point |
| 5 | `whole_era` | A Whole Era / Una era entera | Keep your species alive until the last epoch of the era ends. / Mantén viva tu especie hasta que acabe la última época de la era. | **era end** | An era has an end worth reaching |
| 6 | `lighter_again` | Lighter Again / Soltar lastre | Get through the Long Winter with a Cold resistance gene, then drop it. / Pasa el Largo Invierno con un gen de Resistencia al frío y luego descártalo. | any time · trait developed `cold_resistance` → event ended `long_winter` → trait dropped `cold_resistance` | Upkeep: a gene that helped becomes a burden; dropping it is a move, not a loss |
| 7 | `first_civilization` | A Shared Memory / Memoria de todos | Reach Civilization: hold your society together until its knowledge is full. / Llega a la Civilización: mantén unida tu sociedad hasta llenar su conocimiento. | on reaching civilization | The full arc |
| 8 | `carried_by_wind` | Carried by the Wind / A merced del viento | With Air, live in six regions at once before the Long Winter starts. / Con Aire, vive en seis regiones a la vez antes de que empiece el Largo Invierno. | any time · origin air · regions ≥ 6 · no event started `long_winter` yet | Air's Windseed: spread before the world changes |
| 9 | `embers_in_the_snow` | Embers in the Snow / Brasas en la nieve | With Fire, live in the Cinder Terraces and the Furnace Spires when the Long Winter ends. / Con Fuego, vive en Terrazas de Ceniza y Agujas del Horno al acabar el Largo Invierno. | when `long_winter` ends · origin fire · regions include `cinder_terraces`, `furnace_spires` | The winter switches Fire's Heat Feeding off: holding on needs other genes |
| 10 | `set_in_stone` | Set in Stone / Firme como una roca | With Earth and Strength 3, reach Civilization. / Con Tierra y Fuerza 3, llega a la Civilización. | on reaching civilization · origin earth · strength ≥ 3 | Earth's build: Strength is heavy, and it answers rivals and the predator |
| 11 | `two_seasons` | Two Seasons / Dos estaciones | With Water, resist the Long Winter and the Warm Pulse with genes you drop afterwards. / Con Agua, resiste el Largo Invierno y el Pulso Cálido con genes que luego descartes. | any time · origin water · trait developed `cold_resistance` → event ended `long_winter` → trait dropped `cold_resistance` · trait developed `heat_resistance` → event ended `warm_pulse` → trait dropped `heat_resistance` | Water's Fluid Shape: change genes with the climate |
| 12 | `four_beginnings` | Four Beginnings / Cuatro comienzos | Form a society with all four origins, in different eras. / Forma una sociedad con los cuatro orígenes, en eras distintas. | any time · notebook: every origin at society | Every origin can carry a society |
| 13 | `every_region` | Nowhere Empty / Ningún lugar vacío | Live in all seven regions at once. / Vive en las siete regiones a la vez. | any time · regions ≥ 7 | The widest species, usually without a society |
| 14 | `white_night` | White Night / Noche blanca | Live in the Pale Crown when the Long Winter ends. / Vive en Corona Pálida al acabar el Largo Invierno. | when `long_winter` ends · regions include `pale_crown` | One climate mastered: the coldest place at its coldest |
| 15 | `still_here` | Still Here / Todavía aquí | Outlive a rival: it dies out and your species lives on. / Sobrevive a un rival: se extingue y tu especie sigue viva. | any time · rival extinct (any) | Rivals can be outcompeted, not only endured |
| 16 | `back_from_little` · **hidden** | The Long Way Back / El largo regreso | Lose half your population or more, then grow past its old peak. / Pierde la mitad de tu población o más y supera después su antiguo máximo. | any time · population ≤ 0.5 of its peak, then above that peak | A crash is not the end. Hidden, so nobody shrinks on purpose |
| 17 | `quiet_corner` | A Quiet Corner / Un rincón tranquilo | Reach Civilization living in no more than two regions. / Llega a la Civilización viviendo en dos regiones como mucho. | on reaching civilization · regions ≤ 2 | Civilization, tall: compact, little cohesion lost to spread |
| 18 | `far_voices` | Far Voices / Voces lejanas | Reach Civilization living in five regions or more. / Llega a la Civilización viviendo en cinco regiones o más. | on reaching civilization · regions ≥ 5 | Civilization, wide: cohesion genes pay for the spread |
| 19 | `few_and_enough` | Just Enough / Con lo justo | Reach Civilization with ten genes or fewer. Dropped ones don't count. / Llega a la Civilización con diez genes o menos. Los descartados no cuentan. | on reaching civilization · genes ≤ 10 | Civilization, lean: upkeep avoided or dropped in time |
| 20 | `before_the_heat` | Before the Heat / Antes del calor | Reach Civilization before the Warm Pulse starts. / Llega a la Civilización antes de que empiece el Pulso Cálido. | on reaching civilization · no event started `warm_pulse` yet | Civilization, direct: knowledge first, defenses later |
| 21 | `full_notebook` | A Full Page / Una página llena | Develop every gene at least once, over as many eras as you like. / Desarrolla cada gen al menos una vez, en todas las eras que quieras. | any time · notebook: all genes | Curiosity across eras: every gene has its moment |
| 22 | `stubborn_life` | Stubborn Life / Vida tenaz | On Harsh, keep your species alive until the last epoch of the era ends. / En Hostil, mantén viva tu especie hasta que acabe la última época de la era. | **era end** · harsh | Surviving is a goal of its own on Harsh |
| 23 | `in_spite_of_it_all` | In Spite of It All / A pesar de todo | On Harsh, reach Civilization. / En Hostil, llega a la Civilización. | on reaching civilization · harsh | The full arc under pressure |
| 24 | `twice_over` | The Second Summit / La segunda cumbre | On Harsh, reach Civilization with two different origins. / En Hostil, llega a la Civilización con dos orígenes distintos. | any time · notebook: 2 origins at civilization on harsh | The same with a different origin: no single recipe |

Left out on purpose: collecting bonuses on the map (tapping is not a way to play, and the accessibility setting collects them alone), playing N eras or buying N genes (grind), free mutations (a chance offer), going extinct (a worse play for its own sake), scores (Best eras does that).

`lighter_again` and `two_seasons` look at the trait, not at one gene: with two Cold resistance genes, dropping either counts. They don't ask for the gene to be there all through the event, either: developed, dropped before it, developed again after it and dropped once more also counts. Accepted: it costs more than doing it right.

## 4. The field notebook

**NOTE-1 Pages.** 42 entries. The game already names every one of them in play; the notebook keeps them.

| Page | Entries | Written when | An unwritten entry shows |
|---|---|---|---|
| Genes, by tree | 26 | **Developed** once (bought or offered): `GeneDeveloped` of the player | NOTE-2 |
| Origins | 4 | The species reaches Complex life or later with it; keeps the **highest stage per difficulty level** | Name and icon («not played yet»): origin pick shows all four |
| Rivals | 2 | `RivalArrived` in an era of yours | «?» and «Arrives when your species has grown» |
| Events | 10 | `EventStarted` in an era of yours, wherever it strikes | «?» and its category (climate, food, disaster, route, disease, cosmic) |

A written entry shows what the game already has for it (icon, name, flavor or description, good when / bad when), plus the date and origin of the first time. Trait numbers stay in the game: the notebook is not a balance table.

**NOTE-2 Genes never spoil the tree.** The notebook mirrors the four displays of GENE-3 and never runs ahead of what the player has already seen:

| State | When | Shows |
|---|---|---|
| Developed | Developed in some era | The full entry |
| Seen | The game has revealed it in some era (`GeneRevealed` or `OfferMade`), or it is a root gene | Icon and name, dimmed, «Not developed yet»; no good when / bad when |
| Unknown | Not seen, and at least one parent is seen | «?» in its tree, and «Grows from {seen parents}»; for a combination gene, «… and another gene» while its other parent is unseen |
| Hidden | None of its parents is seen | **Nothing.** It counts only in the total |

**NOTE-3 Counts.** Developed of total, per tree and for the whole page («Survival 4 of 10», «Genes 11 of 26»); written of total for the other pages; earned of 24 for achievements, hidden ones included. The totals tell how much there is, not where.

**NOTE-4 From older data.** At start, Best eras records fill origins (`maxStage` at their level), rivals and world-wide events (the records' timeline markers). They hold no gene ids, so genes start empty. Continuing a save without a tally also fills genes from its log (ACH-7) and marks as seen every gene its snapshot shows revealed or beyond.

## 5. Which eras count

**An era the player closes counts for Best eras from its fourth epoch.** This settles QA's finding that an era ended in epoch 1 is ranked.

**RANK-1.** An era enters Best eras when it ended on its own (`extinct`, `era_end`), or when the player closed it after epoch `MIN_ERA_EPOCHS`, **3**: from the moment epoch 4 begins, as the game shows it. That covers «End the era», New era over a save, and a save that can't continue (no outcome, nor last epoch: there, `epochsSurvived ≥ MIN_ERA_EPOCHS`). `MIN_ERA_EPOCHS` lives with `leaderboardSize` in `lib/app/app_limits.dart`.

- Why 3: Complex life, the first thing worth ranking, comes during the fourth epoch, never earlier in any script measured.
- The summary of such an era still shows its score; in place of the rank it says why it isn't ranked (§7.2).
- Records already stored stay; they sink as better eras come.

**Achievements and notebook entries have no minimum.** What an era earned before being abandoned stays. No achievement can come from an era closed in epoch 1: with content 0.5.0 the earliest is `complex_life`, in the third epoch.

## 6. Storage

**File:** `notebook.json` in the app's documents, beside `leaderboard.json`, behind a `NotebookRepository` with an in-memory fake.

```json
{
  "schemaVersion": 1,
  "openedAt": "2026-12-24T18:02:11Z",
  "lastNudge": "every_region",
  "achievements": {
    "complex_life": { "at": "2026-12-23T17:40:02Z", "run": "2026-12-23T17:31:40Z", "origin": "water", "difficulty": "normal", "epoch": 5 },
    "whole_era": { "at": "2026-12-24T18:01:00Z", "origin": "fire", "difficulty": "gentle", "fromRecords": true }
  },
  "genes": {
    "ember_skin": { "seen": "2026-12-23T17:31:40Z", "developed": "2026-12-23T17:33:05Z", "origin": "water" },
    "heat_vents": { "seen": "2026-12-23T17:33:05Z" }
  },
  "origins": { "water": { "normal": { "stage": "society", "at": "2026-12-23T17:44:00Z" } } },
  "rivals": { "pale_drifters": { "at": "2026-12-23T17:39:00Z", "origin": "water" } },
  "events": { "long_winter": { "at": "2026-12-23T17:42:00Z", "origin": "water" } }
}
```

- `epoch` is 1-based and capped at the era's last, as `EraRecord` counts it. `run` is the tally's `startedAt`; absent when granted from records.
- Everything only grows, and the first time wins. Dates come from the injected `Clock`; no rule reads them but «new».
- Written when something is added, one write at a time, `tmp` + rename like the other stores. Before each replace, the last good file becomes `notebook.bak.json`.
- At the end of an era the notebook is written **before** the save slot is cleared, so a kill in between replays the last stretch instead of losing it.
- Ids the installed content doesn't know are kept in the file and ignored on screen and in counts.

**The tally** is one more key in the run's save, `eraTally`, added by `RunStore` next to what `Simulation.toSave()` returns. The engine ignores it (checked) and `saveSchemaVersion` doesn't change. Shape: `{ "startedAt", "complete", "rebuilt", "moments": [["event_started", "long_winter"], …], "peak", "low", "knowledge", "epochs" }`; `epochs` is what the summary tells of the best recovery, the hardest epoch and the fall that ended the era (`EraEpochs`). In the runs measured, at most 76 moments and 2.5 KB.

**When a file can't be read** (broken JSON, wrong shape, or a schema newer than the app):

1. Move it aside as `notebook.unreadable.json`; never delete it.
2. Load `notebook.bak.json`; if that fails too, start empty.
3. Run ACH-6 and NOTE-4: Best eras gives back what it can.
4. The notebook screen says it once. The game never waits for it or refuses to start.

One broken entry is skipped, not the whole file. A failed write is logged and tried again with the next change; play goes on.

## 7. Where the player meets it

What each place must show; how: `08-landscape-ux.md` §6.1, §6.10, §6.15, §6.16. The final texts are in `07-ui-copy.md` §18 and win over the ones quoted here.

### 7.1 During the era: one line of news

- «Noted: {name}» / «Anotado: {name}» in the news line (`08` §2.3), with the achievement icon. Never a card, never a pause, never over the map's center.
- It waits its turn behind warnings, cards and the stage moment. Two or more in the same observation share one line: «Noted: {name} and {n} more».
- A tap does nothing in play (the notebook is read from the Title or the summary). It is not in the event log: the log is the species' story, not the player's.
- Notebook entries make no news. `era_end` ones go straight to the summary.

### 7.2 Summary

- **New in this era:** name and description of each achievement with this era's `run`, newest first (LX-24); and «{n} new entries in your notebook» when there are any (genes developed, origins, rivals and events first written since `startedAt`). Nothing new: no empty section.
- **The nudge**, one: «Still to do: {name}. {description}», with progress when it is a `notebook` one («3 of 4 origins»). It sits near New era. Chosen by NUDGE-1.
- **An era that doesn't count** (RANK-1), in place of the rank: «Too short for Best eras: an era counts from epoch 4.» / «Demasiado corta para Mejores eras: una era cuenta desde la época 4.» The number comes from `MIN_ERA_EPOCHS + 1`.
- Read-only summaries, opened from Best eras, show none of the three.

**NUDGE-1** Candidates: not earned, not hidden. The first rule that gives one wins:

1. A `notebook` achievement that lacks exactly one entry.
2. Within the lowest tier that still has candidates, the next in content order after `lastNudge`, wrapping around. So it changes from era to era instead of insisting.

The chosen id becomes `lastNudge`. All earned: no nudge, and the summary says nothing about it.

### 7.3 Title

A way into the notebook beside Best eras, with a mark when something was added since `openedAt`. Opening the notebook sets `openedAt`.

### 7.4 Notebook screen

From the Title and from the summary. Sections: **Achievements**, **Genes** (by tree), **World** (origins, rivals, events), each with its count (NOTE-3).

| Achievement | Shows |
|---|---|
| Earned | Name, description, date, origin and difficulty («from your earlier eras» if `fromRecords`); a new mark if later than `openedAt` |
| Not earned | Name and description, dimmed and marked with an icon, never by color alone; progress if it is a `notebook` one |
| Hidden | «?» and «Hidden until it happens» / «Oculto hasta que ocurra» |

- **Empty** (first launch): the 23 visible achievements with their descriptions, root genes as seen, four origins. It is never a blank page.
- **After an unreadable file:** one line, once: «Your notebook couldn't be read. This is what we could recover.» / «No se pudo leer tu cuaderno. Esto es lo que se ha recuperado.»

## 8. Measured rates

A throwaway prototype of ACH-1..ACH-7 (not in the repository) read the real `achievements.json` and observed the scripted players of `tool/batch/`. Engine: the working copy of `feature/pickups-and-difficulty-engine` on 2026-12-24 (pickups built, difficulty in progress, content 0.4.0 with the **first values** of CR-07 and CR-08), plus the first-time reader of `design/pacing`. 8 seeds × 4 origins; competent is its tall, wide and strong builds together (96 runs per level; 24 for one origin; 8 for the other scripts with one origin).

Percent of eras that meet it, starting from an empty notebook: **random · greedy · reader · competent**.

| Achievement | Gentle | Normal | Harsh |
|---|---|---|---|
| `complex_life` | 100 · 100 · 100 · 100 | 100 · 94 · 100 · 99 | 100 · 88 · 100 · 98 |
| `after_the_winter` | 100 · 100 · 100 · 100 | 100 · 97 · 97 · 99 | 100 · 97 · 91 · 97 |
| `grown_together` | 100 · 100 · 100 · 29 | 100 · 94 · 88 · 26 | 97 · 84 · 69 · 23 |
| `first_society` | 9 · 100 · 100 · 100 | 6 · 69 · 72 · 98 | 12 · 59 · 56 · 97 |
| `whole_era` | 100 · 97 · 100 · 100 | 100 · 81 · 53 · 86 | 91 · 62 · 41 · 80 |
| `lighter_again` | 0 · 0 · 0 · 95 | 0 · 0 · 0 · 91 | 0 · 0 · 0 · 85 |
| `first_civilization` | 0 · 53 · 31 · 95 | 0 · 6 · 3 · 57 | 0 · 0 · 0 · 25 |
| `carried_by_wind` (air only) | 100 · 12 · 0 · 92 | 88 · 0 · 0 · 33 | 88 · 0 · 0 · 29 |
| `embers_in_the_snow` (fire only) | 100 · 38 · 50 · 92 | 12 · 25 · 12 · 33 | 38 · 25 · 12 · 29 |
| `set_in_stone` (earth only) | 0 · 0 · 0 · 29 | 0 · 0 · 0 · 54 | 0 · 0 · 0 · 33 |
| `two_seasons` (water only) | 0 · 0 · 0 · 83 | 0 · 0 · 0 · 88 | 0 · 0 · 0 · 79 |
| `four_beginnings` | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 |
| `every_region` | 100 · 19 · 0 · 15 | 50 · 9 · 0 · 1 | 50 · 6 · 0 · 0 |
| `white_night` | 47 · 6 · 0 · 3 | 16 · 6 · 0 · 0 | 9 · 3 · 0 · 0 |
| `still_here` | 100 · 41 · 22 · 5 | 22 · 3 · 0 · 1 | 19 · 3 · 3 · 0 |
| `back_from_little` | 0 · 3 · 0 · 0 | 3 · 6 · 0 · 0 | 3 · 3 · 0 · 0 |
| `quiet_corner` | 0 · 0 · 6 · 12 | 0 · 0 · 0 · 22 | 0 · 0 · 0 · 14 |
| `far_voices` | 0 · 34 · 19 · 21 | 0 · 3 · 0 · 5 | 0 · 0 · 0 · 3 |
| `few_and_enough` | 0 · 0 · 0 · 18 | 0 · 0 · 0 · 1 | 0 · 0 · 0 · 0 |
| `before_the_heat` | 0 · 6 · 0 · 35 | 0 · 0 · 0 · 4 | 0 · 0 · 0 · 2 |
| `full_notebook` | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 |
| `stubborn_life` | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 | 91 · 62 · 41 · 80 |
| `in_spite_of_it_all` | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 25 |
| `twice_over` | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 | 0 · 0 · 0 · 0 |

**Zeros in one era are right** for the three across eras (`four_beginnings`, `twice_over`, `full_notebook`). Careers of 5 to 20 eras with one notebook, rotating origins: `four_beginnings` came in era 4 to 12; `twice_over` in era 5 on Harsh; genes reached 19 to 25 of 26. No script wants every gene (Furnace Core, Glacier Core and Trail Song are missed most), so `full_notebook` was **not** seen earned; every gene can be bought by at least three origins (V-08).

**Playing for it works.** Scripts that aim (5 seeds × 4 origins), for those the others rarely meet:

| Achievement | Aim | Gentle | Normal | Harsh |
|---|---|---|---|---|
| `every_region` | Both thermal chains and Mobility, no society | 100% | 100% | 100% |
| `white_night` | Cold resistance 3 first | 100% | 100% | 100% |
| `still_here` | Same species, plus Strength | 100% | 65% | 65% |
| `set_in_stone` (Earth) | Society path, then Strength | 80% | 80% | 80% |
| `few_and_enough` | Society path and Strength, thermal genes dropped in time | 55% | 50% | 45% |
| `quiet_corner` | Same | 25% | 45% | 30% |
| `before_the_heat` | Same | 45% | 25% | 10% |

**What it says:**

- A first era earns 4 achievements at the median for the first-time reader on Normal, 6 on Gentle; competent play earns 6 to 7 on Normal.
- Different players earn different ones: the random player's armored species gets `every_region` and `white_night` and never a society; the competent one the reverse.
- `lighter_again` is 0% for random, greedy and reader because those scripts never drop a gene, not because it is hard.
- `back_from_little` is rare (0–6%) and nobody can aim for it. That is what hidden is for.
- `far_voices` is rare on Normal and Harsh (5% and 3%) and no aimed script tried it; if people never get it, lower it to four regions.

**Kill test:** 52 eras saved, thrown away and continued every 97 ticks earned the same achievements in the same order as uninterrupted ones. **Rebuild test:** in 24 eras out of 24, `moments` rebuilt from the final log equaled the live ones (longest log 275 of 300 lines).

**Not checked, or to check again:**

- Rates on the final Normal and Harsh: difficulty values are first values and the pacing audit may move Gentle (OI-61). The three Harsh ones rest on unfinished code.
- No achievement reads pickups; they matter only through EP.
- Whether a person enjoys them, and whether the hints are enough: playtest.

## 9. Decisions

Julia is away; the Game Systems Designer decided these, 2026-12-24.

| Decision | Why |
|---|---|
| Achievements only recognize; no EP, no unlocks | D-19 |
| Evaluated in the app, per tick, never in the engine | The engine stays about nature; saves, seeds and balance don't change |
| The tally rides in the run's save, not in the notebook file | Two files could disagree after a kill |
| Raw `moments` in the tally, not progress per achievement | An update can change the list without breaking an era in progress |
| One hidden achievement | Hidden ones tease without helping; only the one that would invite worse play is hidden |
| Origins get one each, tied to their ability, and one for all four | A reason to try another origin, without asking for the same thing four times |
| `before_the_heat` is measured against the Warm Pulse, not an epoch number | The player watches the world, not the clock |
| An event is written when seen, not when «survived» | «Survived» needs a rule nobody would guess for a region you don't live in |
| Eras closed before epoch 4 aren't ranked (OI-60) | Nothing worth ranking has happened yet |
| Old genes can't be recovered (OI-62) | Best eras stored how many, not which |

## 10. Implementation checklist

Needs CR-08 merged (`Difficulty` in the snapshot, the outcome and `EraRecord`).

| Area | Do |
|---|---|
| `assets/data/achievements.json` | Done here. **Don't** add it to `ContentCatalog.fileNames`: like `map.json`, it stays out of the content hash |
| `lib/app/achievements/achievement_defs.dart` | Sealed `Moment` and `Condition` types, parsed from JSON; load at start beside `map.json` |
| `lib/app/achievements/achievement_validator.dart` | A-01..A-08; run in debug builds and by a test |
| `lib/app/achievements/era_tally.dart` | ACH-2, JSON, rebuild from a log (ACH-7) |
| `lib/app/achievements/achievement_observer.dart` | ACH-3; a pure function of (definitions, tally, notebook, snapshot, events) plus the calls that store its result |
| `lib/app/achievements/notebook.dart` | Notebook state, gene states (NOTE-2), counts, nudge (NUDGE-1), ACH-6 and NOTE-4 |
| `lib/app/persistence/repositories.dart` | `NotebookRepository`: file and in-memory; backup and unreadable file as in §6 |
| `lib/app/game_controller.dart` | A hook called with **every** `StepResult`, in `submit` and inside both step loops, before `_publish` (autosave runs on the published events and must find the tally at the same tick) |
| `lib/app/run_store.dart` | `eraTally` in `save()`; read in `check()` and handed over in `resumeSaved()`; RANK-1 in `_recordEnded`, `replaceSaved` and the incompatible branch; notebook written before the slot is cleared |
| `lib/app/best_eras.dart`, `app_limits.dart` | `minEraEpochs = 3`; `counts(EraRecord)` |
| `lib/app/services.dart`, `main.dart` | Wire it; tests and the debug preview use the in-memory repository |
| `lib/ui/` | News line, summary, Title, notebook screen (after the designer) |
| `lib/l10n/` | The texts of §7 (after the writer) |
| Docs | `02-architecture.md` §11.1 (`eraTally`), §13.2 (the hook), §14 (the new store); `summary-and-leaderboard.md` (RANK-1) |

No change in `lib/sim/`, beyond exporting `logSize` from `sim.dart` (ACH-7).

## 11. Tests

- **Validator:** the shipped file has no issues; one failing fixture per rule A-01..A-08.
- **Each condition kind and moment:** holds, just fails, and its edges: `max` equal, a dropping gene still counts, a developing one doesn't; `steps` out of order; `without` at the very tick the event starts; an instant event; `comeback` exactly at the share, before Complex life, and at `peak` exactly.
- **Every achievement** has a run or a fixture that earns it, and one just short of it.
- **Extinction tick:** a rival and the player die in the same tick: nothing is earned.
- **Speed:** a scripted run stepped one by one and at 4× with uneven frames earns the same at the same ticks.
- **Replay:** the same seed and command log earn the same.
- **Kill:** save, discard and continue at many ticks gives the same as an uninterrupted run; a stretch replayed **differently** keeps what was earned and adds no second news line; «new in this era» still lists it.
- **Save:** `eraTally` survives write, read and the schema migrations; the engine loads the save with and without it; a save without it rebuilds the tally; a truncated log fails `without` and `comeback`.
- **RANK-1:** closed in epoch 1 and 3 → not ranked; in epoch 4 → ranked; extinct early → ranked; New era over a young save → not ranked. An era closed in epoch 1 earns nothing and still shows its summary.
- **From records:** each of the eight grants, and only them; a record without a level grants no Harsh one; running it twice changes nothing.
- **Storage:** round trip; broken JSON → backup; both broken → empty, refilled from records, file kept aside; newer schema; unknown ids survive a write; one broken entry; a failed write.
- **NOTE-2:** no gene with every parent unseen is ever listed; a combination gene names only seen parents; nothing hidden is in the accessibility tree either.
- **NUDGE-1:** one entry missing wins; rotation and wrap-around; never hidden or earned; none left.
- **No power:** the same seed and commands give the same save, apart from `eraTally`, with an empty and a full notebook.
