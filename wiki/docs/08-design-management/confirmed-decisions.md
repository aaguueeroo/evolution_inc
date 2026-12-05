# Confirmed design decisions

**Knowledge status:** CONFIRMED register  
**Consolidated:** 2026-12-05

The following statements are the confirmed baseline. The source links are in the decision log; details and unresolved implementation choices live on the topic pages.

| ID | Confirmed statement | Evidence |
|---|---|---|
| C01 | Core model: environment plus organisms interacting with it and each other | U4 |
| C02 | Regional conditions are relatively stable and can differ by zone | U3, U4 |
| C03 | Temperature, ease of movement and resource abundance are the latest core environmental examples | U4 |
| C04 | Conditions change more slowly than temporary resources | U3 |
| C05 | Temperature, disaster probability and sea level are earlier named environmental axes | U3 |
| C06 | Resource acquisition and consumption are necessary; favorable mutations can improve access | U3, U4 |
| C07 | Organisms and societies compete; favorable areas can outgrow their resources | U3 |
| C08 | Nature evolves autonomously; environmental climate and geography can change | U1, U2 |
| C09 | Player environmental editing is excluded for now | U2 |
| C10 | Player controls genetic interventions; mutations can also be game-driven | U2 |
| C11 | Mutations are progressively discovered through branching trees and can be combined | U1 |
| C12 | Development can extend through generations with intermediate changes and divergent outcomes | U1 |
| C13 | Air, fire, earth and water concern genetic mutation origins | U3, clarified U4 |
| C14 | Organisms reproduce, spread and die naturally | U1, U2 |
| C15 | Initial energy is environmental energy | U2 |
| C16 | Intended start: common scenario, no initial biodiversity, player introduces first life | U1 |
| C17 | Geological change should be observable at accelerated time scales | U1, U2 |
| C18 | Organisms group through similarities, groups and benefits; interaction also occurs at society level | U4 |
| C19 | Individual and macro trait names were supplied as design vocabulary | U3 |
| C20 | Society is a milestone; genetic development unlocks cultural evolution | U1 |
| C21 | Genetics concerns capabilities; culture concerns their social use | U1, explicit acceptance |
| C22 | Civilization involves autonomous individuals, knowledge accumulation, coordination and collective goals beyond an individual lifetime | U1, explicit acceptance |
| C23 | Civilization must be reachable without sexual reproduction; multiple reproductive routes should be considered | U2 |
| C24 | The player aims for descendants to survive, reproduce and prosper; civilization advancement and longevity motivate a leaderboard | U1 |
| C25 | Minimum population matters to species evolution; its exact gate and species definition remain open | U3, U2 |

The Flutter/Flame platform and the wiki's required subjects are requirements of the current request, not evidence that the earlier conversation already finalized the technical stack.

## MVP core (approved 2026-12-05)

The user approved a reduced mobile core for the first release. It governs the MVP; the long-term vision above stays valid. Full detail: [game plan §2](../../../docs/GAME_PLAN.md).

| ID | Confirmed statement | Evidence |
|---|---|---|
| C26 | The MVP is a portrait, offline mobile GUI simulation. One run is one era of about 20 minutes; it ends at extinction or era end. Score = epochs survived + stage reached + peak population, on a local leaderboard | U6 |
| C27 | The world has 7 regions with three dials (temperature −2..+2, terrain 0..3, food 1..5) and routes that can open and close. It changes on its own; big events are warned in advance; the player never edits it | U6 |
| C28 | The player's species has one gene set shared by all its populations: 6 traits (heat resistance, cold resistance, mobility, efficiency, strength, intelligence) and 2 social genes (cooperation, communication). Every gene level costs food upkeep | U6 |
| C29 | The player picks one origin (air, fire, earth, water): a start region, +1 in one trait and one exclusive ability. No origin is stronger | U6 |
| C30 | Core rule each tick in each region: fit to temperature and terrain → food share by population × strength × fit → fed populations grow, hungry or stressed ones shrink → hungry populations migrate (migration clause refined by C35). Every change shows its cause | U6 |
| C31 | Evolution Points come from population, with a bonus in harsh places. About 25 genes in 3 branching trees, hidden until reached, developing over time. Genes can be dropped. Occasional free random mutations come with a drawback | U6 |
| C32 | Two AI rival species appear mid-game; one of them can prey | U6 |
| C33 | Stages: cells → complex life (enough population in 2+ regions) → society (intelligence 3 + cooperation + communication) → civilization (knowledge bar filled while the society holds together) | U6 |
| C34 | Deferred from the MVP, not removed: culture sliders and innovations, land vs. water, reproduction modes, dark ages, codex, extra traits | U6 |
| C35 | Hungry **or thermally stressed** populations migrate. Refines the migration clause of C30 ("hungry populations migrate"), which stays recorded | U7 |
| C36 | Reaching civilization does not end the run: the game celebrates and offers to end the era now or keep going | U7 |
| C37 | Score ranks stage first: a higher stage always outranks a lower one; epochs survived and peak population rank runs within a stage. A species that reached society and then died out is tier Extinct, but its stage still scores | U7 |

## Source evidence

[U1](../references/source-conversation.md#u1), [U2](../references/source-conversation.md#u2), [U3](../references/source-conversation.md#u3), [U4](../references/source-conversation.md#u4), [R1](../references/source-conversation.md#r1).

## Related pages

- [Decision log and chronology](decision-log.md)
- [Open questions and design dependencies](open-questions.md)
- [Provisional suggestions and future ideas](provisional-suggestions.md)

[Wiki index](../README.md)
