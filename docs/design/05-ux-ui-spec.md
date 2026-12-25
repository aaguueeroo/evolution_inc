---
type: design
document: D3.1 UX/UI spec
status: approved v1 (G3, Julia, 2026-12-05)
owner: Designer (phase 3, in the main session at Julia's request)
date: 2026-12-05
inputs:
  - docs/GAME_PLAN.md §1.2 pillars, §1.4 constraints, §2 approved core, §4.3 targets, phase 3 in §8
  - docs/design/01-systems-spec.md v1.1, 02-architecture.md v1.1 (§7 commands, §8 SimEvents, §9 snapshot, §13 app layer), 03-content-catalogue.md (approved G2)
  - docs/design/open-issues.md (OI-01, OI-11, OI-20, OI-26, OI-31 to OI-36)
  - wiki/docs/references/assets/ (sketches D1 environment, D2 systems and axes)
  - lib/main.dart (dark theme, teal seed)
companions: 06-design-system.md (tokens, components), 07-ui-copy.md (every text, EN and ES), ux/mockups.html (key screens)
---

# Evolution Inc. — UX/UI spec

> **Landscape (CR-06):** the layouts, sheets, map and navigation described here are replaced by `08-landscape-ux.md` (§9 there lists what changes). Behavior, states, numbers and causes stay valid.

How the MVP looks and works on a phone, screen by screen, so a developer builds it without guessing and QA can check it. Every text is in `07-ui-copy.md` (referenced here by its key, like `hud.epoch`); every color, size and component is in `06-design-system.md`. Every number a screen shows comes from the snapshot (architecture §9): **widgets never compute game rules.**

## 1. Who plays, and in what situation

- **The player:** someone who likes strategy and simulation games, on a phone, in short sittings: a bus ride, a queue, the sofa before sleep. One hand, portrait, often interrupted. They want to watch something grow, make one good decision at a time, and understand why things went right or wrong.
- **The core situation**, one sentence: *a player with one thumb free wants to see how their species is doing, spot the one thing that needs a decision, and act on it before putting the phone away.*
- What follows from it:
  1. The map is always the home: the state of the world at a glance.
  2. At most five live numbers on the main screen (plan §1.4): epoch, stage, EP, total population, and, from Society on, cohesion with knowledge.
  3. Every decision is one tap away from the main screen, and lives at the bottom.
  4. The game stops and asks when something needs an answer (offers, big warnings), so an interrupted player never misses a decision (setting, on by default).
  5. Every change can be explained: "Why?" is always one tap away (pillar P2).

## 2. Platform decisions

| Decision | Choice | Why |
|---|---|---|
| Form factors | Phone, portrait, 375–440 pt wide. Tablets run the phone layout centered at 440 pt max width with the map filling the height (works, not optimized, plan §1.4). | Plan §1.4 |
| Themes | **Dark only** in the MVP | A game with one art direction; the map's colors are tuned for a dark canvas (sketches D1, D2). Contrast is checked for this theme only. |
| Languages | English and Spanish (Spain, *tú*); layouts hold Spanish, which runs about 15% longer than English here | Plan §1.4; G2 |
| Text size | Follows the system's text size up to 200% for sheets and lists; the HUD and map labels cap at 130% and keep their layout | The map can't reflow; sheets can scroll |
| Reduce motion | Follows the system, with an override in Settings | Accessibility |
| Orientation | Portrait locked | Plan §1.4 |

## 3. Navigation map

```
Title ──► Origin pick ──► Start placement ──► Game (map) ──► Run summary ──► Title / New run
  │                                            │  ├─ Region sheet (tap a region)
  ├─ Continue ──────────────────────────────►  │  ├─ Genes (dock) ──► Gene sheet
  ├─ Leaderboard                               │  ├─ Species sheet (HUD population, or Genes header)
  └─ Settings                                  │  ├─ Stage sheet (HUD stage chip)
                                               │  ├─ Society sheet (HUD society meter, stage 3+)
                                               │  ├─ Log (dock)
                                               │  ├─ Offer card, Warning card, Civilization card (the game opens them)
                                               │  └─ Pause menu (dock) ──► Settings, How to play, End run, Save and quit
```

- **No tab bar.** A game has one place (the map); everything else is a sheet over it, so the map and the pulse of the world never leave the screen. Back (system gesture, Android back) closes the top sheet; on the map it opens the pause menu.
- **Sheets** are bottom sheets with three heights (peek 30%, half 55%, full 92% of the screen) that scroll inside. Genes and Log open at full height; Region opens at peek; the others at half.
- **Cards** (offer, warning, Civilization) are modal dialogs centered in the lower half, over a 60% scrim, with their buttons at the bottom.

## 4. The map language

The map is the founder's sketch D1 made playable: a schematic world of rounded regions, with populations as shapes inside them (sketch D1 already drew circles and triangles).

| Element | Look | Meaning carried twice (never color alone) |
|---|---|---|
| **Region** | Rounded shape (radius 24) at its `world.json` map position, filled with its **temperature color** at 40% over the canvas, plus a **texture**: frost hatching for cold, none for mild, heat ripples for hot | Temperature: color + texture + the dial chip |
| **Region name** | Label at the region's top edge, `label` style; two lines at most (names ≤ 20 characters) | — |
| **Dial chips** | Two small chips at the region's bottom edge: **temperature** (thermometer + band name: Frozen…Scorching, plus Glacial and Infernal for −3 and +3, OI-34) and **terrain** (two-peak icon + 0–3). A dial moved from normal shows an arrow (▲/▼) and a warning-yellow chip outline. Food is not a chip: see the food bar | Icon + text or number + arrow |
| **Food bar** | A 3 pt bar above the dial chips: its **track length** shows the Food dial (1–5 fifths of the region's width), its fill shows stock ÷ capacity | Track length + fill |
| **Route** | A line between region centers, 3 pt, outline color; **closed**: dashed with a ✕ at the middle; **opens soon / closes soon** (warned): pulsing (static with reduce motion) | Dash + ✕ |
| **Player population** | **Circle** in the player color (accent teal) with the origin glyph inside; area ∝ log₁₀(1 + size) (OI-20); a thin ring shows the fed band: full ring thriving, ¾ ring at capacity, ¼ ring red starving | Shape + ring + glyph |
| **Rival population** | **Triangle** (Pale Drifters pointing up, lavender; Cinder Stalkers pointing down, rose), same size rule | Shape + direction + color |
| **Migration** | Small dots flowing along a route in the species' color and shape while a flow is above the report threshold; off with reduce motion (an arrow head instead) | Motion or arrow |
| **Selected region** | 3 pt outline in accent, region lifts (shadow) | Outline + elevation |
| **Warned event** | A badge at the region's top-right corner: event icon in a warning-yellow circle, pulsing slowly | Icon + badge |
| **Active event** | The event icon in a solid badge; disasters tint the region (eruption: red glow; drought: desaturated; blight: speckles) | Icon + effect |
| **Start regions** (placement) | Eligible regions bright with a dashed accent outline and "Start here" chip; others dimmed to 40% | Outline + chip + dimming |

**Population numbers (OI-20).** The simulation counts abstract units. The UI shows **units × 1,000**, compact and rounded to 3 significant figures: 9.8k, 165k, 1.2M (Spanish: 9,8 mil, 165 mil, 1,2 M). Circle area follows log₁₀ so a 10× larger population is about twice the area: big enough to see a fringe colony, small enough that the hub never covers the map.

**Layout.** Regions are 106 × 88 pt. Their `layout` values (CR-05) are shares of the range a region's center can take inside the map area (14 pt margins): `x` = 0 puts a region against the left margin, 1 against the right; `y` likewise from top to bottom. The map area is everything between the HUD and the dock, so taller phones spread the rows further apart. The world is laid out on three columns (x 0, 0.5, 1), which keeps regions apart on a 375 pt phone; region names wrap to two lines, never get cut. Touch areas are the whole region (≥ 64 pt).

## 5. Screens

Each screen: purpose, layout from top to bottom (components from `06-design-system.md`), states, interactions, accessibility.

### 5.1 Title

- **Purpose:** start a new era or continue the saved one.
- **Layout:**
  ```
  [Canvas with a slow drift of abstract regions in the background (static with reduce motion)]
  [Wordmark: «Evolution Inc.»]
  [Subtitle line: title.tagline]
  [Card, only with a save: origin glyph, «Epoch 12 of 24 · Complex life», «Fire»]
  [Primary button: title.continue]        (only with a save)
  [Primary or secondary button: title.newRun]  (primary when there is no save)
  [Text buttons row: title.leaderboard · title.settings]
  ```
- **States:** no save (New era is primary); save (Continue primary, New era secondary); save that can't load (`title.saveError` inline under the card, Continue hidden, New era primary); save from an incompatible version (`title.saveIncompatible`; its score was already written to the leaderboard, architecture §11.3).
- **Interactions:** New era with a save asks first (`dialog.replaceSave`): the saved era is ended and scored. Continue loads and opens the game **paused**.
- **Accessibility:** the save card reads as one element: «Saved era, Fire, epoch 12 of 24, Complex life».

### 5.2 Origin pick

- **Purpose:** choose how your life begins, understanding what each origin is good and bad at.
- **Layout:**
  ```
  [Top: back · title origin.title]
  [Pager: one card per origin, swipe sideways; dots under it]
     Card: large origin glyph · name · flavor (2 lines)
           «Starts with» + trait chip (e.g. Heat +1)
           Ability name + description
           «Shines when» / «Struggles when» (origin.goodWhen/badWhen, one line each)
           Start regions: small chips with region names
  [Primary button at the bottom: origin.choose («Choose Fire»)]
  ```
- **States:** first visit (Air shown first, content order); returning (the last origin played is shown first).
- **Interactions:** swipe or tap the dots to change origin; the button text follows the visible card.
- **Accessibility:** each card is one heading plus its text; the pager announces «Origin 2 of 4, Fire».

### 5.3 Start placement

- **Purpose:** place your first life in one of your origin's start regions.
- **Layout:** the map with eligible start regions highlighted (§4; the «Start here» chip sits centered in the region's middle, never over its name), a top line `placement.title`, and a peek sheet that opens when a start region is tapped:
  ```
  [Sheet peek: region name · dial chips · food bar]
  [Line: placement.fitPreview («Your life fits well here» / «Cold will slow you here»)]
  [Primary button: placement.place («Place life in Pale Crown»)]
  ```
- **States:** nothing selected (sheet hidden, hint `placement.hint` above the dock area); a start region selected; a non-start region tapped (shake, hint `placement.notStart`).
- **Interactions:** Place submits `PlaceLife`; the game starts **paused**, with the first tutorial beat (§7) on a first run, or running at 1× otherwise.
- **Fit line:** from `startRegions[].fit` and stresses in the snapshot (architecture §9), not computed by the widget.

### 5.4 Game (the main screen)

- **Purpose:** see the world, notice what needs a decision, act on it.
- **Layout:**
  ```
  ┌ HUD (top, under the safe area, 56 pt) ─────────────────────────┐
  │ [Era bar: thin progress line across the full width]            │
  │ [Epoch «7/24»]  [Stage chip «Complex life ›»]   [Population «812k» ▲]  [EP «142»] │
  │ [Society meter, stage 3+ only: a second 16 pt row, ▮cohesion ▮knowledge] │
  └────────────────────────────────────────────────────────────────┘
  [Map: fills the space between HUD and dock]
  [Banner area: one banner at a time, just above the dock]
  ┌ Dock (bottom, 64 pt + home indicator) ─────────────────────────┐
  │ [Pause/speed control: ❚❚ 1× 2× 4×]     [Genes (badge)]   [Log (badge)] │
  └────────────────────────────────────────────────────────────────┘
  ```
- **The five live numbers:** epoch (`hud.epoch`), stage (chip), total player population (`hud.population`) with its trend arrow, EP (`hud.ep`), and, from Society on, the society meter (two small bars, no numbers) on a second HUD row (the HUD grows from 56 to 72 pt). EP income lives in the Species sheet. Everything else is in sheets.
- **HUD items are buttons:** stage chip → Stage sheet; population → Species sheet; society meter → Society sheet; EP → Species sheet (EP section). They look tappable (chip shape, chevron).
- **Dock:**
  - **Speed control:** a segmented control with pause and three speeds. Tapping pause opens the **pause menu** (§5.13); while paused, the pause segment shows play. Long-press is not used.
  - **Genes:** opens the Genes screen. Badge: a dot when a gene became affordable since the Genes screen was last opened; a number when development slots are free and something is affordable.
  - **Log:** opens the Log. Badge: count of unseen significant entries (cap «9+»).
- **Banner area:** non-blocking banners for small things (§5.10): a deck event warned in a region, a region settled or lost, a rival evolved, a gene developed. One at a time, 4 s each (reading time doubles at text sizes above 130%), tap to act, swipe to dismiss.
- **States:**
  - **Running** at 1×, 2× or 4×; **paused** (map dims 10%, `hud.paused` chip replaces the epoch's pulse);
  - **Awaiting an answer:** a card is open and the game is paused (setting on, default) or keeps running (setting off: the offer's timer runs; the card shows it);
  - **Extinct:** the map fades, the summary opens after 2 s;
  - **Era end:** a short «era closes» moment, then the summary.
- **Interactions:** tap a region → Region sheet at peek; tap outside sheets → close them; pinch and pan are **not** used (the whole world always fits); back → pause menu.
- **Autosave:** silent; never a spinner (architecture §13.2).
- **Accessibility:** each region is a button: «Brimming Basin, Mild, open, food 5 of 5, your population 165 thousand, thriving, 2 rival populations». The speed control reads «Speed, 1×, selected». The HUD reads as a group in this order: epoch, stage, EP, population, society.

### 5.5 Region sheet

- **Purpose:** understand one region: its conditions, who lives there and why their numbers move.
- **Layout (peek):**
  ```
  [Grabber]
  [Region name (title) · close]
  [Dial chips (large): Temperature «Cold ▼ (Long Winter)» · Terrain «Broken» · Food «4»]
  [Food bar with «Food 62%»]
  [Your population: size · trend · fed band chip]  or  [region.empty: «No life of yours here»]
  ```
- **Half adds:**
  ```
  [Section «Who lives here»: one row per population (you first)]
      Row: shape icon · species name · size · trend arrow · fed band chip · «Why?» chevron
      Expanded «Why?»: the last tick's causes as signed rows that add up to the change
         e.g. Births +2.1k · Cold −0.8k · Hunger −0.4k · Left for Chill Drift −0.3k
         and the fit, reach and food lines: «Fit 75% (cold 1)», «Reach 100%», «Food received 88% of need»
  ```
- **Full adds:**
  ```
  [Section «Conditions»: each dial, base → now, with the cause of any difference]
  [Section «Events here»: warned and active events with when they start/end]
  [Section «Routes»: each neighbor, cost, open/closed, and «opens/closes next epoch» when warned]
  ```
- **States:** empty region; your population only; shared with rivals; under a warned event (yellow banner at the top of the sheet: event name and «next epoch»); under an active event; route changes; a region you just lost (`region.lost`, with its causes).
- **Fed bands (OI-11):** *Thriving* (accent), *At capacity* (neutral, with the explanation `fedBand.atCapacityHelp` on first view), *Starving* (danger). Never raw hunger.
- **Interactions:** «Why?» toggles the breakdown; tapping a route row selects the neighbor region; the sheet follows the selected region.
- **Accessibility:** the breakdown is a list whose rows read «Births, plus 2.1 thousand»; the fed band chip reads its name and, for At capacity, «normal for a full region».

### 5.6 Genes

- **Purpose:** choose the next gene, and see what your species carries.
- **Layout (full-height sheet):**
  ```
  [Header: title genes.title · close]
  [Status row: EP «142» · slots «● ○» (2 slots, filled = developing) · «Your species ›»]
  [Segmented tabs: Survival | Body | Mind]
  [Tree: tiers as rows (1 at top), chains as columns, connector lines]
  [Legend link at the end: genes.legend]
  ```
- **Tree layout on a 375 pt phone.** Each tree is at most three chains wide, so a tree is a **3-column grid** of gene nodes (108 pt columns, 8 pt gaps), tiers 1–4 as rows, scrolling vertically. Survival: Heat · Cold · Efficiency chains, Tempered Hide under the Heat and Cold columns, linked to both. Body: Mobility · Strength chains, Trail Song in the third column with a chip «+ Signal Glow» and the Mind tree icon. Mind: Spark Nodes at the top spanning, then Intelligence · Cooperation · Communication columns; Common Larder in the Cooperation column with a chip «+ Thrift Cells» and the Survival tree icon. A cross-tree parent is shown as a small chip (tapping it jumps to that tree), not a line.
- **Gene node** (`GeneNode`, 108 × 88 pt): trait icon with the level it gives in the top-right corner («❄ 2»), name (up to 2 lines), status (up to 2 lines, `caption`):
  | Display (architecture §9) | Look | Status line |
  |---|---|---|
  | hidden | not drawn | — |
  | unknown | «?» silhouette, dashed outline | `gene.unknown` |
  | revealed, eligible, affordable | solid outline, accent cost | «50 EP» |
  | revealed, not affordable | solid outline, cost in secondary text | «50 EP» |
  | revealed, blocked | dimmed 50%, lock icon | the reason, short (`gene.blocked.*`) |
  | developing | accent progress ring around the trait icon | «0.6 epochs» (the ring says developing) |
  | owned | filled with accent at 20%, check icon | `gene.owned` |
  | dropping | reversed ring in warning yellow | «0.3 epochs» |
  | combination (any state) | double outline | plus «Permanent» once owned |
- **States:** first open (only tier 1 revealed: the trees look like a beginning, not a wall); nothing affordable (status row shows when the next gene will be affordable: `genes.nextAffordable`); both slots busy (`genes.slotsBusy` under the status row).
- **Interactions:** tap a node → Gene sheet. Tabs keep their scroll position. Opening Genes clears the Genes badge.
- **Accessibility:** each node is a button: «Ice Mantle, Cold resistance level 2, 50 EP, affordable». Connector lines are decorative; the parent is in the label («needs Frost Lattice»).

### 5.7 Gene sheet

- **Purpose:** decide whether to develop (or drop) this gene now.
- **Layout (half-height, scrolls):**
  ```
  [Tree name · tier]  [close]
  [Gene name (title)]
  [Flavor line (italic, secondary)]
  [Effects block (OI-31), generated from data:
     «Cold resistance +1 (level 2)»
     «Food need +8%»
     «Births −10%» …]
  [Fit preview (CR-04): «Helps 2 of your populations now» · «No effect on 3» · «Hurts none»]
  [Event line, when an event is warned: «Ready before the Long Winter starts» in accent / «Ready after it starts» in warning yellow]
  [Good when: … ]  [Bad when: … ]      (labels OI-36)
  [Permanent line, combination genes (OI-32): «Permanent. You can no longer drop Ember Skin or Frost Lattice.»]
  [Develops in 0.8 epochs]
  ─────────────
  [Primary button: gene.develop («Develop for 50 EP»)]  or  disabled with the reason as its label
  [Secondary button, owned and droppable: gene.drop]
  ```
- **States:** revealed and affordable (Develop enabled); revealed but not (button disabled; its label is the reason: «Needs 12 more EP», «Both slots are busy», «Needs Ember Skin», «Opens at Complex life», «Cold resistance is at its highest»); developing (progress ring, «Ready in…», no button); owned and droppable (Drop); owned and required by another gene (`gene.requiredBy`, no Drop); owned combination (Permanent line, no Drop); dropping (progress, «Drops in…»).
- **Interactions:** Develop submits `BuyGene` at once, even while paused (OI-26): the sheet closes, the node starts its ring, haptic light. Drop asks first (`dialog.drop`: the gene, «its upkeep stops when it's gone», «no EP back») then submits `DropGene`. A `CommandRejected` (rare: state changed between tap and submit) shows its reason as a banner.
- **Accessibility:** the effects block is a list; the disabled button reads its reason; the fit preview reads as a sentence.

### 5.8 Species sheet

- **Purpose:** see what your species is: its traits, origin, upkeep and income.
- **Layout (half, scrolls):**
  ```
  [Origin glyph · origin name · ability name and description]
  [Traits: 8 rows, icon · name (short names OI-35) · level pips (0..max) · developing marker]
  [Upkeep: «Each individual needs 128% of base food» with a breakdown by gene]
  [Income: «EP +1.3 per second» = from population + from harsh places (snapshot epIncome)]
  [Developing now: up to 2 rows with progress]
  ```
- **States:** start of the run (all zero but the bias); full slots; dropping.

### 5.9 Offer card (free mutation)

- **Purpose:** accept or decline a free gene that comes with a drawback.
- **Layout (modal card):**
  ```
  [Icon: spiral · offer.title («A free mutation») · timer: a thin ring and «0.5 epochs»; frozen while paused]
  [Gene: name · its main effect]
  [Drawback: name · description]
  [Fit preview · the gene's other effects · upkeep]
  [Primary: offer.accept]   [Secondary: offer.decline]
  ```
- **States:** acceptable; not acceptable (`blockedBy`: the reason replaces the gene's effects, only `offer.dismiss` shows); expired while open (the card closes with a banner `offer.expired`); withdrawn (closes with `offer.withdrawn`); the player started developing its gene (it goes with no news).
- **Interactions:** opens on `OfferMade`; pauses the game if the setting is on (default). Accept/Decline submit `AnswerOffer`. The game resumes at the previous speed when the card closes.

### 5.10 Warnings, events and banners

| SimEvent | Presentation | Pauses (setting on) |
|---|---|---|
| `EventWarned`, global or route (Long Winter, Warm Pulse, Land Bridge, Great Flood, Burning Hail) | **Warning card:** event icon and name, `warningText`, the affected regions highlighted on the map behind the scrim, buttons `warning.ok` and, when a gene answers it, `warning.genes` (opens that gene) | Yes |
| `EventWarned`, one region (drought, eruption, blight, uplift) | **Banner** «Drought next epoch: Cinder Terraces» + region badge; tap → Region sheet | No |
| `RivalWarned` | **Warning card:** rival name, shape and description, «arrives next epoch»; for a hunter, `warning.genes` too | Yes |
| `EventStarted` / `EventEnded` | Banner, and the map effect starts/ends | No |
| `RivalArrived` | Banner «The Cinder Stalkers have arrived in Cinder Terraces» | No |
| `RegionSettled` (first time) | Banner «New region: Glare Flats · +10 EP» | No |
| `RegionLost` | Banner in warning style «You've left Pale Crown» + its main cause; tap → Region sheet | No |
| `GeneDeveloped` | Banner «Ice Mantle is ready» + haptic light | No |
| `GeneDropped` | Banner | No |
| `StageReached` (Complex life, Society) | **Stage moment:** a full-width card that slides from the top for 3 s («Complex life» + what opened: `stage.complex.unlocks`) + haptic medium; also in the Log | No |
| `CivilizationReached` | **Civilization card** (OI-01): celebration, «Your society has become a civilization», score note («Every epoch from now still adds to your score»), buttons `civ.keepGoing` (primary) and `civ.endNow` (secondary) | Always |
| `SpeciesExtinct` (a rival) | Banner | No |
| `CommandRejected` | Banner with the reason | No |
| `RunEnded` | Summary (§5.14) | — |

Only one card at a time; if two arrive together, the second waits until the first closes (offers last). A warning lasts until what it warns of starts: its card then closes by itself, and one still waiting is never shown. Banners queue; a newer banner of the same kind replaces an older one, and one that is no longer true when its turn comes is never shown (08 §2.3).

### 5.11 Stage sheet

- **Purpose:** know what the next stage needs and how close you are.
- **Layout (half):** current stage with its icon; «Next: Society» with a **checklist** from `stageProgress` (e.g. «Intelligence 3 — you have 2», «Cooperation 1 ✓», «Communication 1 — not yet»), each unmet line links to the gene that answers it; a short line on what the next stage opens.
- **States:** each stage; Civilization reached (the checklist is replaced by «Civilization since epoch 19»).

### 5.12 Society sheet (stage 3 and later)

- **Purpose:** keep the society together and see how far Civilization is.
- **Layout (half):**
  ```
  [Status: Forming / Holding together / Falling apart (when cohesion < needed)]
  [Cohesion bar with a marker at the level knowledge needs (C_MIN) · «Cohesion 0.56, needs 0.50»]
  [Cohesion terms (snapshot cohesionTerms): Base +0.38 · Cooperation +0.24 · Communication +0.08 · Hunger −0.06 · Spread over 6 regions −0.18]
  [Knowledge bar toward Civilization · «+0.9 per second» or «Stopped: cohesion too low»]
  [Tip line from the largest negative term: society.tip.hunger / society.tip.spread]
  ```
- **States:** forming; holding (knowledge growing); short of cohesion (knowledge stopped or decaying, bar in warning); Civilization reached.
- **HUD meter:** two 40 pt bars (cohesion, knowledge) with the C_MIN tick; cohesion bar turns warning yellow below the tick.

### 5.13 Pause menu

- **Layout (half sheet):** `pause.title` · Resume (primary) · How to play · Settings · End this era (destructive, text button) · Save and quit (returns to Title).
- **End this era** asks first (`dialog.endRun`: «Your era ends now and is scored. You can't continue it.»), then submits `EndRun`.

### 5.14 Run summary

- **Purpose:** see how the era ended, and why, and start another.
- **Layout (full screen):**
  ```
  [Outcome tier, large: «Civilization» / «Society» / «Survivor» / «Extinct»]
  [One-line story: summary.story.* («Your Fire species built a civilization at epoch 19 and lasted to the end of the era.»)]
  [Score, large, with its three parts (stage first, OI-02), each row: label · detail · points — «Stage reached · Civilization · 4,500», «Epochs survived · 24 · 240», «Peak population · 812k · 122»]
  [Timeline strip: 24 epochs, markers for stages reached, the Long Winter and Warm Pulse, rival arrivals, extinction]
  [Facts row: origin · seed · peak population · genes developed]
  [«Your best» note if it entered the leaderboard: summary.newBest / summary.rank]
  [Primary: summary.newRun]  [Secondary: summary.leaderboard]  [Text: summary.title]
  ```
- **Extinct:** the story names the last cause (from the last `RegionLost` causes), e.g. «Your species died out in epoch 14, after the Long Winter froze its last population.»

### 5.15 Leaderboard (local)

- **Layout:** title; origin filter chips (All, Air, Fire, Earth, Water); list of up to `LEADERBOARD_SIZE` rows: rank, tier icon, score, origin glyph, «epoch 24, peak 812k», date. Tap a row → its summary (read only).
- **Empty:** `leaderboard.empty` («Finish an era and your score will appear here.») + button `leaderboard.newRun`.

### 5.16 Settings

- Language: System, English, Español · Pause for offers and warnings (on) · Haptics (on) · Reduce motion (follows system / on / off) · Show tutorial again · About: version, content version.
- Changes apply at once; no Save button.

### 5.17 How to play

- A short, scrollable page of six sections matching the tutorial beats (§7), each with a small diagram. Reachable from the pause menu and Settings.

## 6. Interaction rules for the whole game

| Rule | Detail |
|---|---|
| Commands apply at once | Develop, Drop and offer answers apply immediately, paused or not (OI-26). The UI never waits; it reads the returned snapshot. |
| Pausing for decisions | Setting on (default): offer cards, global and route warnings, rival warnings and the Civilization card pause the game and resume at the previous speed when closed. Off: they show without pausing (the offer timer runs, shown on the card). |
| Durations | Shown in **epochs** with one decimal («Ready in 0.8 epochs»), the unit the HUD shows. One epoch is one minute at 1×; How to play says so. |
| Numbers | Population ×1,000, compact (§4); EP whole numbers; percentages from snapshot ratios, formatted per language («88%», «88 %»). |
| "Why?" | Every population row and the Society sheet show causes that add up to the change (spec CAUSE-1). The Log keeps the same causes. |
| Haptics | Light: develop, drop, accept. Medium: stage reached, warning card. Success: Civilization. Error: rejected command. Off by setting. |
| Sound | Not in the MVP (plan §4.1: optional). The design leaves room for it. |
| Reduce motion | No pulsing badges, no migration dots (arrows instead), no camera or card slides (fades instead), population circles change size without easing. |

## 7. First run (tutorial)

Six beats as **coach marks**: a small card pointing at one element, with `tutorial.next` and «Skip tutorial». The game is paused during beats 1–2 and 5, running at 1× otherwise. A first run reaches its first gene in under 60 s (E1): origin pick (about 15 s), placement (about 10 s), beat 2 opens the Genes screen on the right tree.

| # | When | Points at | Text key |
|---|---|---|---|
| 1 | After placement | Your first population | `tutorial.1` (what the circle is, that it grows and spreads alone) |
| 2 | Right after | Genes button | `tutorial.2` (you have EP for one gene; genes help in some places and cost food everywhere) |
| 3 | First migration | The new population | `tutorial.3` (hunger and stress push life to neighbors; a new region gives EP) |
| 4 | Complex life | Stage chip | `tutorial.4` (tier 3 opened; the path to Society) |
| 5 | First global warning | Warning card | `tutorial.5` (a gene bought now is ready before it starts; drop it when it ends) |
| 6 | Society | Society meter | `tutorial.6` (spreading costs cohesion; knowledge grows only while it holds) |

Beats only show once; Settings can show them again.

## 8. Accessibility checklist (for every screen)

- Contrast ≥ 4.5:1 for text, ≥ 3:1 for icons and the map's outlines against the canvas (06 §2 lists the checked pairs).
- Touch targets ≥ 48 × 48 pt (regions ≥ 64 pt; gene nodes 104 × 76).
- Text up to 200% in sheets, cards and lists without cutting; HUD and map labels cap at 130%.
- Screen reader: every region, population, gene node, chip and bar has a label (07 §15); the map is navigable as a list of regions in content order (north to south).
- Nothing by color alone: temperature (texture + label), fed band (ring + label), species (shape), blocked genes (lock + reason), warnings (icon + badge).
- Reduce motion respected (§6).

## 9. Decisions made in this phase

| ID | Decision | Why |
|---|---|---|
| UX-01 | No tab bar; the map is the only place, everything else is a sheet or card | One-thumb play; the world's pulse never leaves the screen |
| UX-02 | Rivals are triangles, the player is circles (sketch D1) | Shape, not color, tells species apart |
| UX-03 | Population shown as units × 1,000, compact; circle area by log₁₀ (OI-20) | Believable numbers; the hub never covers the map |
| UX-04 | Fed bands, never raw hunger (OI-11) | A full region is normal, not starving |
| UX-05 | The game pauses for offers, big warnings and Civilization (setting, on) | An interrupted player never misses a decision |
| UX-06 | Durations in epochs with one decimal | The HUD's unit; seconds would change with speed |
| UX-07 | Gene trees as 3-column grids, tiers as rows | Fits 375 pt without pinch or pan |
| UX-08 | Fit preview on every gene (CR-04) | The plan's "helps in 3 regions, hurts in 1"; widgets must not compute it |
| UX-09 | Temperature labels Glacial (−3) and Infernal (+3) (OI-34) | Same word in English and Spanish; ≤ 20 characters |
| UX-10 | Short trait names only where space is tight: Heat / Calor, Cold / Frío; elsewhere icon + full name (OI-35) | The other six names fit; screen readers always get the full name |
| UX-11 | Labels «Good when / Bad when», «Conviene / No conviene» (OI-36) | Team lead decision, adopted |
| UX-12 | Log lines name the region (OI-33) | The log has no map |
| UX-13 | Dark theme only in the MVP | One art direction; contrast checked once |
| UX-14 | Continue opens paused | A returning player looks before time moves |
| UX-15 | Map regions on a three-column grid (CR-05); food shown by the food bar's track length, not a chip | Design review: the phase 2 positions and three chips overlapped on a 375 pt phone |
| UX-16 | EP income only in the Species sheet; the society meter gets its own HUD row from stage 3 | Design review: the HUD couldn't hold income and the meter on one row at 375 pt |
| UX-17 | Gene nodes 108 × 88 with the trait level in a corner and a two-line status | Design review: 104 × 76 cut names and statuses |

## 10. How to test (design checks for QA)

1. On a 375 pt phone (iPhone SE size) and a 440 pt phone: every screen fits without horizontal scroll; the map shows all 7 regions with names and dial chips readable.
2. At 200% system text: sheets, cards and lists show every text without cutting; the HUD and map stay at 130% and keep their layout.
3. First run: from «New era» to the first gene developed in under 60 s, following the coach marks.
4. With reduce motion on: no pulsing, sliding or migration dots; arrows instead.
5. Color-blind check (protanopia, deuteranopia, tritanopia simulation): temperature, fed band, species and warnings still distinguishable.
6. Every SimEvent in §5.10 produces its presentation; offers and big warnings pause with the setting on and don't with it off.
7. Every gene node state in §5.6 appears with its look and status line (use a debug seed with offers).
8. Spanish: every screen holds the Spanish texts; numbers use Spanish formats (9,8 mil; 88 %).
9. Screen reader (VoiceOver, TalkBack): the map reads as a list of regions; every control has its label (07 §15).
10. Back gesture closes the top sheet; on the map it opens the pause menu.

## 11. Context for agents

- **The map never takes pinch or pan.** The whole world always fits; adding zoom would hide regions and break the one-glance rule (UX-01). If regions ever don't fit, reduce map padding or chip size, never add zoom.
- **The five-number rule is a constraint, not a suggestion** (plan §1.4). New information goes into a sheet.
- **Widgets read the snapshot only.** The fit preview, fed bands, cause breakdowns, stage checklist and blocked reasons all come from the simulation (architecture §9, CR-04). A widget that computes them would drift from the rules.
- **Shapes encode species.** Circles are always the player; any new species type needs a new shape, not just a color.
