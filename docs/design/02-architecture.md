---
type: design
document: D1.2 architecture
status: approved v1.2 (G1, Julia, 2026-12-05; CR-01 and CR-02 applied, 2026-12-05; CR-07 and CR-08 specified and built in the engine, 2026-12-22)
owner: Game Systems Designer
date: 2026-12-05
inputs:
  - docs/GAME_PLAN.md §6 (baseline), §1.4 (platform), §4.3 (E8, E9)
  - docs/design/01-systems-spec.md (rules, pipeline, state machines)
  - wiki/docs/07-development/implementation-plan.md
  - lib/ (Flutter 3.44 + Flame 1.38 hello world), AGENTS.md
---

# Evolution Inc. — Software architecture

How the code is organized around the rules in `01-systems-spec.md`. The goal behind every choice: **when a rule, a number or a screen changes, the least code is touched.** Rules change in one system class; numbers change in JSON; screens change in `lib/ui/` without touching the simulation.

## Contents

1. [Principles](#1-principles)
2. [Layers and module boundaries](#2-layers-and-module-boundaries)
3. [Class diagrams](#3-class-diagrams)
4. [Relation table](#4-relation-table)
5. [Ids, definitions and state](#5-ids-definitions-and-state)
6. [Simulation API and command handling](#6-simulation-api-and-command-handling)
7. [Commands](#7-commands)
8. [SimEvents and cause tags](#8-simevents-and-cause-tags)
9. [Snapshot](#9-snapshot)
10. [Determinism contract](#10-determinism-contract)
11. [Save format](#11-save-format)
12. [Content loading and validation](#12-content-loading-and-validation)
13. [State management and the app layer](#13-state-management-and-the-app-layer)
14. [Persistence: saves, leaderboard, settings](#14-persistence-saves-leaderboard-settings)
15. [Tests that enforce the architecture](#15-tests-that-enforce-the-architecture)
16. [Performance budget](#16-performance-budget)
17. [Dependencies](#17-dependencies)
18. [Batch simulator](#18-batch-simulator)

---

## 1. Principles

| # | Principle | How |
|---|---|---|
| A1 | The simulation is plain Dart | `lib/sim/` imports only `dart:core`, `dart:convert`, `dart:collection`, `dart:typed_data` and `dart:math` with `show sqrt, min, max`. A test fails on any other import. |
| A2 | Commands in, snapshots and events out | `Simulation.submit(Command)`, `step()`, `snapshot`. The UI never reads or writes run state directly. |
| A3 | Definitions are not state | `*Def` classes are immutable, loaded from JSON, shared. Run state is mutable inside the simulation only, and serializable. |
| A4 | No command edits the world | Command handlers receive a `PlayerSide` that has no access to `WorldState` (§6.2). |
| A5 | Deterministic | Seed + content + command log → the same run, bit for bit (§10). |
| A6 | Every visible change has a cause | Population and condition changes carry cause tags (§8). |
| A7 | Data-driven | Every number in `assets/data/*.json`; rules know only names (`balance.kCap`). |
| A8 | Small | 7 regions × ≤ 3 species. No ECS, no isolates, no code generation. |

## 2. Layers and module boundaries

```
lib/
  sim/                         PURE DART. Public surface: sim.dart only.
    sim.dart                   Barrel: Simulation, commands, sim_events, snapshot, ids,
                               content API (ContentCatalog, ContentIssue), GenePreview
    simulation.dart            Simulation: newRun, fromSave, replay, submit, step, snapshot,
                               save, preview
    commands.dart              sealed Command, RejectionReason
    sim_events.dart            sealed SimEvent, Cause, CauseKind
    snapshot.dart              Snapshot and its immutable views
    ids.dart                   extension types: RegionId, RouteId, GeneId, TraitId, ...
    rng.dart                   Xoshiro128ss, RngStreams (serializable)
    content/
      content_catalog.dart     ContentCatalog.fromJson(files) → defs + contentHash
      defs/                    RegionDef, RouteDef, OriginDef, AbilityDef, TraitDef,
                               GeneTreeDef, GeneDef, GeneEffect, EventDef, EventEffect,
                               TargetDef, DialFilter, RegionFilter, RivalDef, Balance, LocalizedText
      content_validator.dart   cross-file rules V-01..V-22 (schemas/README.md)
    state/                     (internal) RunState and parts; state_codec.dart (save JSON)
    rules/                     (internal) pure formulas shared by systems and previews:
                               upkeep, stress, fit, reach, weight, water_fill, regrowth,
                               attractiveness, crowding, equilibrium (x*)
    systems/                   (internal) one class per pipeline step (§6.3)
    pipeline.dart              (internal) the fixed step order
    snapshot_builder.dart      (internal) RunState → Snapshot
  app/                         Flutter, no widgets. Depends on sim.
    game_controller.dart       GameController (ChangeNotifier-free: ValueNotifiers)
    tick_scheduler.dart        TickScheduler over a TickSource (Ticker in prod, fake in tests)
    platform.dart              SeedSource and Clock interfaces + production implementations
    persistence/               SaveRepository, LeaderboardRepository, SettingsRepository
                               (interfaces + file / shared_preferences implementations),
                               SaveMigrator
    content/                   ContentRepository (asset bundle → ContentCatalog)
    localization/              ARB files, LocalizedText resolver for content texts
    app_scope.dart             Composition root: builds and injects everything once
  game/                        Flame. Reads snapshots, renders, forwards taps as UI selection.
  ui/                          Flutter screens, sheets, widgets, theme. Reads snapshots,
                               sends commands through GameController.
assets/data/                   world, origins, traits, genes, events, rivals, balance (.json),
                               and map (display only: read by app, not by the simulation)
tool/
  spike/                       phase 1 throwaway spike (not imported by anything)
  simulate.dart                batch runner (phase 5): imports lib/sim, and the pure gene advice of lib/app
test/
  sim/                         unit, scenario, determinism, conservation, save/resume,
                               purity, content validation, benchmark
  app/                         controller and scheduler with fakes
  ui/                          widget tests
```

**Dependency rule** (arrows point to what a layer may import):

```mermaid
flowchart LR
  UI["lib/ui (Flutter widgets)"] --> APP["lib/app (controller, scheduler, persistence)"]
  GAME["lib/game (Flame)"] --> APP
  UI --> SIM["lib/sim/sim.dart (public API)"]
  GAME --> SIM
  APP --> SIM
  TOOL["tool/simulate.dart"] --> SIM
  TOOL --> APP
  SIM --> NOTHING["dart: core libraries only"]
```

- `ui` and `game` may import `sim/sim.dart` for **types** (Snapshot, Command, SimEvent, ids) and `app` for the controller. They never import `sim/state`, `sim/systems` or `sim/rules`.
- `ui` and `game` never import each other. The map tells the UI what was tapped through the `MapController` in `app`, which also carries what the UI asks of the map (camera, highlight, the area its chrome covers).
- Only `app/persistence` touches files; only `app/content` touches the asset bundle; only `app/tick_scheduler` and `app/platform` touch time and system randomness, each behind an interface.

## 3. Class diagrams

### 3.1 Content definitions (immutable, from JSON)

```mermaid
classDiagram
  direction LR
  class ContentCatalog {
    +String contentVersion
    +String contentHash
    +WorldDef world
    +List~OriginDef~ origins
    +List~TraitDef~ traits
    +List~GeneTreeDef~ trees
    +List~GeneDef~ genes
    +List~EventDef~ events
    +List~RivalDef~ rivals
    +Balance balance
    +gene(GeneId) GeneDef
    +effective(Difficulty) ContentCatalog
  }
  class WorldDef {
    +List~RegionDef~ regions
    +List~RouteDef~ routes
    +List~ScheduleEntry~ climateSchedule
    +List~ScheduleEntry~ routeSchedule
  }
  class RegionDef {
    +RegionId id
    +int temperature
    +int terrain
    +int food
    +MapPoint layout
    +LocalizedText name
  }
  class RouteDef {
    +RouteId id
    +RegionId a
    +RegionId b
    +int cost
    +bool open
  }
  class ScheduleEntry {
    +EventId event
    +RouteId? route
    +int epoch
    +int jitterEpochs
  }
  class OriginDef {
    +OriginId id
    +DialFilter startRule
    +TraitId traitBias
    +AbilityDef ability
    +bool firstEra
  }
  class AbilityDef {
    <<sealed>>
  }
  class SporesAbility {
    +double sporeRate
  }
  class PrivateFoodAbility {
    +Dial dial
    +int min
    +double shareOfNeed
  }
  class DevSpeedAbility {
    +List~TraitId~ traits
    +int percent
  }
  class TraitDef {
    +TraitId id
    +TraitKind kind
    +int maxLevel
    +double upkeepPerLevel
  }
  class GeneTreeDef {
    +TreeId id
  }
  class GeneDef {
    +GeneId id
    +TreeId tree
    +int tier
    +List~GeneId~ requires
    +bool combination
    +StageId stage
    +double costFactor
    +int devTicks
    +double upkeep
    +List~GeneEffect~ effects
    +LocalizedText goodWhen
    +LocalizedText badWhen
  }
  class GeneEffect {
    <<sealed>>
  }
  class TraitLevelEffect {
    +TraitId trait
  }
  class ModifierEffect {
    +ModifierKey key
    +double factor
  }
  class EventDef {
    +EventId id
    +EventSource source
    +bool warn
    +int durationEpochs
    +TargetDef target
    +List~EventEffect~ effects
    +EventWeight? weight
  }
  class EventEffect {
    <<sealed>>
  }
  class RivalDef {
    +RivalId id
    +bool predator
    +Arrival arrival
    +DialFilter entry
    +double startPopulation
    +Map baseLevels
    +RivalAi ai
  }
  class DialFilter {
    +IntRange? temperature
    +IntRange? terrain
    +IntRange? food
    +matchesNormal(RegionDef) bool
  }
  class RegionFilter {
    +DialFilter dials
    +bool? occupiedByPlayer
    +bool? occupied
    +matches(region now) bool
  }
  class Balance {
    +double kCap
    +double gatherShare
    +double etc
    +List~OfferDrawback~ offerDrawbacks
    +Map~Difficulty, DifficultyDef~ difficulty
    +Map~ModifierKey, double~ playerModifiers
  }
  class DifficultyDef {
    +double epIncome
    +double knowledgeNeeded
    +double eventChance
    +int rivalArrivalShift
    +double rivalPopulation
    +int rivalStrength
    +Map~ModifierKey, double~ playerModifiers
  }

  ContentCatalog *-- WorldDef
  ContentCatalog *-- "4" OriginDef
  ContentCatalog *-- "8" TraitDef
  ContentCatalog *-- "3" GeneTreeDef
  ContentCatalog *-- "*" GeneDef
  ContentCatalog *-- "*" EventDef
  ContentCatalog *-- "2" RivalDef
  ContentCatalog *-- Balance
  Balance *-- "3" DifficultyDef
  WorldDef *-- "7" RegionDef
  WorldDef *-- "8..12" RouteDef
  WorldDef *-- "*" ScheduleEntry
  RouteDef --> "2" RegionDef : joins
  ScheduleEntry --> EventDef
  OriginDef *-- AbilityDef
  OriginDef *-- DialFilter : startRule
  OriginDef --> TraitDef : bias
  AbilityDef <|-- SporesAbility
  AbilityDef <|-- PrivateFoodAbility
  AbilityDef <|-- DevSpeedAbility
  GeneDef --> GeneTreeDef
  GeneDef --> "0..2" GeneDef : requires
  GeneDef *-- "1..*" GeneEffect
  GeneEffect <|-- TraitLevelEffect
  GeneEffect <|-- ModifierEffect
  TraitLevelEffect --> TraitDef
  EventDef *-- "1..*" EventEffect
  RivalDef *-- DialFilter : entry
  RegionFilter *-- DialFilter
```

`EventEffect` subclasses: `DialDeltaEffect`, `GlobalClimateEffect`, `StockFractionEffect`, `PopulationLossEffect`, `RouteEffect` (spec EVT-1). `TargetDef`: kind + optional `RegionFilter` or `RouteId`. `DialFilter` (origin start rules, rival entry) is read on a region's normal dials from `RegionDef`, which never change; `RegionFilter` (event targets) adds occupancy and is read on the current effective dials (spec EVT-1, RIV-2, RUN-2; CR-02). Texts (`LocalizedText`) on every def are omitted above. `Balance` has one field per constant of spec §4.2, plus the `difficulty` block; `playerModifiers` is empty in the catalog read from the files and filled only by `effective` (§12). `newRun`, `fromSave` and `replay` are static factories.

### 3.2 Run state (mutable inside the simulation, serializable)

```mermaid
classDiagram
  direction LR
  class RunState {
    +int tick
    +RunStatus status
    +StageId stage
    +Outcome? outcome
    +int seed
    +OriginId origin
    +Difficulty difficulty
    +RngStreams rng
    +List~LoggedCommand~ commandLog
    +List~LogEntry~ log
  }
  class DeckRecord {
    +EventId event
    +int drawn
    +int availableFrom
  }
  class WorldState {
    +List~RegionState~ regions
    +List~RouteState~ routes
  }
  class RegionState {
    +RegionId id
    +int temperature
    +int terrain
    +int food
    +double stock
  }
  class RouteState {
    +RouteId id
    +bool open
  }
  class Species {
    +SpeciesId id
    +int index
    +bool isPlayer
    +Map baseLevels
    +List~GeneId~ owned
    +Map surcharges
  }
  class Population {
    +RegionId region
    +double size
    +bool settled
    +double reportedSize
    +CauseTally pending
  }
  class GeneProgress {
    +GeneTarget target
    +ProgressKind kind
    +int ticksLeft
    +GeneSource source
  }
  class TimedModifier {
    +ModifierKey key
    +double factor
    +int untilEpoch
  }
  class PlayerState {
    +double ep
    +Set~GeneId~ revealed
    +Set~RegionId~ regionsEverSettled
    +int nextPickup
  }
  class Pickup {
    +int id
    +RegionId region
    +PickupKind kind
    +double value
    +int expiresAt
  }
  class Offer {
    +GeneId gene
    +DrawbackId drawback
    +int expiresAt
  }
  class SocietyState {
    +double cohesion
    +double knowledge
    +SocietyStatus status
  }
  class EventInstance {
    +EventId event
    +Target target
    +int startEpoch
    +int endEpoch
    +EventPhase phase
  }
  class RivalSlot {
    +RivalId rival
    +RivalStatus status
    +int? arrivesAt
    +int nextThinkEpoch
  }
  class ScoreCard {
    +double peakPopulation
    +int epochsSurvived
    +StageId maxStage
    +bool civilizationReached
  }
  class RngStreams {
    +Xoshiro128ss climate
    +Xoshiro128ss events
    +Xoshiro128ss offers
    +Xoshiro128ss pickups
    +Map rivals
  }

  RunState *-- WorldState
  RunState *-- "1..3" Species
  RunState *-- PlayerState
  RunState *-- "0..1" SocietyState
  RunState *-- "*" EventInstance
  RunState *-- "2" RivalSlot
  RunState *-- ScoreCard
  RunState *-- RngStreams
  RunState *-- "*" DeckRecord
  WorldState *-- "7" RegionState
  WorldState *-- "8..12" RouteState
  Species *-- "0..7" Population
  Species *-- "*" GeneProgress
  Species *-- "*" TimedModifier
  PlayerState *-- "0..1" Offer
  PlayerState *-- "0..7" Pickup
  Population ..> RegionState : region (by id)
  Pickup ..> RegionState : region (by id)
  EventInstance ..> RegionState : target (by id)
  EventInstance ..> RouteState : target (by id)
```

Populations belong to their **species**, not to the region (a change from plan §6.2): world state then holds only what the player can never change (dials, stocks, routes), which makes "no command edits the world" a type-level fact (§6.2) and a one-line test.

### 3.3 Runtime

```mermaid
classDiagram
  direction LR
  class Simulation {
    +newRun(ContentCatalog, NewRunParams) Simulation
    +fromSave(ContentCatalog, Map json) Simulation
    +replay(ContentCatalog, NewRunParams, List~LoggedCommand~) Simulation
    +submit(Command) StepResult
    +step() StepResult
    +Snapshot snapshot
    +preview(GeneId) GenePreview
    +toSave() Map
  }
  class Pipeline {
    +run(TickContext)
  }
  class SimSystem {
    <<interface>>
    +run(TickContext)
  }
  class TickContext {
    +RunState state
    +ContentCatalog content
    +DerivedTable derived
    +Allocation allocation
    +EventSink events
  }
  class CommandSystem {
    +apply(Command, PlayerSide) Rejection?
  }
  class PlayerSide {
    +placeLife(RegionId)
    +startDevelopment(GeneId, GeneSource)
    +startDrop(TraitId)
    +spendEp(double)
    +answerOffer(bool)
    +collectPickup(int)
    +endRun()
  }
  class StepResult {
    +Snapshot snapshot
    +List~SimEvent~ events
  }
  class SeedSource {
    <<interface>>
    +nextSeed() int
  }
  class Clock {
    <<interface>>
    +now() DateTime
  }
  class GameController {
    +ValueListenable~Snapshot~ snapshot
    +Stream~SimEvent~ events
    +ValueListenable~ClockState~ clock
    +newRun(OriginId, Difficulty, int? seed)
    +resumeSaved() bool
    +submit(Command)
    +play()
    +pause()
    +setSpeed(Speed)
  }
  class TickScheduler {
    +onTicks(int count)
  }
  class TickSource {
    <<interface>>
  }
  class SaveRepository {
    <<interface>>
    +load() Map?
    +save(Map)
    +clear()
  }
  class LeaderboardRepository {
    <<interface>>
  }
  class ContentRepository {
    <<interface>>
    +load() ContentCatalog
  }

  Simulation *-- RunState
  Simulation --> ContentCatalog
  Simulation *-- Pipeline
  Simulation *-- CommandSystem
  Pipeline o-- "17" SimSystem
  CommandSystem ..> PlayerSide : only access
  SimSystem ..> TickContext
  Simulation ..> StepResult
  GameController *-- Simulation
  GameController *-- TickScheduler
  TickScheduler --> TickSource
  GameController --> SaveRepository
  GameController --> LeaderboardRepository
  GameController --> ContentRepository
  GameController --> SeedSource
  GameController --> Clock
```

## 4. Relation table

| Relation | Kind | Multiplicity | Rule |
|---|---|---|---|
| ContentCatalog → defs | Composition | 1 world, 4 origins, 8 traits, 3 trees, ~25 genes, ~10 events, 2 rivals, 1 balance | Built once at startup; never changes during a run. |
| RouteDef → RegionDef | Reference by id | 2 | Two distinct regions; validated (V-02). |
| GeneDef → GeneDef | `requires`, by id | 0..2 | DAG; combination genes have exactly 2 (V-07). |
| GeneDef → GeneEffect | Composition | 1..3 | Closed kinds (spec GENE-9). |
| OriginDef → AbilityDef | Composition | 1 | Exactly one ability per origin (V-05). |
| RunState → WorldState, Species, PlayerState, SocietyState, EventInstance, RivalSlot, ScoreCard, RngStreams | Composition | as in §3.2 | RunState is the single save root. |
| WorldState → RegionState, RouteState | Composition | 7; 8..12 | Same order as content. Holds dials, stocks, route state only. |
| Species → Population | Composition | 0..7 (one per region) | At most one population per species per region. |
| Population → RegionState | Reference by id | 1 | Never holds genes (D-01: genes belong to the species). |
| Species → GeneDef | `owned`, by id, in ownership order | * | Player only; order decides GENE-7's drop target. |
| Species → TraitDef | `baseLevels`, by id | 8 | Origin bias (player) or rival levels. |
| Species → OriginDef / RivalDef | Reference by id | 1 | Player → origin; rival → rival def. |
| GeneProgress → GeneDef or TraitDef | Reference by id (`GeneTarget` sealed) | 1 | Player develops genes; rivals develop traits. |
| PlayerState → Offer | Composition | 0..1 | One pending offer at most. |
| PlayerState → Pickup | Composition | 0..7 | At most one per region (spec PICK). Owned by the player, not by the world: a command changes it. |
| Pickup → RegionState | Reference by id | 1 | Where it is drawn; nothing in the region changes. |
| Balance → DifficultyDef | Composition | 3 | One per level; `gentle` is neutral (V-21). |
| Simulation → ContentCatalog | Reference | 1 effective catalog | `content.effective(difficulty)`, built once at run start or load (spec DIFF-1). |
| RunState → DeckRecord | Composition | one per deck event | Draw count and cooldown end (spec EVT-2); saved. |
| SocietyState | Composition | 0..1 | Player only; exists from stage `society`. |
| EventInstance → EventDef, target | Reference by id | 1; 0..1 region or route | Phase per spec §8.4. |
| Snapshot → everything | Copy | — | Immutable; built from RunState after every `step()` and every `submit()`; shares nothing mutable. |
| **Definitions vs. state** | Rule | — | `*Def` = content (JSON, versioned, immutable). Everything in §3.2 = run state (serializable, owned by `Simulation`). |

## 5. Ids, definitions and state

- **Ids** are Dart extension types over `String` (`extension type const RegionId(String value) {}`): zero cost, type-safe (a `GeneId` cannot be passed where a `RegionId` is expected), serialized as the plain string. `SpeciesId` is `player` or a rival id. Ids are content ids, stable forever (spec §1).
- **Definitions** are built by `ContentCatalog.fromJson` from the seven files and never mutated. Lookups by id use maps built once, iterated only through ordered lists.
- **State** classes are mutable but private to `lib/sim` (not exported by `sim.dart`). Only systems mutate them: the tick systems during `step()`, `CommandSystem` during `submit()`. `toSave()` / `fromSave()` go through `state_codec.dart`.
- **Derived values** (fit, reach, need, σ, crowding, eligibility, trait levels, `G`, effective dials) are never stored. They are computed by `rules/` functions in the tick and by the snapshot builder.

## 6. Simulation API and command handling

### 6.1 API

```dart
final class Simulation {
  static Simulation newRun(ContentCatalog content, NewRunParams params); // origin, seed, difficulty
  /// The app's entry for a save (after its migrator): Resumed(simulation,
  /// exact) or Incompatible(reason, detail, score) per §11.3. Throws
  /// FormatException for a file that is not a save of this schema.
  static LoadResult load(ContentCatalog content, Map<String, Object?> json);
  /// load() for a save known to fit (tests, tools); throws SaveIncompatible.
  static Simulation fromSave(ContentCatalog content, Map<String, Object?> json);
  /// Rebuilds the run as it stood between tick untilTick − 1 and tick
  /// untilTick: runs every tick before untilTick and applies every logged
  /// command with tick ≤ untilTick, each just before the tick it is logged
  /// with (so commands logged at untilTick itself, e.g. bought while paused,
  /// are included). A save made at that moment equals replay(untilTick).
  static Simulation replay(ContentCatalog content, NewRunParams params,
      List<LoggedCommand> log, {required int untilTick});

  /// Applies a command at once, between ticks, in any run status (spec CMD),
  /// logs it with the tick about to run, and returns the new snapshot and
  /// the events it caused. Never throws for invalid commands: rejections
  /// come back as CommandRejected events.
  StepResult submit(Command command);

  /// Advances one tick while running; changes nothing before placement or
  /// after the end.
  StepResult step();

  Snapshot get snapshot;                 // latest, immutable
  Map<String, Object?> toSave();
}
```

- There is no command queue: every moment between two `step()` calls is a tick boundary, so `submit` applies the command right there (spec CMD; team-lead decision OI-26). A gene bought while paused is developing at once; `PlaceLife` sets the run running and the next `step()` runs tick 0; `EndRun` ends the run immediately. `replay` applies each logged command just before the tick it was logged with. Because nothing ever waits, a save never holds pending commands.
- The fit preview (CR-04, PREVIEW-1) is in the snapshot: every buyable gene's `GeneView.preview` and the offer's `OfferView.preview` count the player populations it would help, leave unchanged or hurt, and list the lands it would open (CR-30), computed by `rules/` (no state change, no RNG). The gene detail's "helps in 3 regions, hurts in 1" comes from there, so widgets never compute rules.

### 6.2 No command can edit the world

`CommandSystem` is the only code that applies commands. Each command handler has the signature

```dart
Rejection? apply(Command command, PlayerSide side, ContentCatalog content);
```

`PlayerSide` exposes only: read access to the player species, player state and run status; `placeLife`, `startDevelopment`, `startDrop`, `spendEp`, `answerOffer`, `collectPickup`, `endRun`. It holds no reference to `WorldState`, `EventInstance` or rivals. A command therefore **cannot** change a dial, stock, route or event; the test in §15 checks it anyway by submitting every command kind and comparing `WorldState` right before and right after the `submit` (no tick in between).

### 6.3 Pipeline

`Pipeline` holds the 17 systems of `step()` in the fixed order of spec §7.1 (`CommandSystem` is not among them: `submit` calls it between ticks): `EpochBoundarySystem` (B1–B9; delegates to `EventSystem`, `ClimateSystem`, `RivalSystem`, `OfferSystem`), `GeneSystem` (T1), `EnvironmentSystem` (T2), `FoodSystem` (T3), `DeriveSystem` (T4), `PredationSystem` (T5), `CompetitionSystem` (T6), `GrowthSystem` (T7), `MigrationSystem` (T8), `EpSystem` (T9), `SocietySystem` (T10), `StageSystem` (T11), `OfferExpirySystem` and `PickupExpirySystem` (T12), `PickupSystem` (T12b), `EndSystem` (T13), `ReportSystem` (T14). Each system:

- reads `TickContext` (state, content, this tick's `DerivedTable` and `Allocation`),
- writes only the state it owns (table below) and pushes `SimEvent`s to the context's sink,
- is unit-tested alone with a hand-built context.

| System | Owns (writes) |
|---|---|
| CommandSystem (called by `submit`) | via `PlayerSide` only |
| EventSystem, ClimateSystem | `RunState.events`, `RunState.deck`, base dials and route state, stocks (one-shot effects), populations (one-shot losses) |
| RivalSystem | rival species, `RivalSlot`s |
| OfferSystem | `PlayerState.offer`, rival progress |
| GeneSystem | `GeneProgress`, `owned`, `baseLevels` (rivals), `revealed` |
| FoodSystem | `RegionState.stock` (regrowth, spoilage) |
| DeriveSystem, PredationSystem | `DerivedTable` (tick-local) |
| CompetitionSystem | `Allocation` (tick-local), `RegionState.stock` (consumption) |
| GrowthSystem | `Population.size` (births, deaths) |
| MigrationSystem | populations (flows, founding, removal, `settled`), the new-region pickup (PICK-1); reads each region's water level and each population's `rate` |
| EpSystem | `PlayerState.ep` |
| PickupExpirySystem, PickupSystem | `PlayerState.pickups`, `nextPickup`; `ep` (a new-region pickup that collects itself) |
| SocietySystem | `SocietyState` |
| StageSystem | `RunState.stage`, EP bonus, `ScoreCard.civilizationReached`, `SocietyState.status = civilized` (STAGE-3) |
| EndSystem | `ScoreCard`, `status`, `outcome` |
| ReportSystem | `Population.reportedSize/pending`, `RunState.log` |

## 7. Commands

```dart
sealed class Command {}
final class PlaceLife extends Command { final RegionId region; }
final class BuyGene extends Command { final GeneId gene; }
final class DropGene extends Command { final TraitId trait; }
final class AnswerOffer extends Command { final bool accept; }
final class CollectPickup extends Command { final int id; }   // CR-07
final class EndRun extends Command {}

enum RejectionReason {
  notRunning, notAwaitingPlacement, invalidStartRegion, alreadyEnded,
  notRevealed, alreadyHas, needsParent, stageLocked, traitMaxed, noFreeSlot,
  notEnoughEp, nothingToDrop, requiredBy, alreadyDropping, noOffer, noPickup,
}
```

- Serialized as `{"type": "buy_gene", "gene": "thick_hide"}`; logged as `{"tick": 412, "command": {...}}`, where `tick` is the tick about to run when it was submitted.
- `AnswerOffer(accept: true)` re-checks GENE-4 conditions 2–5 and can be rejected with `needsParent`, `stageLocked` or `traitMaxed`; the offer is then withdrawn (spec OFFER-2). `BuyGene` of the offered gene ends the offer.
- `CollectPickup` is `{"type": "collect_pickup", "pickup": 12}`. The app also submits it for the player when the setting «collect pickups automatically» is on (§13.2).
- **Not commands:** starting a run (`Simulation.newRun`: its parameters, origin, seed and difficulty, are the log header), pause, resume and speed (app scheduler, §13). Plan §6.3 listed them; spec §5.17 and OI-07 give the reason.

## 8. SimEvents and cause tags

```dart
enum CauseKind {
  births, natural, heat, cold, hunger, predation, event, migrationIn, migrationOut,
  transit, dwindled, mutation, placement,             // population changes
  climateShift, globalClimate,                         // condition changes (plus event)
  bought, offer, adaptation, freeMutation,             // gene changes
}
final class Cause { final CauseKind kind; final double amount; final String? ref; }
```

`ref` names the region, species or event the cause refers to. A list of causes always adds up to the change it explains (spec CAUSE-1).

| SimEvent | Fields | Emitted by |
|---|---|---|
| `LifePlaced` | region, size | RUN-2 |
| `EpochStarted` | epoch | B9 (autosave hook) |
| `PopulationChanged` | region, species, from, to, causes | CAUSE-2 |
| `RegionSettled` | region, species, firstTimeForPlayer | MIG-7 |
| `RegionLost` | region, species, causes | MIG-7 |
| `GeneRevealed` | gene | GENE-3, OFFER-1 |
| `GeneDevelopmentStarted` | gene, cost, ticks, cause (`bought`, `offer`) | GENE-5, OFFER-2 |
| `GeneDeveloped` | species, target, cause | GENE-5 |
| `GeneDropStarted` | gene, ticks | GENE-7 |
| `GeneDropped` | gene | GENE-7 |
| `OfferMade` | gene, drawback, expiresAt | OFFER-1 |
| `OfferResolved` | gene, result (`accepted`, `rejected`, `expired`, `withdrawn`, `bought`) | OFFER-2 |
| `EpBonus` | amount, reason (`stage`; `colony` only in logs of schema 1 saves), ref | EP-2 |
| `PickupAppeared` | pickup, region, kind, value, expiresAt | PICK-1, PICK-2 |
| `PickupCollected` | pickup, region, kind, value, auto (it collected itself) | PICK-3, PICK-4 |
| `PickupExpired` | pickup, region, kind, value | PICK-4 |
| `EventWarned` | instance, event, target, startsAtEpoch | EVT-3 |
| `EventStarted` | instance, event, target | EVT-4 |
| `EventEnded` | instance, event, target | EVT-5 |
| `ConditionsChanged` | region (or world for `G`), dial, from, to, cause | ENV-2, EVT-4/5 |
| `RouteChanged` | route, open, cause | EVT-4/5 |
| `RivalWarned` | rival, arrivesAtEpoch | RIV-1 |
| `RivalArrived` | rival, region | RIV-2 |
| `RivalEvolved` | rival, trait, level, cause (`adaptation`, `freeMutation`) | RIV-3, OFFER-4 |
| `StageReached` | stage | STAGE |
| `SocietyStateChanged` | from, to | SOC-5 |
| `CivilizationReached` | tick | SOC-4 |
| `SpeciesExtinct` | species | RIV-5, END-3 |
| `CommandRejected` | command, reason, ref | CMD |
| `RunEnded` | outcome, tier, score | END-3 |

Every SimEvent is a plain immutable value with `toJson()`. The run keeps a bounded log of the significant ones (`RunState.log`, last `LOG_SIZE` entries, part of the save) so the event-log screen survives a resume. The pickup events are not significant (up to 40 per era, and the map shows them). Only the player's `PopulationChanged` are significant, and a region's reports within one epoch fold into one log line (first `from`, latest `to`, causes summed by kind and ref, so CAUSE-1 still holds); the event stream still carries every report. `LOG_SIZE` is 300: a whole era of a typical run. `LOG_SIZE`, `MAX_STEPS_PER_FRAME` and `LEADERBOARD_SIZE` are engineering limits, defined once in code (`sim/limits.dart`, `app/app_limits.dart`), not balance.

## 9. Snapshot

Built by `SnapshotBuilder` after every `step()` and every `submit()`; immutable (`final` fields, `List.unmodifiable`); the UI and Flame read only this. It already contains every derived value and every breakdown a screen shows, **so widgets never compute game rules.**

```dart
final class Snapshot {
  final int tick, epoch, ticksPerEpoch, epochsPerEra;
  final RunStatus status;           // awaitingPlacement, running, ended
  final StageId stage;
  final Difficulty difficulty;      // CR-08: for labels only
  final OutcomeView? outcome;       // tier, score, epochs, peak, seed, origin, difficulty
  final double ep;
  final EpIncomeView epIncome;      // fromPopulation, fromHarsh, perTick
  final int globalClimate;          // G
  final List<RegionView> regions;   // 7, content order
  final List<RouteView> routes;
  final List<SpeciesView> species;  // player first
  final List<GeneView> genes;       // every tree node with display status
  final OfferView? offer;          // gene, drawback, expiresAt, ticksLeft, acceptable + blockedBy (OFFER-2 re-check), preview (CR-04)
  final List<PickupView> pickups;   // CR-07: on the map now, in order of appearance; empty once ended
  final SocietyView? society;
  final StageProgressView stageProgress; // checklist toward the next stage
  final List<EventView> events;     // warned and active, with targets and ends
  final List<StartRegionView> startRegions; // while awaiting placement
  final List<LogEntry> log;
  final String contentVersion;
  final int seed;
}

/// CR-07. `ticksLeft` goes from `ttlTicks` down to 1 (the last chance), so a
/// ring is `ticksLeft / ttlTicks`.
final class PickupView {
  final int id;                     // what CollectPickup takes
  final RegionId region;
  final PickupKind kind;            // newRegion, naturalSelection
  final double value;               // EP, a whole number
  final int ticksLeft, ttlTicks;
}

final class RegionView {
  final RegionId id;
  final DialsView dials;            // base and effective T, H, F with causes of offsets
  final double stock, capacity, regrowthLastTick;
  final List<PopulationView> populations;   // species order
  final List<EventId> activeEvents;
}

final class PopulationView {
  final SpeciesId species;
  final double size, sizeLastTick;
  final bool settled;
  final double fed, fit, reach;     // σ, φ, α
  final double rate;                // net growth per unit last tick (GROW-3)
  final FedBand fedBand;            // thriving, atCapacity, starving: relative to σref (GROW-4, OI-11)
  final int stressHeat, stressCold;
  final double upkeepPerCapita, need, needFromGenes;
  final double gathered, foragingLoss, privateFood, preyFood, takenByOthers;
  final List<Cause> lastTick;       // tagged births and deaths, migration (sums to the change)
}

final class GeneView {
  final GeneId id;
  final GeneDisplay display;        // hidden, unknown, revealed, developing, owned, dropping
  final bool eligible, affordable;
  final RejectionReason? blockedBy; // first failing GENE-4 condition
  final double? cost;
  final double progress;            // 0..1 while developing or dropping
  final int? ticksLeft;             // while developing or dropping (CR-04)
  final int? devTicks;              // if bought now, with origin speed-ups (CR-04)
  final GenePreview? preview;       // revealed genes not yet owned (CR-04)
  final SocietyEffect society;      // CR-09: developed, or dropped if it can be
}

/// CR-09: PREVIEW-1's facts for the society (`run_types.dart`). `none` before
/// Complex life and after Civilization. `OfferView.society` too.
final class SocietyEffect {
  final StageCheckKind? requirement; // trait, knowledge or cohesion the next stage needs
  final TraitId? trait;             // for a trait
  final double knowledge;           // change of its rate, share of today's (−1 stops it)
  final bool startsKnowledge;
  final bool lacksCohesion;
  final int cohesion;               // where C* goes: 1, −1 or 0
}

/// CR-04 (phase 3): what a gene would do to the player's populations if it were
/// expressed now. Computed by the simulation (PREVIEW-1), never by widgets.
final class GenePreview {
  final int helped, unchanged, hurt; // player populations whose growth rate rises, stays, falls
  final List<RegionId> helpedRegions, hurtRegions;
  final List<RegionId> opens;       // empty lands within reach it couldn't live in without the gene (CR-30)
  final ({EventId event, GenePreview preview})? during; // on the climate of a warned event, if it differs (CR-13)
}

/// CR-04: one per start region while awaiting placement.
final class StartRegionView {
  final RegionId region;
  final double fit, reach;          // for the chosen origin, at its starting levels
  final int stressHeat, stressCold;
}

final class SocietyView {
  final SocietyStatus status;
  final double cohesion, cohesionTarget, knowledge, knowledgeMax, knowledgePerTick;
  final int? knowledgeTicksLeft;    // at this pace; null while it doesn't grow (CR-09)
  final bool knowledgeInTime;       // before the era ends
  final List<Cause> cohesionTerms;  // base, cooperation, communication, hunger below normal (SOC-2), spread
}
```

**PREVIEW-1 (CR-04, CR-09, CR-13, CR-30, CR-33; the rule is in 01 §5.8).** For a revealed gene the player doesn't own (and the offered gene), the simulation applies the gene's level and modifiers to a copy of each player population's derived values (fit, reach, need, modifiers) and recomputes the growth rate GROW-3 would give with last tick's food share scaled by the change in need; before its first tick, with the food and the size that one will leave it (CR-33). A population is *helped* if the rate rises by more than `PREVIEW_EPS` (engineering limit, `sim/limits.dart`), *hurt* if it falls by more, *unchanged* otherwise. Deterministic, read-only, never stored in the save; computed when the snapshot is built, so its cost is bounded by 26 genes × 7 regions, and once more for each warned event that moves dials. `rules/new_lands.dart` (`NewLands`) works out the lands, and `rules/next_meal.dart` the food split of the next tick, with the functions T3 to T8 use (`destinations`, `regrow`, `gatherClaim`, `waterFill`, `newcomerRate`): a rule changed in a system must be changed in the shared function, never beside it (`test/sim/new_lands_test.dart` holds the lands against the engine's next tick). `rules/society.dart` works out the society's part (`societyEffect`) with the functions T10 uses.

Interpolation: the snapshot carries `sizeLastTick` and the previous stock, so Flame can animate between ticks without keeping history.

- **A snapshot built by `submit()` (between ticks)** shows the last tick's results (`fed`, `gathered`, `foragingLoss`, `privateFood`, `preyFood`, `takenByOthers`, `rate`, `lastTick` causes) and recomputes from the current state everything a command can change (`size`, `fit`, `reach`, `upkeepPerCapita`, `need`, `needFromGenes`, gene views, EP, offer).
- **A population placed by `PlaceLife`, before its first tick** shows `sizeLastTick = 0`, `fed = 1`, `rate = 0`, `fedBand = thriving`, zero for `gathered`, `foragingLoss`, `privateFood`, `preyFood` and `takenByOthers`, `lastTick = [placement +P_START]`, and `fit`, `reach`, `need` computed for its region: every `PopulationView` field has a value.

## 10. Determinism contract

**Same engine version + same content (hash) + same seed + same origin + same difficulty + same command log (with ticks) ⇒ the same run, bit for bit: identical states, snapshots and SimEvents.**

| # | Rule | Enforced by |
|---|---|---|
| D1 | One seed per run (32-bit unsigned). Named streams, each a `Xoshiro128ss` (32-bit, serializable state of 4 words): `climate`, `events`, `offers`, `pickups`, and **one per rival**. Each is seeded by SplitMix32 from `(seed, FNV-1a 32 of its name)`; a rival's stream is named `rival:<id>` (the prefix keeps a rival id such as `events` from colliding with a system stream), so its randomness never depends on its index or on the other rival. A system draws only from its own stream, so adding a draw in one system never shifts another's sequence. | Code review; determinism test; relabel test |
| D2 | Random draws only at run start and at epoch boundaries, plus the `pickups` stream at its own beat (spec §7.2, PICK-2). The ecology draws none. | Spec; test that counts draws per tick |
| D3 | `nextDouble()` = top 24 bits / 2²⁴; `uniformInt(n)` by rejection sampling (unbiased); `weightedPick` walks weights in content order. | Unit tests with known vectors |
| D4 | Fixed pipeline order; canonical iteration (region order, species index, content order). Every sort has a **total** comparator (Dart's `List.sort` is not stable) whose last key is the index, reached only between otherwise identical entries; sums of more than two per-population terms are added in ascending order of value; shared totals are applied once (spec §7.2). No iteration over hash-ordered collections; no ordering by `hashCode`. | Relabel test (§15) |
| D5 | Arithmetic: `+ − × ÷`, `sqrt`, `min`, `max`, `clamp`, `floor`, `ceil`, comparisons. **No `pow`, `exp`, `log`, trigonometry** (they come from the platform math library and may differ between iOS, Android, macOS and CI). | Purity test (`dart:math` only with `show sqrt, min, max`) |
| D6 | No wall clock (`DateTime.now`), no unseeded `Random`, no `async`, no isolates, no I/O inside `lib/sim`. | Purity test |
| D7 | Commands are applied between ticks by `submit`, never inside `step()`; the log records `(tick about to run, command)`; rejected commands are logged too (they are inputs). | Replay test |
| D8 | Doubles serialize with Dart's shortest round-trip representation, so save → load is exact. NaN and infinity are never stored (asserted at save): every division by a total is guarded (spec EP-1, SOC-2: a zero total means "no change"). The water level `λ` may be infinite inside a tick but is never stored. | Save/resume test; extinction-tick test |
| D9 | Content is identified by `contentVersion` (semver, in `balance.json`) and `contentHash` (FNV-1a 64 of the seven files' bytes in fixed order). | Snapshot and save carry both |
| D10 | Durations are integers computed with integer arithmetic (`ceilDiv`, spec GENE-5), never `ceil` of a float product. | Unit test |

What determinism does **not** promise: identical runs across engine versions or content versions (a balance patch changes runs; saves still resume, §11.3).

## 11. Save format

### 11.1 File

One slot: `<app documents>/saves/current_run.json`, written atomically (write `current_run.json.tmp`, then rename) when the app goes to background and at every `EpochStarted`. Deleted when the run ends (after the leaderboard entry is written).

```json
{
  "format": "evolution-inc-run",
  "schemaVersion": 4,
  "engineVersion": "1.5.1",
  "contentVersion": "0.3.0",
  "contentHash": "c3f1e0a29b7d4410",
  "seed": 3141592653,
  "origin": "fire",
  "difficulty": "normal",
  "tick": 734,
  "ticksPerEpoch": 60,
  "rng": { "climate": [1, 2, 3, 4], "events": [5, 6, 7, 8], "offers": [9, 10, 11, 12], "pickups": [21, 22, 23, 24], "rivals": { "glass_grazers": [13, 14, 15, 16], "ember_stalkers": [17, 18, 19, 20] } },
  "run": { "status": "running", "stage": "complex_life", "outcome": null },
  "world": {
    "regions": [ { "id": "ember_flats", "temperature": 1, "terrain": 0, "food": 4, "stock": 211.31 } ],
    "routes": [ { "id": "ember_ash", "open": true } ]
  },
  "species": [
    {
      "id": "player", "baseLevels": { "heat_resistance": 1 },
      "owned": ["thick_hide"], "surcharges": {},
      "progress": [ { "gene": "long_stride", "kind": "develop", "ticksLeft": 12, "source": "bought" } ],
      "modifiers": [ { "key": "births", "factor": 0.8, "untilEpoch": 14 } ],
      "populations": [ { "region": "ember_flats", "size": 120.5, "settled": true, "reportedSize": 118.0, "pending": { "births": 4.1, "hunger": -1.6 } } ]
    }
  ],
  "player": { "ep": 41.5, "revealed": ["thick_hide", "long_stride"], "regionsEverSettled": ["ember_flats"], "offer": null, "declined": { "slow_burn": 9 }, "nextPickup": 14, "pickups": [ { "id": 13, "region": "ember_flats", "kind": "natural_selection", "value": 6, "expiresAt": 761 } ] },
  "society": null,
  "events": [ { "event": "ice_age", "target": { "kind": "world" }, "startEpoch": 13, "endEpoch": 16, "phase": "warned" } ],
  "deck": [ { "event": "drought", "drawn": 2, "availableFrom": 14 }, { "event": "bloom", "drawn": 0, "availableFrom": 0 } ],
  "rivals": [ { "rival": "glass_grazers", "status": "present", "arrivesAt": 6, "nextThinkEpoch": 9 } ],
  "score": { "peakPopulation": 140.2, "epochsSurvived": 12, "maxStage": "complex_life", "civilizationReached": false },
  "log": [ { "tick": 720, "event": { "type": "event_warned", "event": "ice_age", "startsAtEpoch": 13 } } ],
  "commandLog": [ { "tick": 0, "command": { "type": "place_life", "region": "ember_flats" } } ]
}
```

Example values are illustrative, not content: tick 734 with 60 ticks per epoch is epoch 12, so the ice age warned at the boundary of epoch 12 starts at 13. `ticksPerEpoch` is stored only to detect a time-constant change on load (§11.3). `deck` holds every deck event's draw count and the epoch its cooldown ends (spec EVT-2). Each population also keeps its last tick's results (`last`: fed ratio, food by source, causes) and `player.epIncome` the last tick's EP by source: no rule reads them, but a resumed run then shows the same sheets before its first tick. There is no pending-command field: commands are applied when submitted (§6.1). The state is small (well under 50 KB).

The app adds two more keys when it writes the file (`RunStore`): `eraTally` (10-achievements.md §6), what the achievements remember of the era, and `genesSeen`, the genes within reach the player has already seen in Genes (its badge counts the others). The engine ignores them, they aren't part of this schema, and a save without them still loads.

### 11.2 Schema versions

`schemaVersion` changes only when the save shape changes. `app/persistence/save_migrator.dart` holds one pure function per step (`v1 → v2`, `v2 → v3`, …), applied in order on load; old steps are never edited. New fields are added with defaults; nothing a released version wrote is renamed or removed (compatibility rule).

| Schema | Adds | Migration from the one before |
|---|---|---|
| 1 | First released shape | — |
| 2 (CR-07) | `player.pickups`, `player.nextPickup`, `rng.pickups` | `pickups: []`, `nextPickup: 1`. `rng.pickups` is left out and `RngStreams.fromJson` seeds it from `(seed, "pickups")`, as it already does for a new rival (the migrator, in `app`, can't reach the engine's streams). Regions already settled were already paid, so they give no pickup. The run continues with the new, slightly lower passive income and pickups from the next beat. |
| 3 (CR-08) | `difficulty` | `"gentle"`: the run was played at the neutral values (spec DIFF-5). |
| 4 (CR-10) | `player.declined` | `{}`: earlier answers weren't kept by gene, so any gene may be offered |

Two steps for CR-07 and CR-08, because the two changes ship in different phases; if they ship together, both steps still run. An unknown `difficulty` id is `Incompatible(missingContent)`. A logged `EpBonus` with reason `colony` must keep decoding.

### 11.3 Content versions

| Saved vs. installed content | On load |
|---|---|
| Same `contentHash` | Resume exactly. |
| Any content version: a deck event, or a rival, without a saved record | A missing deck record loads as `{drawn: 0, availableFrom: 0}`; a missing rival stream is seeded from `(seed, "rival:<id>")` as at run start. Records for ids that no longer exist only occur across a major version (next rows). |
| Same major `contentVersion`, different hash (balance patch) | Resume with the new numbers. Ids are stable, so every reference resolves. The run is no longer replayable from its log; it still continues correctly from its state. Changing `TICKS_PER_EPOCH` or `EPOCHS_PER_ERA` is a **major** change (V-17), because epoch indices in the save would change meaning; if a save's `ticksPerEpoch` differs anyway, it is treated as the next row. |
| Different major, or an id no longer exists | Cannot resume: the app tells the player the run was made by an older version, records a leaderboard entry from the saved `score` (tier from END-4 with the species alive), and clears the slot. |

## 12. Content loading and validation

- `app/content/ContentRepository` reads the seven files from the asset bundle and calls `ContentCatalog.fromJson(Map<String, String> files)` (pure Dart). `tool/` and tests read the same files from disk.
- `ContentCatalog.fromJson` parses into defs and fails fast with a `ContentException` listing every problem; `ContentValidator.validate(catalog)` applies the cross-file rules **V-01..V-22** in `schemas/README.md` and returns `List<ContentIssue>` (`error` or `warning`).
- The **content test** (`test/sim/content_test.dart`) loads `assets/data/` and expects no errors; one negative fixture per rule proves each check fires.
- **Difficulty (CR-08, spec DIFF-1).** `ContentCatalog.effective(Difficulty)` is a pure function: same defs, with the levers applied to `Balance` and to the rivals' arrival, start population and base Strength. When every lever is neutral it returns `this`. `Simulation` calls it once and hands only the effective catalog to systems, rules, snapshot builder and codec, so nothing else knows levels exist. `contentVersion` and `contentHash` are those of the files at every level. The app keeps the neutral catalog for names, texts and definitions; a levered number on screen (knowledge needed, EP per second) comes from the snapshot.
- The JSON Schemas in `docs/design/schemas/` are the contract for the content designer and for editors (each data file names its schema in `"$schema"`); the Dart validator implements the same rules, so the app needs no JSON-Schema library.
- **Localized content texts** (names, flavor, good when / bad when, warnings) live inside the content JSON as `{ "en": "...", "es": "..." }`. UI chrome text lives in ARB files. Reason: a gene's data and its words stay in one place for the content designer and the writer (OI-12).
- In release builds the app loads content once at startup; a content error is a crash in tests, never in players' hands (the content test gates every merge).

## 13. State management and the app layer

### 13.1 Choice: plain `ValueNotifier` / `ValueListenable` and a `Stream`, no package

| Need | Answer |
|---|---|
| One source of game state | The `Simulation`. The UI holds no copy; it reads the latest immutable `Snapshot`. |
| Notify the UI each tick | `ValueNotifier<Snapshot?>`: one notification per tick, after the whole step. |
| One-off reactions (toasts, cards, haptics, autosave) | `Stream<SimEvent>` (broadcast). |
| Clock (paused, speed) | `ValueNotifier<ClockState>`. |
| UI-only state (selected region, open sheet, tree tab) | Small `ValueNotifier`s in `app` (`MapController`) or `State` of the screen. |
| Avoid rebuilding everything 4× per second | `SnapshotSelector<T>` widget: listens to the snapshot, rebuilds only when `select(snapshot)` changes by `==` (selected values are primitives, records or view objects with value equality). |
| Dependency injection | Constructor injection, composed once in `AppScope` (an `InheritedWidget` at the root). |

**Reason.** The simulation already is the state container: it owns every rule, produces immutable snapshots and emits events. What the UI needs is "latest snapshot + events + clock", which Flutter's own `ValueListenable` and `Stream` express directly and Flame can read from its game loop without adapters. Riverpod or Bloc would add a dependency and a second state model without solving a problem this app has. This keeps the plan's baseline (§6.3) and the current code's pattern (`ValueNotifier` read by `ValueListenableBuilder`).

### 13.2 GameController

- Owns the `Simulation`, the `TickScheduler`, the repositories (injected interfaces).
- `newRun(origin, difficulty, seed?)`: picks a seed if none from the injected `SeedSource` (production: `Random.secure()`; tests: a fixed sequence), creates the simulation, publishes its first snapshot (`awaiting_placement`).
- `submit(command)`: forwards to `Simulation.submit`, which applies it at once whether the clock runs or is paused (team-lead decision OI-26), then publishes the returned snapshot and events. A gene bought while paused shows as developing at once.
- Automatic collection (CR-07, setting `collectPickups`, off by default, read from the injected `SettingsController`): before **each** `step()`, not once per frame, the controller submits `CollectPickup` for every natural-selection pickup with `ticksLeft == 1`. New-region pickups need nothing: they collect themselves. The commands are logged like taps, so replay needs no setting.
- Time: wall-clock dates (leaderboard `endedAt`) come from the injected `Clock`. With `SeedSource`, `Clock`, `TickSource` and the repositories injected, the controller is fully testable without real time or randomness.
- Observer (CR-20): an optional `StepObserver` sees every `StepResult`, of each `submit` (automatic collection included) and each `step()` inside a frame, before anything is published. The app injects `AchievementObserver` (`app/achievements/`); it only reads.
- After each batch of steps: publishes the last snapshot once, then the events in order.
- Autosave: on `EpochStarted` and on `AppLifecycleState.paused`/`inactive`. Built as `RunStore` (`app/run_store.dart`), beside the controller: it listens to the controller's events, the app root forwards lifecycle changes to it, and it owns the slot's state for the Title (no save, ready, unreadable, incompatible). Run end: writes the Best eras entry (`app/best_eras.dart`) if the era counts (RANK-1), clears the save. **Write order:** the notebook is written before each save and before the Best eras entry, so a kill in between plays the last stretch again and never loses what it earned (ACH-5). An era Best eras couldn't store is kept and written before the next save: until it is, no save replaces the slot, and each one counts as a failed autosave. At start it also gives the notebook what Best eras proves (ACH-6). A run awaiting placement is not saved.

### 13.3 TickScheduler

- Driven by a `TickSource` (a Flutter `Ticker` in production; a manual fake in tests).
- Accumulates elapsed time; runs `floor(accumulated / (TICK_SECONDS / speed))` steps, at most `MAX_STEPS_PER_FRAME` (app constant, e.g. 4) to avoid a catch-up spiral; drops the rest.
- Speeds: paused, 1×, 2×, 4× (plan §1.4). Pause stops stepping and lets Flame throttle rendering.
- The simulation never knows about speed: the same command log replays identically at any speed.

### 13.4 Flame and Flutter

- `lib/game/` (Flame) renders regions, routes, population circles and effects from the latest snapshot each frame, interpolating with `alpha = time since last tick / tick interval`. Taps on a region set `MapController.selected`; a tap on a pickup is reported in `MapController.pickup`, and the game screen submits its command: the map never does.
- `lib/ui/` (Flutter overlays and screens) reads snapshots through `SnapshotSelector`, shows sheets, cards and trees, and calls `GameController.submit`. Text comes from ARB (chrome) and `LocalizedText` (content).

## 14. Persistence: saves, leaderboard, settings

| Store | Interface | Implementation | Contents |
|---|---|---|---|
| Save slot | `SaveRepository` | JSON file in app documents (`path_provider`), atomic write | §11 |
| Leaderboard | `LeaderboardRepository` | JSON file `leaderboard.json` with `schemaVersion`; top `LEADERBOARD_SIZE` entries by score **for each difficulty level** (spec DIFF-4) | difficulty (missing in older entries: `gentle`), score, tier, maxStage, epochsSurvived, peakPopulation, origin, seed, contentVersion, endedAt (from the injected `Clock`), what the next stage needed and what the era had of it (`needs`; missing in older entries). One entry per run (seed, origin, difficulty): an era ended again after a kill replaces itself |
| Field notebook | `NotebookRepository` | JSON file `notebook.json` with `schemaVersion`, atomic write; the file before it stays as `notebook.bak.json`, and one that can't be read is put aside as `notebook.unreadable.json` | achievements earned, genes, origins, rivals and events met, when it was last opened, the last nudge (10-achievements.md §6) |
| Settings | `SettingsRepository` | `shared_preferences` | language, reduce motion, haptics, tutorial done, collect pickups automatically, last difficulty chosen |

Each interface has an in-memory fake for tests. Stored files carry a `schemaVersion` and are read by migrators, so files from older versions keep loading.

## 15. Tests that enforce the architecture

| Contract | Test (in `test/sim/` unless noted) |
|---|---|
| `sim` is pure | Scans every file under `lib/sim/`: only the allowed `dart:` imports; `dart:math` only as `show sqrt, min, max` (so `pow`, `exp`, `log` and trigonometry cannot be called); no `DateTime`, `Stopwatch`, `Future`, `async` or `Isolate`. |
| Layers | Scans `lib/ui` and `lib/game`: they import `sim/sim.dart` only, never `sim/state`, `sim/systems`, `sim/rules`; `ui` and `game` don't import each other. |
| Determinism | Two runs from the same inputs with a scripted command log: identical `toSave()` JSON and identical event lists after an era. |
| Replay | A run's save, made between ticks `t − 1` and `t` (including commands submitted while paused there), equals `Simulation.replay(untilTick: t)` of its command log. |
| Relabel (order gives no advantage) | Run the same world twice with the species' indices permuted (player stays the player; the two rivals swap indices, and in a fixture run two non-player species swap): each species' state is identical bit for bit at every tick, compared by species id, not index (spec §7.2). This holds with rivals because each rival draws from its own stream, seeded by its id (D1), and simultaneous arrivals do not see each other (spec RIV-2). Shuffling stored order is not enough: the code sorts before it iterates. |
| Conservation | Food books per region and population books per species balance every tick within 1e-9 relative (spec FOOD, MIG). |
| No command edits the world | Every command kind submitted in every run status, clock running or paused: `WorldState` JSON identical right before and right after `submit`. |
| Pickups (CR-07) | Collecting or not never changes the world or a population while the player buys nothing; same seed and same commands, same run; a new-region pickup is paid exactly once. |
| Difficulty (CR-08) | `effective(gentle)` is the catalog itself; each lever changes exactly its own values; V-14, V-15 hold for every level's effective catalog. |
| No NaN | A run that dies out (including through a one-shot event at a boundary) saves without NaN or infinity. |
| Deck history | Save in the middle of a cooldown, load, continue: the same draws as an uninterrupted run (covered by save → load → continue with a fixture that uses `maxCount` and `cooldownEpochs`). |
| Life only by placement | Before `PlaceLife`, `step()` changes nothing; no population exists. |
| Save → load → continue | Save at tick N, load, run M ticks: equals an uninterrupted N + M run. |
| Explainability (E8) | Over a batch of seeded runs, every population change ≥ 10% between reports has a `PopulationChanged` whose causes sum to the change. |
| Content | `assets/data/` passes V-01..V-22; each rule has a failing fixture. |
| Scenarios | The spike's three dynamics as scenario tests on fixture content (fixtures are test inputs, not balance). |
| Benchmark | A full headless era < 1 s on a laptop; average step < 2 ms (budget §16). |
| Controller (`test/app/`) | With a fake `TickSource`, `SeedSource`, `Clock` and fake repositories: speed changes, pause, commands while paused take effect at once, autosave on epoch and lifecycle, one snapshot notification per batch. |

## 16. Performance budget

| Item | Budget | Expectation |
|---|---|---|
| `step()` on a mid-range phone | < 2 ms | The spike runs a tick of 4 regions × 2 species in ~2.3 µs (JIT, laptop). The full pipeline with 7 × 3 and a snapshot is far below budget. |
| Snapshot build | allocation of a few KB per tick | At 4× and 1 tick/s, 4 snapshots per second. |
| Headless era (batch) | < 1 s | 1,200–1,800 ticks. |
| Rendering | 60 fps; throttled while paused | Flame interpolates between snapshots; no per-frame simulation work. |
| Cold start | < 3 s | Content is ~50 KB of JSON parsed once. |

## 17. Dependencies

Unchanged from plan §6.5: `flame` (present), then `path_provider`, `shared_preferences`, `flutter_localizations` + `intl` when phases 5–6 need them. **No code generation**: the JSON shapes (content, save) are small and hand-written `fromJson`/`toJson` keeps them visible and versioned. No state-management package (§13.1). Nothing added in phase 1; the spike uses only `dart:io` (for printing) and `dart:core`.

## 18. Batch simulator

`tool/simulate.dart` (phase 5) imports `lib/sim/sim.dart`, and from `lib/app/` only `gene_advice.dart` and `decline_watch.dart`, which are pure Dart, for the scripted player who follows the game's advice.

- `abstract interface class Policy { List<Command> decide(Snapshot s, PolicyRandom r); }` with `RandomPolicy`, `GreedyPolicy`, `CompetentPolicy` (phase 2 defines their behavior).
- Runs seeds × origins × policies headless, in parallel isolates (isolates are allowed in `tool/`, never in `lib/sim`).
- Prints a markdown and CSV report: stage reached, tier, epochs survived, EP income vs. gene costs over time (E3), Civilization rate per policy and origin (E5, E6), distinct winning builds (E7), and the explainability check (E8).
- Policies use their own seeded random stream, separate from the run's, so a policy change never changes the world's randomness.
