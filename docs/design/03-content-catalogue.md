---
type: design
document: D2.1 content catalogue
status: approved v1 (G2, Julia, 2026-12-05)
owner: Game Content Designer
date: 2026-12-05
inputs:
  - docs/GAME_PLAN.md §2 (approved core, as refined at G1), §4.2 (volumes), §4.3 (targets), §8 phase 2
  - docs/design/01-systems-spec.md v1.1, 02-architecture.md v1.1, schemas/ (V-01..V-19), 01a-spike-report.md (approved G1; CR-01..03 applied after the phase 2 review)
  - docs/design/open-issues.md (OI-11, OI-18, OI-21, OI-29 in particular)
  - wiki/docs/ (elemental origins, genetics, mutation–environment worksheet, P04, P16, failure pressures), sketches D1 and D2
data: assets/data/world.json, origins.json, traits.json, genes.json, events.json, rivals.json, balance.json (contentVersion 0.7.0; written for 0.1.0, values updated by 04c and 04d)
evidence: docs/design/04-balance-report.md, tool/balance/
---

# Evolution Inc. — Content catalogue

This is the readable view of `assets/data/*.json`. **The JSON is the source of truth**: if a number here disagrees with the data, the data wins and this page is out of date. Every number is a balance v1 value, set with the evidence in `04-balance-report.md` and open to tuning in phase 7.

All names, descriptions, flavor, good when / bad when and warning texts are in the JSON as `{en, es}` (OI-12). This page shows English names with their Spanish name, and English texts only; the Spanish (Spain, informal *tú*) is in the data, reviewed by the writer in round 1. The terminology both languages keep is in §15.

## Contents

1. [Volumes against plan §4.2](#1-volumes-against-plan-42)
2. [The world](#2-the-world)
3. [Origins](#3-origins)
4. [Traits](#4-traits)
5. [Gene trees](#5-gene-trees)
6. [Events and climate](#6-events-and-climate)
7. [Rivals](#7-rivals)
8. [Free mutations](#8-free-mutations)
9. [Economy: EP, costs and pacing](#9-economy-ep-costs-and-pacing)
10. [Society, stages and score](#10-society-stages-and-score)
11. [Ecology constants](#11-ecology-constants)
12. [Why it is built this way](#12-why-it-is-built-this-way)
13. [Notes for reviewers](#13-notes-for-reviewers)
14. [Input for phase 3: tutorial beats](#14-input-for-phase-3-tutorial-beats)
15. [Glossary EN ↔ ES](#15-glossary-en--es)

---

## 1. Volumes against plan §4.2

| Content | Plan §4.2 | Catalogue | Validation |
|---|---|---|---|
| Regions | 7, every temperature band, every origin's start | 7: bands −2, −1, 0, 0, 0, +1, +2 (2 cold, 3 mild, 2 hot); each origin has 2–3 start regions | V-01, V-05 |
| Routes | 8–12, 2 change during the era | 10; 1 opens (Land Bridge), 1 closes for 4 epochs (Great Flood) | V-02..V-04 |
| Origins | 4 × (bias + ability) | 4 | V-05 |
| Genes (traits) | 8 | 8 (6 traits + 2 social) | V-06 |
| Tree nodes | ~25 in 3 trees, 2–3 combination genes | 26 in Survival (10), Body (7), Mind (9); 3 combination genes | V-07..V-12 (26 is inside V-11's 23–27 band) |
| Rivals | 2 (one competitor, one predator) | 2 | V-14 |
| Events | ~10 | 10: 4 scheduled + 6 deck | V-13 |
| Stages | 4 | 4 (fixed by the spec) | — |
| Tutorial steps | ~6 | phase 3 (writer); 6 beats proposed in §14 as input | — |

`dart run tool/balance/check_content.dart` validates the seven files against the schemas and V-01..V-19, plus the writer's length limits (names ≤ 20 characters, good when / bad when ≤ 60, flavor ≤ 90, descriptions ≤ 120, warnings ≤ 110): **0 errors, 0 warnings**. What it cannot check is listed in the balance report §2.

## 2. The world

### 2.1 Regions

Cold north at the top, hot south at the bottom of a portrait map, on a three-column grid so no two regions overlap on a 375 pt phone (map positions set in phase 3, CR-05; UX/UI spec §4). Every region is a different answer to "which genes live well here?".

| Id | Name (EN / ES) | T | H | F | Map (x, y) | Role |
|---|---|---|---|---|---|---|
| `pale_crown` | Pale Crown / Corona Pálida | −2 Frozen | 1 Broken | 2 | 0.0, 0.0 | Frozen gate to the north-east. Needs Cold resistance 2 to live comfortably (1 to survive). Entry of the Pale Drifters. |
| `chill_drift` | Chill Drift / Estepa Escarchada | −1 Cold | 0 Open | 4 | 1.0, 0.1 | A rich, isolated cold plain: reachable at the start only through the Pale Crown (cold resistance) or by Air's Windseed; the Land Bridge opens it to the basin around epoch 8. |
| `folded_ridges` | Folded Ridges / Crestas Plegadas | 0 Mild | 2 Rugged | 4 | 0.0, 0.46 | Rich but hard to reach (reach 50% at Mobility 0). Earth's home: Rock Feeding works here. |
| `brimming_basin` | Brimming Basin / Cuenca Rebosante | 0 Mild | 0 Open | 5 | 0.5, 0.34 | The hub: richest region, five routes, contested by both rivals. Water's home; Air may start here too. |
| `cinder_terraces` | Cinder Terraces / Terrazas de Ceniza | +1 Hot | 1 Broken | 3 | 0.5, 0.74 | Hot, broken. Fire's home; the Cinder Stalkers' usual entry. |
| `glare_flats` | Glare Flats / Llanos Cegadores | 0 Mild | 0 Open | 4 | 1.0, 0.56 | Mild and open (food 3 until content 0.4.0): an Air start. Cut from the basin by the Great Flood. |
| `furnace_spires` | Furnace Spires / Agujas del Horno | +2 Scorching | 3 Extreme | 2 | 0.0, 0.92 | Extreme on both dials: only Heat resistance 2 + Mobility 3 (or Earth's Rock Feeding) make it worth holding. |

Total base Food 23 (capacity 2,300). One plain species with the right thermal level holds about 577 individuals across the world (balance report §3.1).

### 2.2 Routes

| Id | Joins | Cost | Open at start | Change |
|---|---|---|---|---|
| `crown_drift` | Pale Crown – Chill Drift | 2 | yes | — |
| `crown_ridges` | Pale Crown – Folded Ridges | 2 | yes | — |
| `crown_basin` | Pale Crown – Brimming Basin | 2 | yes | — |
| `drift_basin` | Chill Drift – Brimming Basin | 1 | **no** | **Land Bridge** opens it for good, epoch 8 ± 1 |
| `ridges_basin` | Folded Ridges – Brimming Basin | 1 | yes | — |
| `basin_terraces` | Brimming Basin – Cinder Terraces | 1 | yes | — |
| `basin_flats` | Brimming Basin – Glare Flats | 1 | yes | **Great Flood** closes it for 4 epochs, epoch 15 ± 1 |
| `ridges_spires` | Folded Ridges – Furnace Spires | 2 | yes | — |
| `spires_terraces` | Furnace Spires – Cinder Terraces | 2 | yes | — |
| `terraces_flats` | Cinder Terraces – Glare Flats | 1 | yes | — |

Costs: 1 between neighbors on easy ground, 2 into or out of the frozen crown and the spires. Transit losses (spec MIG-5) add the destination's terrain above Mobility to the route cost.

### 2.3 Climate and route schedule (one era = 24 epochs)

| Epoch (± jitter) | Event | What changes |
|---|---|---|
| 6–9 | Pale Drifters arrive (rival, §7) | Earlier once the player reaches Complex life |
| 8 ± 1 | **Land Bridge** | `drift_basin` opens for good |
| 10 ± 1, 4 epochs | **Long Winter** | Global climate −1: Mild → Cold, Hot → Mild, the crown to −3 |
| 10–13 | Cinder Stalkers arrive (rival, §7) | During or just after the winter |
| 15 ± 1, 4 epochs | **Great Flood** | `basin_flats` closed |
| 15 ± 1, 3 epochs | **Warm Pulse** | Global climate +1: Mild → Hot, the spires to +3 |
| 20 ± 1, 4 epochs | **Long Winter** (second, content 0.5.0) | The same event again, in the last third |
| every 3 epochs | Local climate shift (spec ENV-2) | One region's Temperature or Food moves ±1 (at most 1 from normal; 70% chance to move back) |
| from epoch 3 | Deck draw, 50% per epoch | §6.2 |

The schedule gives every era the same story shape (calm start, a cold middle, a hot turn, a second winter to answer or pay for) with seed jitter, so experienced players can plan but not script.

## 3. Origins

| Origin | Start regions (rule) | Bias | Ability | Parameters |
|---|---|---|---|---|
| **Air** / Aire | Chill Drift, Brimming Basin, Glare Flats (`terrain ≤ 0`) | Mobility +1 | **Windseed** / Semilla de Viento (`spores`): migrants cross closed routes and reach regions two routes away | `sporeRate` 0.4 |
| **Fire** / Fuego | Cinder Terraces, Furnace Spires (`temperature ≥ +1`) | Heat resistance +1 | **Heat Feeding** / Sustento de Calor (`private_food`): heat covers part of need where it is hot | `temperature` ≥ +1, `shareOfNeed` 0.2 |
| **Earth** / Tierra | Folded Ridges, Furnace Spires (`terrain ≥ 2`) | Strength +1 | **Rock Feeding** / Sustento de Roca (`private_food`): rock covers part of need on rugged ground | `terrain` ≥ 2, `shareOfNeed` 0.45 |
| **Water** / Agua | Brimming Basin, Folded Ridges (`temperature = 0`, `food ≥ 4`) | Efficiency +1 | **Fluid Shape** / Forma Fluida (`dev_speed`): Heat and Cold resistance genes develop and drop twice as fast | `percent` 50 |

Each origin's context, in one line:

| Origin | Shines when | Hurts when |
|---|---|---|
| Air | The map is cut: it settles Chill Drift before the Land Bridge, crosses the Great Flood, and re-seeds regions two routes away after a disaster. Starting in the Drift gives the highest peak population of any start. | It has no food bonus; from the Drift its first gene goes to Cold resistance and the Pale Drifters enter next door; from the basin it shares the hub with Water and both rivals. |
| Fire | It is hot: its start needs no gene, and its food bonus covers 20% of need in two regions (five during the Warm Pulse). | The Long Winter switches Heat Feeding off everywhere but the spires, its home is small and broken (reach 75%), and the Cinder Stalkers enter there. |
| Earth | It holds rugged ground: Rock Feeding (45% of need) works there whatever the climate, and its Strength bias answers rivals and the predator. | Its home reaches only half its food until it buys Mobility, and only two regions feed it. |
| Water | The climate turns: thermal genes arrive in 20–25 ticks, so it can answer a warned event late and drop the gene as soon as it passes. | Its home is the hub both rivals converge on, and the basin gives no harsh-places EP. |

`shareOfNeed` stays below the normal fed level σ* (0.733, or 0.558 at the lowest, with Cooperation 2, Thrift Cells and Common Larder): at `shareOfNeed ≥ σ*` a population would grow without limit. The checker enforces `shareOfNeed` < σ*_min − 0.1 = 0.458 (CR-03; balance report §3.7).

## 4. Traits

| Trait | Max | Upkeep per level | What a level does (spec) | Note |
|---|---|---|---|---|
| Heat resistance / Resistencia al calor | 3 | 0.08 | Cancels one step of heat (DER-2) | |
| Cold resistance / Resistencia al frío | 3 | 0.08 | Cancels one step of cold (DER-2) | |
| Mobility / Movilidad | 3 | 0.05 | Reach on terrain, migration (+30%/level), cheaper crossings (DER-4, MIG-3, MIG-5) | 0.08 until phase 7: it pays only on rough ground (`04c` §2) |
| Efficiency / Eficiencia | 3 | 0.10 | Need ÷ (1 + 0.15 × level) (DER-1) | Pays more the more upkeep you carry |
| Strength / Fuerza | 3 | 0.12 | Weight +25%/level (DER-5); predator exposure ÷ (1 + 0.5 × level) (PRED-1) | "High upkeep" (plan §3.3); worthless alone |
| Intelligence / Inteligencia | 4 | 0.14 | Reach +0.04/level (DER-4); society; knowledge | "Highest upkeep" (plan §3.3) |
| Cooperation / Cooperación | 2 | 0.08 | Hunger deaths −20%/level (GROW-2); cohesion +0.12/level | |
| Communication / Comunicación | 2 | 0.10 | Cohesion +0.08/level; knowledge × (1 + level) | |

Upkeep per capita is `0.1 × (1 + Σ upkeep × level) / (1 + 0.15 × Efficiency)` (DER-1). A species with every level would carry U ≈ 2.3 and keep about 40% of a plain species' numbers, so nobody maxes everything.

## 5. Gene trees

**Reading the table.** *Cost* is `TIER_COST[tier] × costFactor` before growth; the price paid is that × `(1 + 0.15 × genes owned or developing)` (GENE-6), so the 10th gene costs 2.5× its base. *Dev* is development time in ticks (1 tick = 1 s at 1×); Water halves it for thermal genes. *Upkeep* is the trait's upkeep per level, or the gene's own for combination genes. *Gate* is the stage needed to buy it. Tier 1–2 open at Cells, tier 3 at Complex life, tier 4 at Society.

### 5.1 Survival / Supervivencia — enduring heat, cold and scarcity

| Gene (EN / ES) | Tier | Requires | Gate | Cost | Dev | Effect | Upkeep |
|---|---|---|---|---|---|---|---|
| Ember Skin / Piel de Brasa | 1 | — | Cells | 25 | 40 | Heat resistance +1 | 0.08 |
| Heat Vents / Chimeneas de Calor | 2 | Ember Skin | Cells | 50 | 45 | Heat resistance +1 | 0.08 |
| Furnace Core / Núcleo de Horno | 3 | Heat Vents | Complex life | 80 | 50 | Heat resistance +1 | 0.08 |
| Frost Lattice / Malla de Escarcha | 1 | — | Cells | 25 | 40 | Cold resistance +1 | 0.08 |
| Ice Mantle / Manto de Hielo | 2 | Frost Lattice | Cells | 50 | 45 | Cold resistance +1 | 0.08 |
| Glacier Core / Núcleo de Glaciar | 3 | Ice Mantle | Complex life | 80 | 50 | Cold resistance +1 | 0.08 |
| Slow Burn / Combustión Lenta | 1 | — | Cells | 25 | 45 | Efficiency +1; births ×0.9 | 0.10 |
| Thrift Cells / Células Ahorradoras | 2 | Slow Burn | Cells | 50 | 60 | Efficiency +1; hunger deaths ×0.9 | 0.10 |
| Quiet Metabolism / Metabolismo Callado | 3 | Thrift Cells | Complex life | 80 | 75 | Efficiency +1 | 0.10 |
| **Tempered Hide** / Piel Curtida (combination) | 2 | Ember Skin + Frost Lattice | Cells | 50 | 60 | Stress deaths ×0.5 | 0.06 |

| Gene | Good when | Bad when |
|---|---|---|
| Ember Skin | Heat hurts you or closes a region, or the Warm Pulse nears. | No region near you is hot, or the Long Winter is coming. |
| Heat Vents | The heat near you, or on its way, asks for one more level. | The heat near you asks for no more: this only costs food. |
| Furnace Core | The Furnace Spires during the Warm Pulse. | Anywhere else: heat this high is rare. |
| Frost Lattice | Cold hurts you or closes a region, or the Long Winter nears. | No region near you is cold, or the Warm Pulse is coming. |
| Ice Mantle | The cold near you, or on its way, asks for one more level. | The cold near you asks for no more: this only costs food. |
| Glacier Core | The Pale Crown during the Long Winter. | Anywhere else: cold this deep is rare. |
| Slow Burn | Your regions are at capacity: the same food feeds more. | You need to grow fast: early on, or after a crash. |
| Thrift Cells | Your regions are at capacity or shared with a rival. | Food to spare: until your regions fill up, it only costs. |
| Quiet Metabolism | You carry many genes: the more upkeep, the more it saves. | You carry few genes: it barely pays for itself. |
| Tempered Hide | Heat and cold keep catching you one level short. | Stable times, when neither heat nor cold hurts you. |

Flavor (EN): Ember Skin "A glassy outer film that sheds heat before it can cook what is inside." · Heat Vents "Channels that carry heat out through the body like smoke through stone." · Furnace Core "Life that runs hotter than its surroundings and no longer notices the fire." · Frost Lattice "A scaffold of crystal that keeps fluids moving below freezing." · Ice Mantle "A shell of slow ice that the cold has to wear through before it reaches anything alive." · Glacier Core "Life that can almost stop through the coldest night and start again at dawn." · Slow Burn "It burns its food slowly and wastes almost nothing, at the price of slower growth." · Thrift Cells "Small stores that carry each body through lean times." · Quiet Metabolism "Every reaction tuned down to a murmur." · Tempered Hide "Heat-glass and frost-crystal grown into one layer that bends with every change of weather."

### 5.2 Body / Cuerpo — moving, reaching and holding ground

| Gene (EN / ES) | Tier | Requires | Gate | Cost | Dev | Effect | Upkeep |
|---|---|---|---|---|---|---|---|
| Rowing Cilia / Cilios Remeros | 1 | — | Cells | 25 | 45 | Mobility +1 | 0.05 |
| Stride Frame / Armazón Zancudo | 2 | Rowing Cilia | Cells | 50 | 60 | Mobility +1; transit losses ×0.8 | 0.05 |
| Cliff Grip / Agarre de Risco | 3 | Stride Frame | Complex life | 80 | 75 | Mobility +1 | 0.05 |
| Stone Sinew / Tendón de Piedra | 1 | — | Cells | 25 | 45 | Strength +1 | 0.12 |
| Basalt Bulk / Masa de Basalto | 2 | Stone Sinew | Cells | 55 | 60 | Strength +1; births ×0.92 | 0.12 |
| Crag Plates / Placas de Peñasco | 3 | Basalt Bulk | Complex life | 88 | 75 | Strength +1 | 0.12 |
| **Trail Song** / Canto de Senda (combination) | 3 | Stride Frame + Signal Glow | Complex life | 96 | 90 | Migration ×1.25; transit losses ×0.6 | 0.10 |

| Gene | Good when | Bad when |
|---|---|---|
| Rowing Cilia | Low reach on rough terrain, or you need to spread fast. | Reach is already full, or your society must stay compact. |
| Stride Frame | Reach still low, or you lose many on the way. | Reach is already full: it only spreads you thinner. |
| Cliff Grip | Extreme terrain, like the Furnace Spires. | Reach is already full everywhere you live. |
| Stone Sinew | A rival shares your regions, or the predator hunts you. | No rival near you: no one to push aside. |
| Basalt Bulk | Regions shared with a rival or hunted by the predator. | No rival near you, or you need to regrow after a crash. |
| Crag Plates | A strong rival or the predator where you want to stay. | No rival near you: it's dead weight. |
| Trail Song | You want to spread wide, or resettle after a disaster. | You're aiming for a society: spreading lowers cohesion. |

Flavor (EN): Rowing Cilia "Fine threads that row through dust and silt." · Stride Frame "Light jointed struts that carry the body over broken ground." · Cliff Grip "Hooked edges that hold to sheer rock." · Stone Sinew "Mineral fibers that push others aside at the feeding grounds." · Basalt Bulk "Dense bodies that hold their place and are slow to replace." · Crag Plates "Overlapping plates of grown stone." · Trail Song "Groups on the move call to each other, and the way stays open behind them."

### 5.3 Mind / Mente — thinking, sharing and staying together

| Gene (EN / ES) | Tier | Requires | Gate | Cost | Dev | Effect | Upkeep |
|---|---|---|---|---|---|---|---|
| Spark Nodes / Nodos de Chispa | 1 | — | Cells | 25 | 45 | Intelligence +1 | 0.14 |
| Echo Loops / Bucles de Eco | 2 | Spark Nodes | Cells | 55 | 60 | Intelligence +1 | 0.14 |
| Kin Bonds / Lazos de Clan | 2 | Spark Nodes | Cells | 50 | 60 | Cooperation +1 | 0.08 |
| Signal Glow / Destello de Señal | 2 | Spark Nodes | Cells | 50 | 60 | Communication +1 | 0.10 |
| Thought Web / Red de Pensamiento | 3 | Echo Loops | Complex life | 112 | 75 | Intelligence +1 (completes Intelligence 3) | 0.14 |
| Rooted Kin / Clan Arraigado | 3 | Kin Bonds | Complex life | 80 | 75 | Cooperation +1; migration ×0.85 | 0.08 |
| **Common Larder** / Despensa Común (combination) | 3 | Thrift Cells + Kin Bonds | Complex life | 96 | 90 | Hunger deaths ×0.75; cohesion gain ×1.25 | 0.10 |
| Chorus / Coro | 4 | Signal Glow | Society | 110 | 90 | Communication +1; knowledge ×1.15 | 0.10 |
| Far Mind / Mente Perenne | 4 | Thought Web | Society | 132 | 90 | Intelligence +1; knowledge ×1.2 | 0.14 |

| Gene | Good when | Bad when |
|---|---|---|
| Spark Nodes | You're aiming for a society: this is the first step. | You need to grow fast: it costs a lot and gives little yet. |
| Echo Loops | You're aiming for a society and have food to spare. | Your regions are at capacity or under threat. |
| Kin Bonds | Your regions are at capacity or you're aiming for a society. | Food to spare: little hunger to save. |
| Signal Glow | You're aiming for a society, or yours needs cohesion. | No society in sight: it does nothing for survival. |
| Thought Web | You have Cooperation and Communication: a society forms. | Your populations are already struggling: heavy upkeep. |
| Rooted Kin | Your society is losing cohesion and keeps scattering. | A climate shift or the predator: you'll flee more slowly. |
| Common Larder | A large society spread over many regions. | Food to spare, or no society in sight. |
| Chorus | Your society is racing to Civilization. | Your populations are shrinking: costly upkeep for no food. |
| Far Mind | Your society is stable and cohesive: the fastest knowledge. | Hard times: the highest upkeep of any level. |

Flavor (EN): Spark Nodes "Tiny charged knots that remember where the food was." · Echo Loops "Signals that bounce inside the body until they become a plan." · Kin Bonds "Neighbors share what they gather." · Signal Glow "Pulses of light that pass news from group to group." · Thought Web "Many small minds wired into one wide one." · Rooted Kin "Groups that stay together and stay put." · Common Larder "Stores kept for the group, not for the one who gathered them." · Chorus "Every group sings what it has learned until all of them know it." · Far Mind "Thought that outlives the thinker."

### 5.4 Tree rules this catalogue follows

- **Every trait level is reachable** (V-12) and no trait has more genes than levels (V-08). The **last gene of each biased trait is a leaf** (Furnace Core, Cliff Grip, Crag Plates, Quiet Metabolism): the biased origin already has that level, can never buy that gene (V-08 reports it for information), and loses nothing it would need, because no other gene requires it.
- **Combination genes take tier-1 or tier-2 parents** every origin can buy, so no origin is locked out of a combination.
- **Combination genes are permanent and pin their parents** (GENE-7). Good when / bad when no longer say so: the gene sheet adds a "Permanent" line built from the data, naming the genes it locks (OI-32).
- **Good when / bad when carry no numbers** and describe the player's situation, not absolute levels, because origins start with +1 in one trait. The gene sheet shows each effect with its number, generated from the data (OI-31).
- **The society path** (Spark Nodes → Echo Loops → Thought Web, plus Kin Bonds and Signal Glow) costs 292 EP at base, about 600–700 EP at the growth multiplier a player has when buying it. Thought Web is gated at Complex life, so Society cannot come before stage 2.
- **Cohesion can be prepared before the society forms:** Rooted Kin and Common Larder are tier 3 (Complex life). Only the knowledge genes (Chorus, Far Mind) wait for Society. This came out of balancing: with the cohesion genes behind the Society gate, every wide society fell apart the moment it formed (balance report §4.2).
- **Thermal genes develop well within one epoch** (40, 45, 50 ticks; 20, 23, 25 for Water): a gene bought at a one-epoch warning is ready with at least 10 ticks to spare, so a warned Long Winter can always be answered (OI-18; review round 1 cut tiers 2 and 3 from 50 and 60). The checker warns if one ever takes longer.
- **Side modifiers** sit on 8 of the 23 trait genes, each a trade-off in its own right (Slow Burn, Basalt Bulk, Rooted Kin) or a reason to pick one path over another (Stride Frame, Thrift Cells, Chorus, Far Mind). The largest product of migration modifiers one species can hold is 1.25 (Trail Song); with `K_MIG` 0.15 the `MIG_GAIN` worst case, stress included, is 0.591 (aim ≤ 0.6, V-15).

## 6. Events and climate

### 6.1 Scheduled (from `world.json`)

| Event (EN / ES) | In a sentence | Target | Duration | Effect | Warned | Text (EN) |
|---|---|---|---|---|---|---|
| Long Winter / Largo Invierno | the Long Winter / el Largo Invierno | world | 4 epochs | Global climate −1 | yes | "The Long Winter starts next epoch: every region one step colder for four epochs." |
| Warm Pulse / Pulso Cálido | the Warm Pulse / el Pulso Cálido | world | 3 epochs | Global climate +1 | yes | "The Warm Pulse starts next epoch: every region one step hotter for three epochs." |
| Land Bridge / Puente de Tierra | the Land Bridge / el Puente de Tierra | `drift_basin` | instant | Route opens for good | yes | "Next epoch the channel silts up: the Land Bridge will join Chill Drift and Brimming Basin." |
| Great Flood / Gran Crecida | the Great Flood / la Gran Crecida | `basin_flats` | 4 epochs | Route closed | yes | "Next epoch the Great Flood closes the route between Brimming Basin and Glare Flats for four epochs." |

### 6.2 Deck (drawn with 50% chance per epoch from epoch 3; weight = base × stage × era band)

| Event (EN / ES) | In a sentence | Category | Target | Duration | Effect | Warned | Base | By stage (C, CL, S, Civ) | By band (early, mid, late) | Min epoch | Max | Cooldown |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Drought / Sequía | the Drought / la Sequía | food | a region with Food ≥ 3, inhabited | 2 | Food −2 (temporary; extra stock spoils) | yes | 3 | 0.5, 1, 1, 1 | 0.8, 1, 1.2 | 3 | 5 | 3 |
| Mineral Bloom / Floración Mineral | the Mineral Bloom / la Floración Mineral | food | a region with Food ≤ 4 | 2 | Food +2 (temporary) | no | 2.5 | 1, 1, 1, 1 | 1.2, 1, 0.7 | 3 | 4 | 2 |
| Eruption / Erupción | the Eruption / la Erupción | disaster | an inhabited region with T ≥ 0 and Terrain ≥ 1 | 1 | 25% of every population there at once; stock ×0.3; Temperature +1 for the epoch | yes | 2 | 0.3, 1, 1, 1 | 0.6, 1, 1.4 | 5 | 3 | 4 |
| Blight / Plaga | the Blight / la Plaga | disease | an inhabited region | 1 | 0.4% per tick × crowding (about 30% over the epoch at capacity) | yes | 2 | 0, 1, 1.3, 1.3 | 0.5, 1, 1.3 | 6 | 4 | 5 |
| Uplift / Levantamiento | the Uplift / el Levantamiento | disaster | a region with Terrain ≤ 2 | instant | Terrain +1 for good | yes | 1 | 1, 1, 1, 1 | 0.8, 1, 1 | 4 | 2 | 6 |
| Burning Hail / Granizo Ardiente | the Burning Hail / el Granizo Ardiente | cosmic | every region | instant | 20% of every population; stock ×0.5 | yes | 1.5 | 0, 0.5, 1, 1 | 0, 0, 1 | 17 | 1 | 0 |

Each deck event changes what a player does next: a Drought warning is a reason to buy Thrift Cells or accept losing a region; an Uplift turns a region into Earth country and makes Mobility worth its upkeep; a Blight punishes regions at capacity, so a player may welcome a smaller population; a Mineral Bloom (unwarned, the only good surprise) invites a quick colony. The harshest events sit late (Burning Hail only in the last band, from epoch 17; Eruption and Blight weighted up), as plan §3.4 asks. The first epochs carry only food events and the rare Uplift, so a new player meets the deck gently (E4).

The **local climate shift** (OI-16) is a rule, not a deck event: every 3 epochs, one region's Temperature or Food moves one step, at most one from normal, with a 70% pull back.

## 7. Rivals

| | **Pale Drifters** / Errantes Pálidos (competitor) | **Cinder Stalkers** / Cazadores de Ceniza (predator) |
|---|---|---|
| Arrival | Epoch 6 at the earliest, once the player reaches Complex life; epoch 9 at the latest | Epoch 10 at the earliest, once the player reaches Complex life; epoch 13 at the latest |
| Entry filter (normal dials, CR-02) | Temperature ≤ −1 and Terrain ≥ 1 → the Pale Crown | Temperature ≥ 0 and Terrain ≥ 1 → Folded Ridges, Cinder Terraces or Furnace Spires; it enters the one where it fits best right now (fit × reach under the current dials), usually Cinder Terraces |
| Start population | 20 | 15 |
| Base levels | Cold resistance 2, Mobility 1, Intelligence 1 | Heat resistance 2, Mobility 1, Intelligence 1 |
| AI (RIV-3) | every 3 epochs, noise 0.05, traits: Cold resistance, Mobility, Heat resistance | every 3 epochs, noise 0.05, traits: Heat resistance, Mobility, Cold resistance |
| Plays like | A lean grazer that owns the cold. It pushes into the basin during the Long Winter and retreats in the Warm Pulse. | A hunter of the warm south. Prey covers 10–20% of its need; Strength cuts what it catches, cold keeps it out. |
| Beaten by | Cold resistance where you want to stay north; Strength or Efficiency in the basin; or simply ceding the north | Strength (exposure ÷ (1 + 0.5 × level)), living in the cold, or out-growing it on rugged ground |

**Why these numbers (OI-21).** Growth-based migration means the species with the higher competition index (fit × reach × (1 + 0.25 × Strength) ÷ (upkeep × σ*)) takes any region both can reach. A society-building player carries Intelligence 3, Cooperation and Communication, upkeep a rival never needs, so a lean rival would take every mild region (first balance pass: the competent player went extinct in 69% of runs). The catalogue prevents that foregone conclusion in four ways:

1. **Rivals pay comparable upkeep.** Each carries an Intelligence level ("they remember", "a cunning hunter"), so a plain rival scores 9.9 in the basin against 9.0 for a society with nothing else, 10.4 with Efficiency 2 and 11.8 with Strength 2 (balance report §3.4). Investment decides who holds the hub.
2. **Rival AIs cannot raise Strength or Efficiency**, so they never turn into lean super-competitors; they adapt only along their niche (thermal levels, Mobility), and their free mutations add upkeep that often hurts them.
3. **Each rival owns a climate, and the climate moves.** The Drifters score 9.9 in the cold and 5.7 when the basin warms; the Stalkers the reverse. The Long Winter and Warm Pulse swing the hub between them, so the thermal genes a player buys decide who holds it in each phase.
4. **Each build has a home.** Wide (Mobility) holds the Folded Ridges (8.2 against the rivals' 7.8); tall and strong hold the basin; thermal levels hold the fringes.

The competitor arrives first (one rival at a time to learn) and the predator lands in the middle of the Long Winter, when the hot south is mild and both rivals push towards the centre: the mid-game crunch the stage loop asks for.

## 8. Free mutations

`K_FREE` 0.2 per epoch (about 4–5 offers per era, each open for 30 ticks). The offered gene is free and needs no slot (OFFER-2); the drawback is drawn by weight:

| Drawback (EN / ES) | Kind | Effect | Weight |
|---|---|---|---|
| Heavy gene / Gen pesado | upkeep surcharge | The gene costs double upkeep while kept; if it can be dropped, dropping it ends the surcharge (combination genes and pinned parents can't be dropped) | 3 |
| Slow births / Natalidad baja | timed modifier | Births ×0.8 for 3 epochs | 2 |
| Brittle phase / Fase frágil | timed modifier | Stress deaths ×1.5 for 3 epochs | 2 |
| Lean phase / Fase de escasez | timed modifier | Hunger deaths ×1.3 for 3 epochs | 2 |
| Mutation toll / Merma por mutación | population loss | Every player population −15% at once | 2 |
| Greedy cells / Células voraces | timed modifier | Upkeep ×1.2 for 3 epochs | 1 |

No drawback touches migration, so `M_MIG_MAX` stays at 1.25. Every drawback bites from the moment it is accepted: review round 1 replaced Easy prey (predation ×1.4), which did nothing before the Stalkers arrived at epoch 10 or later. Each still reads differently in context: Brittle phase is nothing in a mild calm, Greedy cells hurts most at capacity, Mutation toll hurts most just before a stage check. Rivals get free mutations at the same rate, with no drawback (OFFER-4).

## 9. Economy: EP, costs and pacing

| Constant | Value | Meaning |
|---|---|---|
| `TICK_SECONDS`, `TICKS_PER_EPOCH`, `EPOCHS_PER_ERA` | 1 s, 60, 24 | 1 epoch = 1 minute; era = 24 minutes at 1× (E2) |
| `EP_START` | 25 | The first tier-1 gene is affordable at placement (E1) |
| `K_EP` | 0.052 | EP/tick = 0.052 × √P: 0.52 at P 100, 0.90 at 300, 1.16 at 500 (0.065 before pickups, CR-07) |
| `K_HARSH`, `HARSH_MAX` | 0.24, 2 | Up to +0.24 EP/tick when every population lives in harsh but survivable places (harshness 1–2) |
| `EP_COLONY` | 10 | First settlement of each region |
| `EP_STAGE` | 40 / 60 / 40 | Complex life / Society / Civilization |
| `TIER_COST` | 25, 50, 80, 110 | Base cost by tier |
| `K_COMPLEX` | 0.11 | Each gene owned or developing raises prices 11% (0.15 until content 0.4.0) |
| `DEV_SLOTS` | 2 | Two genes develop at once: enough to answer a warned climate event with two levels |
| `DROP_PERCENT` | 50 | Dropping takes half the development time |

A competent run earns about 1,500 EP over the era and spends it on about 15 genes, plus 3–4 drops and 7 offers: one decision every 56 s on average, and a gene affordable again 30–44 s (median) after each purchase (E3, balance report §4.4).

`K_HARSH` started at 0.6. At that value it doubled early income for any start on broken ground and gave Fire and Earth a two-epoch head start, so it was halved: natural selection is a bonus, not the main income.

## 10. Society, stages and score

| Constant | Value | Effect |
|---|---|---|
| `P_COMPLEX`, `COMPLEX_REGIONS` | 450, 2 (core) | Complex life at about epoch 3.5 for any policy, random included (E4) |
| `SOC_INT`, `SOC_COOP`, `SOC_COMM` | 3, 1, 1 (core) | Society |
| `C_START` | 0.65 | Cohesion when the society forms |
| `C_BASE` | 0.38 | Cohesion target before genes and pressures (was 0.5 before CR-01) |
| `K_COH_COOP`, `K_COH_COMM` | 0.12, 0.08 per level | Social genes raise the target |
| `K_COH_HUNGER` | 0.6 | Hunger counts only the shortfall below each population's normal fed level (CR-01, GROW-4): a society at capacity pays nothing; populations at half their normal level cost 0.3 |
| `K_COH_SPREAD`, `SPREAD_FREE` | 0.06 per region, 3 | A 7-region society loses 0.24 |
| `K_COH_RATE` | 0.02/tick | Cohesion closes 2% of the gap to its target per tick |
| `C_MIN` | 0.5 | Knowledge grows only at or above it |
| `K_KNOW`, `K_CIV`, `K_DECAY` | 0.016, 1,000, 0.002 | 4–8 epochs from Society to Civilization; knowledge decays slowly while cohesion is short |
| `W_EPOCH`, `W_PEAK` | 10 per epoch, 5 per √pop | Rank runs within a stage |
| `W_STAGE` | 0 / 1,500 / 3,000 / 4,500 | Stage first (OI-02): each step (1,500) exceeds the most epochs and peak can add (1,228 with the V-15 peak bound) |

What a society has to hold together, at capacity and with no famine (target = 0.38 + 0.12 × Cooperation + 0.08 × Communication, ×1.25 with Common Larder, − 0.06 per settled region beyond 3): Cooperation 1 + Communication 1 keeps 4 settled regions cohesive (0.52); 5 regions need Cooperation 2 (0.58) or Communication 2 (0.54); 6–7 regions need both (0.60 and 0.54), and Common Larder adds the margin a drought or a rival eats (0.64 at 7 regions). Famine now costs more than before (0.6 per unit of hunger instead of 0.4), so a society that outgrows its food loses cohesion fast. Spreading wide raises population, EP and knowledge (knowledge grows with √P) but costs cohesion: that is the society stage's main decision, and Mobility, thermal genes and Rooted Kin are how a player steers it (the player never controls migration directly).

Typical scores: Survivor ≈ 1,860 (Complex life + 24 epochs + peak), Society ≈ 3,360, Civilization ≈ 4,860. Within Civilization runs, peak population spreads scores by about ±15.

## 11. Ecology constants

| Constant | Value | Why |
|---|---|---|
| `K_CAP`, `K_REGROW`, `REGROW_FLOOR`, `GATHER_SHARE` | 100, 4, 0.05, 0.12 | Spike values kept: `x*` = 0.177 (≥ 0.15, V-15) |
| `U0` | 0.1 | Base need |
| `K_EFF` | 0.15 | One Efficiency level saves 13% of need, minus its own upkeep |
| `T_EFF_LIMIT` | 3 | Level-3 resistance still cancels any stress |
| `K_T`, `K_STRESS`, `FIT_MIN` | 0.25, 0.01, 0.1 | Stress 1 is survivable (−23% numbers, growth 0.4%/tick); stress 2 is lethal over time (−1.25%/tick) |
| `K_H`, `K_INT`, `REACH_MIN` | 0.25, 0.04, 0.25 | Each terrain step above Mobility costs a quarter of reach |
| `K_STR` | 0.25 | Strength +1 = −6% alone, +17% contested |
| `K_BIRTH`, `K_NATURAL`, `K_STARVE` | 0.025, 0.005, 0.05 | Doubling in about 35 ticks; σ* = 0.733 (as in the spike, on a 0.5× clock) |
| `K_COOP` | 0.2 | Cooperation 1 at capacity: +1% net (it pays its own upkeep) |
| `K_PRED`, `PRED_HALF`, `PRED_MAX_SHARE`, `K_DEF`, `K_PREY_FOOD` | 0.03, 100, 0.02, 0.5, 1.5 | The predator takes 0.5–1% of its prey per tick; Strength 2 cuts that by a third; prey covers 10–20% of its need |
| `K_MIG`, `K_MOB`, `MIG_MARGIN`, `MIG_MAX_SHARE`, `K_TRANSIT` | 0.15, 0.3, 0.05, 0.15, 0.15 | `MIG_GAIN` worst case 0.591 (stress 1, Mobility 3, Trail Song; aim ≤ 0.6, V-15). `K_MIG` was 0.2 before review round 1 (worst case 0.79) |
| `P_START`, `P_FOUND`, `P_MIN`, `P_COLONY` | 30, 0.5, 1, 10 | `P_START` 30 fills the first region an epoch sooner (content 0.5.0); the rest are spike values |
| `CROWDING_CAP`, `REPORT_THRESHOLD` | 3, 0.1 | Blight math; E8 |
| `SHIFT_*`, `DECK_*`, `BAND_EDGES`, `RIVAL_DEV_TICKS`, `OFFER_TTL_TICKS`, `OFFER_APT_CHANCE`, `OFFER_REPEAT_EPOCHS` | 3 epochs, 0.5, 0.7, 1; epoch 3, 0.5; 0.33, 0.67; 60; 30; 0.7; 8 (CR-10) | §2.3, §6, §7, §8 |

## 12. Why it is built this way

- **One map, many niches.** Seven regions differ on at least two dials each, so no single gene set fits them all: thermal levels on both sides cost 0.48 upkeep, Mobility for the ridges and spires another 0.24. A species chooses which part of the world it is built for, and the climate schedule moves that choice twice per era.
- **The hub is contested on purpose.** The richest region touches five routes and both rivals' climates. Holding it is the mid-game question, answered by Strength, Efficiency or thermal timing, never by default.
- **Isolation gives Air a real edge.** Chill Drift is the second-richest region and starts cut off. Air settles it from the start; others need Cold resistance through the crown or wait for the Land Bridge. The Great Flood later cuts the basin from the flats, and Air's Windseed ignores it.
- **A symmetric climate map.** Two cold, three mild, two hot regions. With three hot regions (Glare Flats was first Hot), Fire's Heat resistance bias paid off all era and the Long Winter never reached its home: Fire led every configuration (balance report §4.3).
- **Abilities are contextual, not flat bonuses.** Fire's food depends on the climate (off in the Long Winter, wider in the Warm Pulse); Earth's on terrain (reliable, few regions); Water's speed only matters when the climate turns; Air's reach only when the map is cut. Each origin has a phase of the era where it leads and one where it suffers (§3).
- **Combination genes are commitments.** All three are permanent and pin their parents, so they read as a strategic choice (generalist hide, roaming society, sharing society), not as a free upgrade.
- **Every gene earns its place in some context and costs in another.** The good when / bad when pairs come from the equilibrium checks in balance report §3.3 (for example Strength −6% alone, +17% contested; a thermal level −4% unused, +23% when it removes stress 1).
- **Names are elemental and original.** Bodies are glass, crystal, basalt, ember, signal-light; places are crowns, drifts, terraces, spires. No creature anatomy (fur, fins), and no names taken from existing games.

## 13. Notes for reviewers

**Review round 1 (2026-12-05), applied.**

- **Game Systems Designer (rules):** CR-01 (cohesion counts hunger only below the normal fed level), CR-02 (start rules and rival entry filters read normal dials) and CR-03 (private-food bound) are accepted and in spec v1.1; the content follows them (`C_BASE` 0.38, `K_COH_HUNGER` 0.6). Also fixed: the Heavy gene text no longer promises a drop that doesn't always exist; `K_MIG` 0.2 → 0.15; tier-2/3 thermal genes 45/50 ticks; Easy prey replaced by Greedy cells; Burning Hail from epoch 17; Eruption only on inhabited regions. Combination genes pinning their parents is intended (GENE-7).
- **Writer (texts):** every good when / bad when rewritten to ≤ 60 characters in both languages, without numbers and relative to the player's situation; renames (Glacier Core, Rowing Cilia, Echo Loops, Burning Hail, Heavy gene, Slow births, and Spanish names that clashed with game words or other names); descriptions and warnings shortened and aligned with the events' names; no Spanish text genders the reader. Terminology in §15.
- **Re-measured:** balance report v1.1 (competent 94% Civilization, random 0.3%, origins 90–98%).

**Decided at G2 (Julia, 2026-12-05):** keep today's difficulty and set the final one in phase 7 from playtests, fixing any origin gap it exposes (OI-38); keep survival gentle and decide on more danger in phase 7 (OI-39). Phase 3 inputs from the review are OI-31 to OI-37.

## 14. Input for phase 3: tutorial beats

Plan §4.2 asks for about 6 tutorial steps; the writer and designer own them in phase 3. Proposed beats, matching where the content first asks something of the player:

1. **Pick an origin and place life.** Each origin's start regions light up; the first gene is affordable at once.
2. **Your first gene.** A thermal level for Air (both starts are a step off Mild), Mobility for Earth (reach 50% at home), Efficiency or a society gene for Water and Fire.
3. **Watch it spread.** Hunger and stress push populations into neighbors; settling a region pays 10 EP.
4. **Complex life** (about minute 4). Tier 3 opens; the society path begins.
5. **A warning.** The Long Winter is announced one epoch ahead: buy a Cold level now, drop it when it ends.
6. **Society and cohesion.** Spread costs cohesion; social genes and staying compact restore it; knowledge fills only while cohesion holds.

## 15. Glossary EN ↔ ES

The writer's terminology (review round 1). Same concept, same word, every time, in every text of the game.

| EN | ES | Note |
|---|---|---|
| region | región | |
| route | ruta | Never "road" or "camino". |
| population | población | |
| species | especie | Feminine, but never let it gender the reader (*tú*). |
| gene / level | gen / nivel | |
| upkeep | mantenimiento | |
| Food (the dial) / food | Alimento / alimento | Never "comida". |
| reach | alcance | |
| at capacity | al límite | Same as the fed band (OI-11). Not "full" or "crowded". |
| shared with a rival / contested | compartida con un rival / disputado | |
| food to spare | sobra alimento | |
| hunger deaths | muertes por hambre | |
| deaths from heat and cold | muertes por calor y frío | |
| births | nacimientos | |
| crash (population) | desplome | |
| migration / losses on the way | migración / pérdidas por el camino | |
| climate shift | cambio de clima | |
| develop / drop | desarrollarse / descartar | |
| permanent | permanente | |
| epoch / era | época / era | "Época" only for the game's unit. |
| step, for Temperature | grado | |
| step, for Food and Terrain | punto | |
| Frozen, Cold, Mild, Hot, Scorching | Helado, Frío, Templado, Cálido, Abrasador | |
| Open, Broken, Rugged, Extreme | Abierto, Quebrado, Escarpado, Extremo | |
| rough terrain | terreno abrupto | Generic, for Broken or worse. |
| Heat resistance, Cold resistance, Mobility, Efficiency, Strength, Intelligence, Cooperation, Communication | Resistencia al calor, Resistencia al frío, Movilidad, Eficiencia, Fuerza, Inteligencia, Cooperación, Comunicación | Capitalized as stats. |
| Cells, Complex life, Society, Civilization | Células, Vida compleja, Sociedad, Civilización | |
| cohesion / knowledge | cohesión / conocimiento | |
| the predator / rival | el depredador / rival | One predator: always "the predator". |
| Long Winter, Warm Pulse, Land Bridge, Great Flood | Largo Invierno, Pulso Cálido, Puente de Tierra, Gran Crecida | Never "ice age" or "warm period". |
| the whole world | el mundo entero | Never "todo el mundo", which means "everybody". |

Fixed phrases for good when / bad when: at capacity / al límite; food to spare / sobra alimento; you're aiming for a society / buscas una sociedad; no society in sight / ninguna sociedad a la vista; you need to grow fast / necesitas crecer rápido; no rival near you / ningún rival cerca; reach is already full / tu alcance ya es total; heat (cold) hurts you / el calor (el frío) te daña.

Capitalization: names in both languages (origins, abilities, regions, genes, trees, events, rivals); trait names as stats; drawbacks in sentence case; English capitalizes dial labels ("Hot or Scorching regions"), Spanish lowercases them as adjectives ("regiones cálidas") and capitalizes a label only as a noun ("por encima de Templado"). Spanish percentages: "20 %" with a non-breaking space.
