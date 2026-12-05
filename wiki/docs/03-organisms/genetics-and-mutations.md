# Genetics, mutation pathways and selection

**Knowledge status:** CONFIRMED core; PROPOSED contracts  
**Consolidated:** 2026-12-05

## Confirmed design

The player controls genetic mutations. Mutations may also be introduced by the game. Mutations are discovered progressively through multiple branching trees: one discovery opens paths to submutations, and the player does not know the entire catalogue in advance. Mutations can be found and combined.

Development can be gradual across generations, rather than completing during one organism's life. The user described intermediate changes and environment-dependent outcomes, such as a developing structure leading toward wings, fins or fingers. Those examples express branching and adaptation; they are not a mandatory anatomy catalogue or a literal biological model.

Environmental compatibility influences access to resources, survival and reproductive success. A favored mutation must persist through living descendants to matter at population scale. Details of inheritance and development remain unresolved.

## Proposed separation of states

| State | Meaning |
|---|---|
| Undiscovered | Hidden from the player's known catalogue |
| Discovered | Known as a possible intervention |
| Eligible | Prerequisites for this target are satisfied |
| Introduced | Intervention has entered a target lineage |
| Developing or expressed | Development state affecting capabilities |
| Inherited or lost | Outcome among descendants |

These are proposed implementation distinctions. Unlocking a UI option should not silently mean every organism possesses it.

## Proposed mutation record

Store an identifier, origin or affinities if needed, prerequisites, incompatible combinations, target rule, development stages, inherited information, effects, costs, environmental dependencies and visible explanation. All rates, costs, thresholds and durations are unspecified.

Earlier assistant trees—survival, interaction and transmission, with subtrees for metabolism, resistance, anatomy, mobility, perception, cognition, reproduction, communication and cooperation—remain a provisional taxonomy. The fixed catalogue and example durations were never approved.

## Open questions

Does the player target an organism, a lineage or a population? What is inherited: discrete mutations, degrees of development or both? How are prerequisites, recombination and lost intermediate stages handled? Does environment bias the variants that arise, select among variants, or both? The conversation confirms favorable outcomes in context, not an exact mutation-generation algorithm.

## Source evidence

[U1](../references/source-conversation.md#u1), [U2](../references/source-conversation.md#u2), [U3](../references/source-conversation.md#u3), [U4](../references/source-conversation.md#u4), [A1](../references/source-conversation.md#a1), [A2](../references/source-conversation.md#a2).

## Related pages

- [Reproduction and genetic transmission](reproduction.md)
- [Populations, lineages and speciation](species-and-lineages.md)
- [Mutation–environment contract worksheet](../07-development/mutation-environment-matrix.md)

[Wiki index](../README.md)
