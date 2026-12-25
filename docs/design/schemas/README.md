---
type: design
document: D1.3 content schemas and validation rules
status: approved v1.2 (CR-02, CR-03 and the MIG_GAIN worst case applied, 2026-12-05; CR-07 and CR-08 specified and built in the engine, 2026-12-22)
owner: Game Systems Designer
date: 2026-12-05
inputs:
  - docs/GAME_PLAN.md §4.2, §6.4
  - docs/design/01-systems-spec.md
---

# Content schemas and validation rules

All tunable content is JSON in `assets/data/` (plan §6.4). One JSON Schema per file, plus shared definitions:

| Content file | Schema | Spec rules |
|---|---|---|
| `world.json` | `world.schema.json` | ENV, FOOD, MIG-5 |
| `origins.json` | `origins.schema.json` | RUN-2, GENE-8, DER-7, MIG-3 |
| `traits.json` | `traits.schema.json` | GENE-1, DER-1 |
| `genes.json` | `genes.schema.json` | GENE |
| `events.json` | `events.schema.json` | EVT, ENV-3 |
| `rivals.json` | `rivals.schema.json` | RIV, PRED |
| `balance.json` | `balance.schema.json` | every constant of spec §4.2; `difficulty` (DIFF-2) |
| `map.json` | `map.schema.json` | none: display only (`docs/design/08-landscape-ux.md` §5) |
| `achievements.json` | `achievements.schema.json` | none: read by the app only (`docs/design/10-achievements.md`) |
| — | `common.schema.json` | shared definitions (ids, texts, filters, enums) |

Each content file starts with `"$schema": "../../docs/design/schemas/<file>.schema.json"` and `"schemaVersion": 1`, so editors validate as you type. The content version of the whole set lives once, in `balance.json` (`contentVersion`).

**Naming.** Spec constants are `UPPER_SNAKE`; in `balance.json` they appear under the mechanical lowerCamelCase name (`K_CAP` → `kCap`, `REGROW_FLOOR` → `regrowFloor`); each schema property's description repeats the spec name, unit and rule. Enum values and ids are `snake_case`; property names are `lowerCamelCase`.

## Who enforces what

- The **schemas** check each file on its own: shapes, types, enums, structural ranges, required texts in both languages.
- The **content test** (`test/sim/content_test.dart`, phase 5) runs the Dart `ContentValidator` (`lib/sim/content/content_validator.dart`), which implements every schema check that matters at runtime **and** the cross-file rules below. The app ships no JSON-Schema library: the Dart validator is the gate, the schemas are the contract and the editor aid. Each rule below gets one failing fixture in the test, so every check is proven to fire.
- **Errors** fail the test (and so block a merge). **Warnings** are printed and reported in the balance report.

## Validation rules

| Id | Files | Rule | Level |
|---|---|---|---|
| V-01 | world | Exactly 7 regions; region ids unique. | error |
| V-02 | world | Route ids unique; each route joins two different existing regions; no two routes join the same pair; 8–12 routes. | error |
| V-03 | world, events | Connectivity: every region can be reached from every origin's start regions over routes that are open at the start or opened by the route schedule. | error |
| V-04 | world, events | `climateSchedule` entries reference `scheduled` events whose target is `world` and that have a `global_climate` effect; `routeSchedule` entries reference `scheduled` events with target `route` and a `route` effect, and an existing route; `epoch + jitterEpochs ≤ EPOCHS_PER_ERA − 1` and `epoch − jitterEpochs ≥ 1`; two route-schedule windows (start − jitter .. end + jitter) never overlap on one route; the route schedule contains at least one closing and one opening (plan §3.4; warning if not exactly two entries). Every `scheduled` event is referenced at least once (warning). | error / warning |
| V-05 | origins, world, traits | Exactly the 4 origin ids, once each; `traitBias` is a trait (social genes allowed); each `startRule` (a `dialFilter`) matches at least one region on its normal dials, exactly as RUN-2 reads it (CR-02); no two origins have the same set of matching start regions (warning). At most one origin has `firstEra` (CR-31). A `private_food` ability's condition is met by at least one region (warning). | error / warning |
| V-06 | traits | Exactly the 8 trait ids, once each; `kind` is `social` for cooperation and communication, `trait` otherwise; `maxLevel` equals the approved core: 3 for heat_resistance, cold_resistance, mobility, efficiency, strength; 4 for intelligence; 2 for cooperation and communication. | error |
| V-07 | genes | Gene ids unique (and distinct from every other content id); `tree` exists; every `requires` id exists; the `requires` graph has no cycle; a child's `tier` ≥ each parent's tier and its `stage` ≥ each parent's stage; a combination gene's two parents are not ancestors of one another. | error |
| V-08 | genes, traits | For each trait, the number of genes with `trait_level` of that trait ≤ its `maxLevel` (more could never all be owned). Every gene is reachable: from a root, following `requires`, with every parent buyable before it. A gene that only one origin cannot buy because of its bias is reported for information. | error / info |
| V-09 | genes | Every gene has non-empty `goodWhen` and `badWhen` in every language (pillar P1). | error |
| V-10 | genes, traits | Every gene costs upkeep: a gene with a `trait_level` effect raises a trait whose `upkeepPerLevel > 0` and has no `upkeep` field; a gene without one has `upkeep > 0` (schema). | error |
| V-11 | genes | A gene has at most one `trait_level` effect; a combination gene has none; modifier keys are in the closed list; at most one modifier per key per gene. 2–3 combination genes in total (plan §4.2: warning outside). Each tree has at least one root. 20–32 genes (schema); warning outside 23–27 (plan "~25"). | error / warning |
| V-12 | genes | Every trait has at least one gene that raises it (a player can develop every trait). | error |
| V-13 | events | Event ids unique. **Effects fit the target** (schema): `global_climate` only with target `world`; `route` only with target `route`; `dial_delta`, `stock_fraction` and `population_loss` only with `region` or `all_regions`. **Instant events** (`durationEpochs: 0`) carry only one-shot effects (schema): `stock_fraction`, `population_loss` with `perTick: false`, `dial_delta` with `permanent: true`, `route` with `permanent: true`; so a zero-length global climate, temporary dial or route change, or per-tick loss is rejected. `crowdingScaled` only with `perTick: true` (schema). An event with a `global_climate`, `route`, permanent `dial_delta`, or `population_loss` effect has `warn: true` (big events are warned, plan §2.1). `scheduled` events have no deck fields and deck events have all of them (schema); a deck event's `minEpoch ≤ EPOCHS_PER_ERA − 1`, and if it warns, `minEpoch ≤ EPOCHS_PER_ERA − 2` (it must be able to start before the era ends, spec EVT-2); at least one deck event can be drawn in each band (warning). 8–12 events (plan "~10": warning outside). | error / warning |
| V-14 | rivals, balance | Two rivals; exactly one with `predator: true`; `arrival.minEpoch ≤ arrival.maxEpoch ≤ EPOCHS_PER_ERA − 1` (never warned for an epoch the era will not reach); `entry` (a `dialFilter`) matches at least one region on its normal dials, exactly as RIV-2 reads it, so arrival never needs a fallback (CR-02); `startPopulation ≥ P_MIN` (else the rival dies on arrival); every `baseLevels` value ≤ that trait's `maxLevel`; `ai.traits` non-empty. | error |
| V-15 | balance | Orderings: `P_FOUND ≤ P_MIN < P_COLONY < P_COMPLEX`; `P_START ≥ P_MIN` (else the species dies on tick 0); `TIER_COST` non-decreasing; `W_STAGE` non-decreasing from cells to civilization, and stage first (OI-02): each step `W_STAGE[s+1] − W_STAGE[s]` is greater than `W_EPOCH · EPOCHS_PER_ERA + W_PEAK · sqrt(peak bound)`, where the peak bound is the world's total capacity divided by the smallest possible upkeep per capita; `BAND_EDGES[0] < BAND_EDGES[1]`; `K_COOP · maxLevel(cooperation) < 1`; `C_MIN ≤ 1`. **Private food is bounded (CR-03):** every `private_food` ability has `shareOfNeed < σ*_min − 0.1`, where `σ*_min = (K_NATURAL + K'_min) / (K_BIRTH · M_BIRTHS_MAX + K'_min)`, `K'_min = K_STARVE · (1 − K_COOP · maxLevel(cooperation)) · M_STARV_MIN`, `M_STARV_MIN` is the lowest and `M_BIRTHS_MAX` the highest product of `starvation` and `births` modifiers one species can hold at once (owned genes plus active timed drawbacks, computed from `genes.json` and `offerDrawbacks`; 1 when none) (spec DER-7, GROW-4: at or above `σ*`, private food alone lets a population grow without limit). Sanity (warnings): migration flow gain, **worst case over stress** (spec MIG-3): the largest `MIG_GAIN(s, M_SD) = 2 · K_MIG · (1 + K_MOB · maxLevel(mobility)) · M_MIG_MAX · (1 − σ*_s · φ_s) · (K_NATURAL + K_STRESS · s · M_SD + K_STARVE) / K_BIRTH`, with `φ_s = max(FIT_MIN, 1 − K_T · s)` and `σ*_s = (K_NATURAL + K_STRESS · s · M_SD + K_STARVE) / (K_BIRTH · φ_s + K_STARVE)`, over every `s = 0..T_EFF_LIMIT` with `σ*_s < 1` and every product `M_SD` of `stress_deaths` modifiers one species can hold at once (including 1); `M_MIG_MAX` is the largest product of `migration` modifiers. Warn at ≥ 1 (flows overshoot and can bounce with transit deaths); aim for ≤ 0.6; equilibrium stock share `x*` (spec FOOD, informative note) ≥ 0.15; `ERA_TICKS · TICK_SECONDS` between 20 and 30 minutes (E2); `σ* = (K_NATURAL + K_STARVE) / (K_BIRTH + K_STARVE) < 1` (otherwise populations never grow). | error / warning |
| V-16 | all | Every localized text has `en` and `es`, both non-empty. | error |
| V-17 | all | Ids match `^[a-z][a-z0-9_]{1,47}$` and are unique across all files of their kind; the species id `player` is reserved. Process rules (save compatibility, architecture §11.3): released ids are never renamed or removed, and `TICKS_PER_EPOCH` and `EPOCHS_PER_ERA` never change, without a major `contentVersion` bump. | error |
| V-18 | balance | Core values: `socInt = 3`, `socCoop = 1`, `socComm = 1`, `complexRegions = 2` (plan §2.6; also `const` in the schema). Changing them needs a `CR-xx` approved by Julia. | error |
| V-19 | all | Every file's `schemaVersion` is one the loader supports (still 1 after CR-07 and CR-08: content ships with its engine, so new required keys need no bump); `contentVersion` is a semantic version. | error |
| V-20 | balance | Pickups (CR-07): `PICKUP_TTL_TICKS ≤ PICKUP_EVERY_TICKS` (a pickup left to its last moment never blocks the next, spec PICK); `PICKUP_MIN_EP` and `EP_COLONY` are whole numbers (the map prints them). Warnings: pickups worth more than a quarter of passive income, `PICKUP_CHANCE · PICKUP_INCOME_TICKS / PICKUP_EVERY_TICKS > 0.25` (they are meant to be small); `PICKUP_TTL_TICKS · TICK_SECONDS / 4 < 8` seconds (too short to catch at 4×). | error / warning |
| V-21 | balance, rivals, genes | Difficulty (CR-08): exactly the levels `gentle`, `normal`, `harsh`, each stating every lever; **`gentle` is neutral** (factors 1, offsets 0, `playerModifiers` empty). For **each** level, on its effective catalog (spec DIFF-1): `DECK_CHANCE ≤ 1`; every rival's `arrival.minEpoch ≥ 1`, and V-14 holds; V-15 holds, with the level's `playerModifiers` as constant factors: `starvation` and `births` in CR-03's `σ*_min`, and `stress_deaths`, `starvation` and `migration` in `MIG_GAIN` (multiply `K_STRESS`, `K_STARVE` and `M_MIG_MAX`). Warnings: a population at stress 1 can't grow even fully fed, `K_BIRTH · (1 − K_T) · M_births ≤ K_NATURAL + K_STRESS · M_stress_deaths` (no «hard but survivable» places left, I-11); Normal and Harsh are the same. | error / warning |
| V-22 | events | `nameInSentence` is the event's `name` after an article in lower case, in each language: «the» in English; «el», «la», «los» or «las» in Spanish. | error |

### The map's geometry

`map.json` is read by the app only, so its checks live there: `MapGeometryValidator` (`lib/app/map_geometry_validator.dart`), run at start in debug builds and by `test/app/map_geometry_test.dart`, with one failing fixture per rule. Shapes are sampled at 12 points per curve. All are errors.

| Id | Rule |
|---|---|
| M-01 | `schemaVersion` is supported; region and route ids are those of `world.json`, in the same order. |
| M-02 | No outline crosses itself. |
| M-03 | Two lands are at least 3 units apart. |
| M-04 | Each route's path starts inside its land `a` and ends inside its land `b`. |
| M-05 | Every anchor is inside its land. |
| M-06 | Every `border` route has a `seam`. |
| M-07 | No land enters x < 205 or x > 800 below y 385 (the corner buttons); names, chips and marks stay above y 410 and bonuses above y 363 (the news line, of one line and of two large ones). |
| M-08 | No `relief` anchor stands in the room of the row of populations: within 88 units of `marks` sideways, 35 above it or 47 below it. A grey peak there reads as one more rival. |

### Achievements

`achievements.json` is read by the app only (CR-20, `docs/design/10-achievements.md`), so its checks live there: `AchievementValidator` (`lib/app/achievements/achievement_validator.dart`), run at start in debug builds and by its test, with one failing fixture per rule. It is not part of the content hash. All are errors.

| Id | Rule |
|---|---|
| A-01 | `schemaVersion` is supported; ids are unique. Released ids are never renamed, reused or removed: notebooks refer to them. |
| A-02 | Every reference exists: regions, events, rivals, traits, origins. |
| A-03 | Every condition can be met: `min` and `max` within the 7 regions, `max` ≥ `min` and ≥ the regions in `include`; `minLevel` ≤ the trait's `maxLevel`; `combinations` ≤ the combination genes that exist; `max` genes ≥ 5 at Society or Civilization (what Society needs); `count` ≤ the page's entries; an `event_ended` moment names an event that lasts (`durationEpochs` ≥ 1); `event_warned` names an event with `warn: true`. |
| A-04 | An achievement with moment `any` has at least one condition. |
| A-05 | Content order is `first`, then `middle`, then `hard`; 5 or 6 are `first`, and none of those is hidden or has an `era` filter. |
| A-06 | A `notebook` condition stands alone: moment `any`, no `era` filter, no other condition. |
| A-07 | Names ≤ 20 characters and unique per language; descriptions ≤ 90; both languages present. |
| A-08 | An `origin` filter and `include` name what the description names, by the name each language gives it (so renaming a region or origin fails here until these texts change too). |

What validation cannot check and the batch simulator measures instead (phase 2 balance report): no origin stronger (E6), no single winning build (E7), decision rhythm (E3), skill matters (E5).
