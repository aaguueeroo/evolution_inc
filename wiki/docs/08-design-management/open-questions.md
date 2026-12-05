# Open questions and design dependencies

**Knowledge status:** OPEN register  
**Consolidated:** 2026-12-05

> **MVP note (2026-12-05):** the approved MVP core (C26–C34) and [game plan §5](../../../docs/GAME_PLAN.md) answer Q01–Q24 for the first release. Items there marked TL stay proposed until gate G1. These questions remain open for the long-term design.

## Resolve for the ecological implementation

| ID | Question | Why it matters | Main page |
|---|---|---|---|
| Q01 | What exactly does a player mutation target? | Intervention identity and inheritance | Genetics |
| Q02 | What is inherited and how do development stages persist? | Multi-generation mutation behavior | Genetics |
| Q03 | Which initial reproduction method and birth conditions apply? | Population growth and alternative routes | Reproduction |
| Q04 | How are energy, resource access and consumption accounted for? | Core survival loop | Resources |
| Q05 | How do aging, natural death and other survival needs work? | Mortality without invented subsystems | Individual traits |
| Q06 | Which first mutation effects and environmental dependencies are implemented? | Minimum rule contract | Interaction worksheet |
| Q07 | How do ease of movement, regions and connectivity affect access? | Spatial model | Environment |
| Q08 | How do simulation steps, generations and geological time relate? | Correctness and readable pacing | Geological time |
| Q09 | Which game-driven changes are random, scheduled or derived? | Reproducibility and player understanding | Simulation rules |

## Resolve for classification and social progression

| ID | Question | Why it matters | Main page |
|---|---|---|---|
| Q10 | What defines a species, and what does the minimum population gate? | Recognition, mutation eligibility and biodiversity | Species and lineages |
| Q11 | What do elemental origins change, and can origins/forms combine? | Mutation catalogue and starter life | Elemental origins |
| Q12 | What makes similarity, grouping or mutual benefit operational? | Collective behavior without arbitrary grouping | Collective behavior |
| Q13 | Are hostility, exploration and learning genetic, emergent or cultural? | Ownership and variation of macro tendencies | Collective behavior |
| Q14 | What recognizes society and unlocks cultural evolution? | Milestone without a hidden threshold | Culture |
| Q15 | How is culture transmitted, retained and changed? | Separation from genetic inheritance | Culture |
| Q16 | What recognizes civilization and allows a nonsexual path? | Required long-term design constraint | Civilization |

## Resolve for release and competition

| ID | Question | Why it matters | Main page |
|---|---|---|---|
| Q17 | Is the first release ecological, or does it include society/culture? | MVP acceptance and scope | MVP scope |
| Q18 | What entity must survive, and what ends a run? | Failure, recovery and ranking | Leaderboard |
| Q19 | How do civilization advancement and longevity determine rank? | Score design | Leaderboard |
| Q20 | Is the common scenario one fixed seed, and how do events differ? | Fair comparison without assuming randomized starts | Environment |
| Q21 | Are mutation points, costs or milestone rewards needed? | Intervention economy | Progression |
| Q22 | What is the player allowed to do after culture unlocks? | Later-stage agency | Core loop |
| Q23 | Is persistence only save/resume, or also offline evolution and metaprogression? | Time, storage and run integrity | Implementation plan |
| Q24 | Are rankings local or online, and how are runs validated? | Release architecture | Leaderboard |

## Source recovery

Q25: The returned A1 reply ends partway through its final MVP table. Can a complete export recover the missing tail or earlier discussions referenced by the available messages? All returned user messages and both diagrams are available. No game decision has been inferred from the missing text.

No numerical defaults are assigned to unanswered questions. Topic links below lead to the relevant contracts and source evidence.

## Related pages

- [Genetics, mutation pathways and selection](../03-organisms/genetics-and-mutations.md)
- [Reproduction and genetic transmission](../03-organisms/reproduction.md)
- [Resources and energy](../02-world/resources.md)
- [Populations, lineages and speciation](../03-organisms/species-and-lineages.md)
- [Culture and cultural evolution](../05-society/cultural-evolution.md)
- [Longevity, progression and leaderboard](../06-gameplay/scoring-and-leaderboard.md)
- [MVP scope and release boundaries](../07-development/mvp-scope.md)
- [Conversation provenance and source map](../references/source-conversation.md)

[Wiki index](../README.md)
