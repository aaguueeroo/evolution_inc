# Flutter and Flame implementation plan

**Knowledge status:** PROPOSED engineering plan; framework requested  
**Consolidated:** 2026-12-05

## Architecture

Keep the simulation in ordinary Dart, independent of Flutter widgets and Flame components. Let it accept commands, advance a simulation step and publish snapshots and events. Flutter handles inspection, mutation trees and controls; Flame handles the world view, map markers, camera and selection.

This separation is a project recommendation informed by Flutter's separation-of-concerns guidance. Flutter documents UI and data layers and an optional domain layer; the game-specific simulation design here is our proposal, not a Flutter requirement. [Flutter architecture guide](https://docs.flutter.dev/app-architecture/guide).

Flame provides a component-based game loop through `FlameGame`; `GameWidget` embeds a game in Flutter and supports Flutter overlays. Use those integration points for a rendering adapter and inspection UI. [FlameGame](https://docs.flame-engine.org/latest/flame/game.html), [GameWidget](https://docs.flame-engine.org/latest/flame/game_widget.html). Pin compatible package versions when implementation begins; the documentation routes displayed an older-version notice during this review, so no release number is asserted here.

## Proposed module boundaries

| Module | Responsibility |
|---|---|
| Simulation model | World, regional conditions, stocks, organisms or cohorts, ancestry |
| Rule systems | Resource access, consumption, reproduction, inheritance, death and movement |
| Mutation catalogue | Definitions, prerequisites, development and effects |
| Social extension | Groups, cultural information and collective observations |
| Application controller | Commands, pause/speed requests and selected inspection state |
| Persistence adapter | Versioned saves, catalogue/rules version and random state |
| Flame presentation | Render snapshots and translate selection into commands |
| Flutter presentation | Inspectors, mutation discovery, event history and run summary |

These module names and storage decisions are provisional. A rendered marker is not the authoritative organism record.

## Step-by-step delivery

1. **Approve the rule contract.** Select the first mutation effects and resolve blocking questions in the register. Keep all unapproved parameters explicit.
2. **Build the headless loop.** Create the shared initial scenario, environmental energy, organism consumption, reproduction, inheritance and natural death. Produce a readable event trace.
3. **Add intervention and discovery.** Validate mutation eligibility, preserve descendants and expose branching discovery. Keep targeting replaceable until the exact unit is decided.
4. **Add environmental pressure.** Model regional temperature, movement conditions and resource abundance. Distinguish slow changes from fast stock turnover; add simple event-driven changes before geological physics.
5. **Integrate Flame and Flutter.** Render regions and populations, select entities and show why resources or population changed. The user's diagrams inform the conceptual layers; do not treat their colors as a finalized visual language.
6. **Make time and storage reliable.** Use a controlled simulation step independent of render frequency. Save the state needed to resume the same evolution. Decide pause, acceleration and lifecycle behavior; do not imply offline progress.
7. **Profile scale.** Measure a representative workload before introducing genetic cohorts or isolates. If aggregation is needed, preserve intervention identity, inheritance and natural death semantics.
8. **Add the chosen social slice.** Implement explicit association and society criteria, separate culture from genetics, and demonstrate the nonsexual civilization route if civilization is included.
9. **Add run summaries and ranking later.** Record raw observations first. Implement scoring only after its definition is accepted.

## Meaningful verification

- Under the same initial state, rules, random state and command sequence, repeated headless runs produce the same outcomes within the chosen numerical contract.
- Shared resources are not consumed more than once; stock and energy bookkeeping identify sources and sinks.
- Offspring preserve the intended mutation history; natural death does not erase descendant ancestry.
- A change in the environment can change relative outcomes through documented effects.
- Pause and different rendering rates do not alter simulation rules or accelerate time accidentally.
- Save/resume matches uninterrupted evolution under the approved contract.
- If social progression is included, civilization is reachable without a sexual-reproduction unlock.

Use small deterministic scenarios and observed traces. Numeric fixtures used by engineers are test inputs, not approved balance values. Add interface and performance checks for the selected release scope; do not report proposed tests as already passed.

## Limits

This wiki delivers a plan, not app code or a runnable prototype. Equations, thresholds, resource taxonomy, society recognition, run-ending rules and score weights still need decisions.

## Source evidence

[R1](../references/source-conversation.md#r1), [A2](../references/source-conversation.md#a2).

## Related pages

- [MVP scope and release boundaries](mvp-scope.md)
- [Simulation rules, autonomy and time](../04-simulation/simulation-rules.md)
- [Open questions and design dependencies](../08-design-management/open-questions.md)
- [Technical documentation and historical inspirations](../references/technical-sources.md)

[Wiki index](../README.md)
